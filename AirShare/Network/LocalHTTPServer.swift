import Foundation
import Network
import UIKit

final class LocalHTTPServer {
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.airtransfer.httpserver", qos: .userInitiated, attributes: .concurrent)
    private let sseQueue = DispatchQueue(label: "com.airtransfer.sse")
    private var sseClients: [NWConnection] = []
    private weak var appState: AppState?
    let port: UInt16

    init(port: UInt16 = 8080, appState: AppState) {
        self.port = port
        self.appState = appState
    }

    func start() throws {
        stop()
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            throw NSError(domain: "AirTransfer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid port"])
        }
        let listener = try NWListener(using: params, on: nwPort)
        listener.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                switch state {
                case .ready:
                    self?.appState?.isServerRunning = true
                    self?.appState?.serverError = nil
                case .failed(let error):
                    self?.appState?.isServerRunning = false
                    self?.appState?.serverError = error.localizedDescription
                case .cancelled:
                    self?.appState?.isServerRunning = false
                default:
                    break
                }
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection)
        }
        listener.start(queue: queue)
        self.listener = listener
    }

    func stop() {
        listener?.cancel()
        listener = nil
        sseQueue.sync {
            for client in sseClients {
                client.cancel()
            }
            sseClients.removeAll()
        }
        DispatchQueue.main.async {
            self.appState?.isServerRunning = false
        }
    }

    func broadcastEvent(_ event: String, data: String = "refresh") {
        let message = Data("event: \(event)\ndata: \(data)\n\n".utf8)
        sseQueue.async {
            var active: [NWConnection] = []
            for client in self.sseClients {
                if client.state == .ready {
                    client.send(content: message, completion: .contentProcessed { _ in })
                    active.append(client)
                } else {
                    client.cancel()
                }
            }
            self.sseClients = active
        }
    }

    // MARK: - Connection & Streaming Request Parser

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        receiveHeaders(on: connection, buffer: Data())
    }

    private func receiveHeaders(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self = self, error == nil else {
                connection.cancel()
                return
            }

            var acc = buffer
            if let data = data, !data.isEmpty {
                acc.append(data)
            }

            if let range = acc.range(of: Data("\r\n\r\n".utf8)) {
                let headerData = acc.subdata(in: 0..<range.lowerBound)
                let initialBody = acc.subdata(in: range.upperBound..<acc.count)
                self.handleParsedHeaders(headerData: headerData, initialBody: initialBody, connection: connection)
                return
            }

            if isComplete || acc.count > 65536 {
                connection.cancel()
                return
            }

            self.receiveHeaders(on: connection, buffer: acc)
        }
    }

    private func handleParsedHeaders(headerData: Data, initialBody: Data, connection: NWConnection) {
        guard let headerString = String(data: headerData, encoding: .utf8) else {
            sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Bad Request".utf8))
            return
        }

        let lines = headerString.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else {
            sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Bad Request".utf8))
            return
        }

        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2 else {
            sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Bad Request".utf8))
            return
        }

        let method = String(parts[0]).uppercased()
        let rawTarget = String(parts[1])
        let components = URLComponents(string: "http://localhost" + rawTarget)
        let path = components?.path ?? "/"
        var query: [String: String] = [:]
        components?.queryItems?.forEach { item in
            if let value = item.value {
                query[item.name] = value
            }
        }

        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            let kv = line.split(separator: ":", maxSplits: 1)
            if kv.count == 2 {
                let k = kv[0].trimmingCharacters(in: .whitespaces).lowercased()
                let v = kv[1].trimmingCharacters(in: .whitespaces)
                headers[k] = v
            }
        }

        if method == "OPTIONS" {
            sendResponse(connection: connection, status: "204 No Content", contentType: "text/plain", body: Data())
            return
        }

        // Allow internal Share Extension upload from same-device loopback (127.0.0.1 / ::1)
        let isInternalShareExtUpload = method == "POST"
            && path == "/api/upload"
            && headers["x-airtransfer-shareext"] == "1"
            && isLoopbackConnection(connection)

        let authResult: AuthOutcome = isInternalShareExtUpload
            ? .allowed(setCookieToken: nil)
            : checkAuthorization(headers: headers, query: query)
        switch authResult {
        case .allowed(let setCookieToken):
            let extraHeaders = setCookieToken.map {
                ["Set-Cookie": "airtransfer_token=\($0); Path=/; HttpOnly; SameSite=Lax"]
            } ?? [:]

            let contentLength = Int(headers["content-length"] ?? "0") ?? 0

            if method == "POST" && path == "/api/upload" {
                streamUploadToDisk(
                    connection: connection,
                    initialBody: initialBody,
                    contentLength: contentLength,
                    query: query,
                    extraHeaders: extraHeaders
                )
                return
            }

            if initialBody.count >= contentLength {
                let body = contentLength > 0 ? initialBody.prefix(contentLength) : Data()
                route(method: method, path: path, query: query, headers: headers, body: Data(body), extraHeaders: extraHeaders, connection: connection)
            } else {
                receiveRemainingBody(
                    on: connection,
                    accumulated: initialBody,
                    expectedLength: contentLength
                ) { fullBody in
                    self.route(method: method, path: path, query: query, headers: headers, body: fullBody, extraHeaders: extraHeaders, connection: connection)
                }
            }

        case .unauthorizedBasic:
            sendResponse(
                connection: connection,
                status: "401 Unauthorized",
                contentType: "text/html; charset=utf-8",
                extraHeaders: ["WWW-Authenticate": "Basic realm=\"AirTransfer\""],
                body: Data("<h2>401 Unauthorized</h2><p>Username and password required.</p>".utf8)
            )

        case .forbiddenToken:
            sendResponse(
                connection: connection,
                status: "403 Forbidden",
                contentType: "text/html; charset=utf-8",
                body: Data("<h2>403 Forbidden</h2><p>Valid Crypto Token link required. Copy the full link from AirTransfer on your iPhone.</p>".utf8)
            )
        }
    }

    private func isLoopbackConnection(_ connection: NWConnection) -> Bool {
        if case .hostPort(let host, _) = connection.endpoint {
            let h = "\(host)"
            return h == "127.0.0.1" || h == "::1" || h == "localhost"
        }
        return false
    }

    private enum AuthOutcome {
        case allowed(setCookieToken: String?)
        case unauthorizedBasic
        case forbiddenToken
    }

    private func checkAuthorization(headers: [String: String], query: [String: String]) -> AuthOutcome {
        var snapshot: ServerAuthSnapshot?
        if Thread.isMainThread {
            snapshot = appState?.authSnapshot
        } else {
            DispatchQueue.main.sync {
                snapshot = self.appState?.authSnapshot
            }
        }
        guard let auth = snapshot else { return .allowed(setCookieToken: nil) }

        var cookieTokenToSet: String?
        var tokenMatched = false

        if auth.useCryptoToken && !auth.cryptoToken.isEmpty {
            let queryToken = query["token"]
            let headerToken = headers["x-airtransfer-token"]
            let cookieToken = extractCookie(named: "airtransfer_token", from: headers["cookie"])
            let provided = queryToken ?? headerToken ?? cookieToken

            if provided == auth.cryptoToken {
                tokenMatched = true
                if queryToken != nil && cookieToken != auth.cryptoToken {
                    cookieTokenToSet = auth.cryptoToken
                }
            } else {
                return .forbiddenToken
            }

            if !auth.tokenRequiresAuth {
                return .allowed(setCookieToken: cookieTokenToSet)
            }
        }

        if auth.requirePassword {
            if let authHeader = headers["authorization"], authHeader.lowercased().hasPrefix("basic ") {
                let encoded = String(authHeader.dropFirst(6)).trimmingCharacters(in: .whitespaces)
                if let decodedData = Data(base64Encoded: encoded),
                   let decoded = String(data: decodedData, encoding: .utf8) {
                    let creds = decoded.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
                    let user = creds.count > 0 ? String(creds[0]) : ""
                    let pass = creds.count > 1 ? String(creds[1]) : ""
                    if user == auth.username && pass == auth.password {
                        return .allowed(setCookieToken: tokenMatched ? cookieTokenToSet : nil)
                    }
                }
            }
            return .unauthorizedBasic
        }

        return .allowed(setCookieToken: tokenMatched ? cookieTokenToSet : nil)
    }

    private func extractCookie(named name: String, from cookieHeader: String?) -> String? {
        guard let cookieHeader = cookieHeader else { return nil }
        for part in cookieHeader.components(separatedBy: ";") {
            let kv = part.trimmingCharacters(in: .whitespaces).split(separator: "=", maxSplits: 1)
            if kv.count == 2 && kv[0] == name {
                return String(kv[1])
            }
        }
        return nil
    }

    private func receiveRemainingBody(
        on connection: NWConnection,
        accumulated: Data,
        expectedLength: Int,
        completion: @escaping (Data) -> Void
    ) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self = self, error == nil else {
                connection.cancel()
                return
            }
            var acc = accumulated
            if let data = data { acc.append(data) }
            if acc.count >= expectedLength || isComplete {
                completion(Data(acc.prefix(expectedLength)))
            } else {
                self.receiveRemainingBody(on: connection, accumulated: acc, expectedLength: expectedLength, completion: completion)
            }
        }
    }

    // MARK: - Streaming Upload to Disk

    private func streamUploadToDisk(
        connection: NWConnection,
        initialBody: Data,
        contentLength: Int,
        query: [String: String],
        extraHeaders: [String: String]
    ) {
        let rawName = query["name"] ?? "upload_\(Int(Date().timeIntervalSince1970))"
        let safeName = (rawName as NSString).lastPathComponent
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "_" + safeName)
        FileManager.default.createFile(atPath: tempURL.path, contents: nil)

        guard let handle = try? FileHandle(forWritingTo: tempURL) else {
            sendResponse(connection: connection, status: "500 Internal Server Error", contentType: "text/plain", body: Data("Cannot open temp file".utf8))
            return
        }

        var written = 0
        if !initialBody.isEmpty {
            let chunk = contentLength > 0 ? initialBody.prefix(contentLength) : initialBody
            handle.write(chunk)
            written += chunk.count
        }

        if written >= contentLength {
            finishStreamedUpload(handle: handle, tempURL: tempURL, safeName: safeName, extraHeaders: extraHeaders, connection: connection)
            return
        }

        continueUploadStream(
            connection: connection,
            handle: handle,
            tempURL: tempURL,
            safeName: safeName,
            written: written,
            expectedLength: contentLength,
            extraHeaders: extraHeaders
        )
    }

    private func continueUploadStream(
        connection: NWConnection,
        handle: FileHandle,
        tempURL: URL,
        safeName: String,
        written: Int,
        expectedLength: Int,
        extraHeaders: [String: String]
    ) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 131072) { [weak self] data, _, isComplete, error in
            guard let self = self else {
                try? handle.close()
                try? FileManager.default.removeItem(at: tempURL)
                connection.cancel()
                return
            }
            if error != nil {
                try? handle.close()
                try? FileManager.default.removeItem(at: tempURL)
                connection.cancel()
                return
            }

            var total = written
            if let data = data, !data.isEmpty {
                let remaining = max(0, expectedLength - total)
                let slice = expectedLength > 0 ? data.prefix(remaining) : data
                handle.write(slice)
                total += slice.count
            }

            if total >= expectedLength || isComplete {
                self.finishStreamedUpload(handle: handle, tempURL: tempURL, safeName: safeName, extraHeaders: extraHeaders, connection: connection)
            } else {
                self.continueUploadStream(
                    connection: connection,
                    handle: handle,
                    tempURL: tempURL,
                    safeName: safeName,
                    written: total,
                    expectedLength: expectedLength,
                    extraHeaders: extraHeaders
                )
            }
        }
    }

    private func finishStreamedUpload(
        handle: FileHandle,
        tempURL: URL,
        safeName: String,
        extraHeaders: [String: String],
        connection: NWConnection
    ) {
        try? handle.close()
        var subfolder = ""
        if Thread.isMainThread {
            subfolder = appState?.defaultSaveFolder ?? ""
        } else {
            DispatchQueue.main.sync {
                subfolder = self.appState?.defaultSaveFolder ?? ""
            }
        }
        do {
            try FileStorageManager.shared.moveTempFile(from: tempURL, named: safeName, subfolder: subfolder)
            DispatchQueue.main.async {
                self.appState?.transferCount += 1
                self.appState?.lastActivityText = "Uploaded \(safeName)"
                self.appState?.notifyFilesChanged()
            }
            sendJSON(connection: connection, object: ["ok": true, "name": safeName], extraHeaders: extraHeaders)
        } catch {
            try? FileManager.default.removeItem(at: tempURL)
            sendResponse(connection: connection, status: "500 Internal Server Error", contentType: "text/plain", body: Data(error.localizedDescription.utf8))
        }
    }

    // MARK: - Routing

    private func route(
        method: String,
        path: String,
        query: [String: String],
        headers: [String: String],
        body: Data,
        extraHeaders: [String: String],
        connection: NWConnection
    ) {
        // Clean path-based file download: /files/<filename>
        if method == "GET" && path.hasPrefix("/files/") {
            let rawName = String(path.dropFirst("/files/".count))
            let name = rawName.removingPercentEncoding ?? rawName
            guard !name.isEmpty, let fileURL = FileStorageManager.shared.fileURL(for: name) else {
                sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("File not found".utf8))
                return
            }
            let isInline = query["inline"] == "1"
            let ext = (name as NSString).pathExtension.lowercased()
            if isInline && (ext == "mov" || ext == "m4v") {
                VideoTranscoder.shared.transcodedMP4URL(for: fileURL) { mp4URL in
                    let targetURL = mp4URL ?? fileURL
                    let targetName = mp4URL != nil ? "preview.mp4" : name
                    self.streamFileDownload(
                        connection: connection,
                        fileURL: targetURL,
                        filename: targetName,
                        inline: true,
                        rangeHeader: headers["range"],
                        extraHeaders: extraHeaders
                    )
                }
                return
            }
            DispatchQueue.main.async {
                self.appState?.transferCount += 1
                self.appState?.lastActivityText = "Sent \(name)"
            }
            streamFileDownload(connection: connection, fileURL: fileURL, filename: name, inline: isInline, rangeHeader: headers["range"], extraHeaders: extraHeaders)
            return
        }

        // Clean path-based photo/video download: /photo/<encoded_id>/<filename>
        if method == "GET" && path.hasPrefix("/photo/") {
            let rest = String(path.dropFirst("/photo/".count))
            let comps = rest.split(separator: "/", maxSplits: 1)
            if let first = comps.first {
                let assetId = String(first).removingPercentEncoding ?? String(first)
                let isInline = query["inline"] == "1"
                PhotoLibraryManager.shared.fetchFullAssetData(assetId: assetId) { result in
                    if let (data, filename, mime) = result {
                        let ext = (filename as NSString).pathExtension.lowercased()
                        if isInline && (ext == "mov" || ext == "m4v") {
                            let tempSrc = FileManager.default.temporaryDirectory
                                .appendingPathComponent(UUID().uuidString + "." + ext)
                            if (try? data.write(to: tempSrc)) != nil {
                                VideoTranscoder.shared.transcodedMP4URL(for: tempSrc, cacheKey: assetId) { mp4URL in
                                    try? FileManager.default.removeItem(at: tempSrc)
                                    if let mp4URL = mp4URL {
                                        self.streamFileDownload(
                                            connection: connection,
                                            fileURL: mp4URL,
                                            filename: "preview.mp4",
                                            inline: true,
                                            rangeHeader: headers["range"],
                                            extraHeaders: extraHeaders
                                        )
                                    } else {
                                        self.sendDataWithRangeSupport(
                                            connection: connection,
                                            data: data,
                                            filename: filename,
                                            mime: mime,
                                            inline: true,
                                            rangeHeader: headers["range"],
                                            extraHeaders: extraHeaders
                                        )
                                    }
                                }
                                return
                            }
                        }
                        DispatchQueue.main.async {
                            self.appState?.transferCount += 1
                            self.appState?.lastActivityText = "Sent photo \(filename)"
                        }
                        self.sendDataWithRangeSupport(
                            connection: connection,
                            data: data,
                            filename: filename,
                            mime: mime,
                            inline: isInline,
                            rangeHeader: headers["range"],
                            extraHeaders: extraHeaders
                        )
                    } else {
                        self.sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not found".utf8))
                    }
                }
                return
            }
        }

        switch (method, path) {
        case ("GET", "/"):
            sendResponse(
                connection: connection,
                status: "200 OK",
                contentType: "text/html; charset=utf-8",
                extraHeaders: extraHeaders,
                body: Data(WebDashboardHTML.content.utf8)
            )

        case ("GET", "/api/events"):
            var headers = [
                "HTTP/1.1 200 OK",
                "Content-Type: text/event-stream",
                "Cache-Control: no-cache",
                "Connection: keep-alive",
                "Access-Control-Allow-Origin: *"
            ]
            for (k, v) in extraHeaders { headers.append("\(k): \(v)") }
            let headData = Data((headers.joined(separator: "\r\n") + "\r\n\r\nevent: connected\ndata: ok\n\n").utf8)
            connection.send(content: headData, completion: .contentProcessed { _ in })
            sseQueue.async {
                self.sseClients.append(connection)
            }

        case ("GET", "/api/logo"):
            if let url = Bundle.main.url(forResource: "rocket", withExtension: "png"),
               let data = try? Data(contentsOf: url) {
                sendResponse(connection: connection, status: "200 OK", contentType: "image/png", extraHeaders: extraHeaders, body: data)
            } else {
                sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Logo not found".utf8))
            }

        case ("GET", "/api/info"):
            DispatchQueue.main.async {
                UIDevice.current.isBatteryMonitoringEnabled = true
                let level = UIDevice.current.batteryLevel
                let batteryPct = level >= 0 ? Int(level * 100) : 100
                let storage = NetworkHelpers.deviceStorageInfo()
                let info: [String: Any] = [
                    "deviceName": UIDevice.current.name,
                    "systemVersion": UIDevice.current.systemVersion,
                    "appVersion": self.appState?.appVersion ?? "1.2.0",
                    "defaultSaveFolder": self.appState?.defaultSaveFolder ?? "",
                    "batteryPercent": batteryPct,
                    "freeStorage": NetworkHelpers.formatBytes(storage.freeBytes),
                    "totalStorage": NetworkHelpers.formatBytes(storage.totalBytes),
                    "ip": NetworkHelpers.getWiFiIPAddress() ?? "0.0.0.0",
                    "port": self.port
                ]
                let data = (try? JSONSerialization.data(withJSONObject: info)) ?? Data("{}".utf8)
                self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
            }

        case ("GET", "/api/files"):
            let files = FileStorageManager.shared.listFiles()
            let data = (try? JSONEncoder().encode(files)) ?? Data("[]".utf8)
            sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)

        case ("GET", "/api/download"):
            guard let name = query["name"], let fileURL = FileStorageManager.shared.fileURL(for: name) else {
                sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("File not found".utf8))
                return
            }
            let isInline = query["inline"] == "1"
            DispatchQueue.main.async {
                self.appState?.transferCount += 1
                self.appState?.lastActivityText = "Sent \(name)"
            }
            streamFileDownload(connection: connection, fileURL: fileURL, filename: name, inline: isInline, rangeHeader: headers["range"], extraHeaders: extraHeaders)

        case ("DELETE", "/api/files"):
            guard let name = query["name"] else {
                sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Missing name".utf8))
                return
            }
            FileStorageManager.shared.deleteFile(named: name)
            DispatchQueue.main.async {
                self.appState?.lastActivityText = "Deleted \(name)"
                self.appState?.notifyFilesChanged()
            }
            sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)

        case ("DELETE", "/api/files/all"):
            FileStorageManager.shared.deleteAllFiles()
            DispatchQueue.main.async {
                self.appState?.lastActivityText = "Cleaned all shared files"
                self.appState?.notifyFilesChanged()
            }
            sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)

        case ("GET", "/api/albums"):
            PhotoLibraryManager.shared.fetchAlbums { result in
                switch result {
                case .success(let albums):
                    let data = (try? JSONEncoder().encode(albums)) ?? Data("[]".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
                case .failure(let err):
                    let errObj = ["error": err.localizedDescription]
                    let data = (try? JSONSerialization.data(withJSONObject: errObj)) ?? Data("{}".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
                }
            }

        case ("GET", "/api/photos"):
            let offset = Int(query["offset"] ?? "0") ?? 0
            let limit = min(Int(query["limit"] ?? "40") ?? 40, 100)
            let albumId = query["albumId"]
            let category = query["category"] ?? "all"
            PhotoLibraryManager.shared.fetchAssets(offset: offset, limit: limit, albumId: albumId, category: category) { result in
                switch result {
                case .success(let page):
                    let data = (try? JSONEncoder().encode(page)) ?? Data("{}".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
                case .failure(let err):
                    let errObj = ["error": err.localizedDescription]
                    let data = (try? JSONSerialization.data(withJSONObject: errObj)) ?? Data("{}".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
                }
            }

        case ("GET", "/api/photo/thumb"):
            guard let id = query["id"] else {
                sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Missing id".utf8))
                return
            }
            PhotoLibraryManager.shared.fetchThumbnail(assetId: id) { data in
                if let data = data {
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "image/jpeg", extraHeaders: extraHeaders, body: data)
                } else {
                    self.sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not found".utf8))
                }
            }

        case ("GET", "/api/photo/full"):
            guard let id = query["id"] else {
                sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Missing id".utf8))
                return
            }
            PhotoLibraryManager.shared.fetchFullAssetData(assetId: id) { result in
                if let (data, filename, mime) = result {
                    var hdrs = extraHeaders
                    hdrs["Content-Disposition"] = "attachment; filename=\"\(filename)\""
                    DispatchQueue.main.async {
                        self.appState?.transferCount += 1
                        self.appState?.lastActivityText = "Sent photo \(filename)"
                    }
                    self.sendResponse(connection: connection, status: "200 OK", contentType: mime, extraHeaders: hdrs, body: data)
                } else {
                    self.sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not found".utf8))
                }
            }

        case ("GET", "/api/clipboard"):
            DispatchQueue.main.async {
                let text = UIPasteboard.general.string ?? ""
                self.sendJSON(connection: connection, object: ["text": text], extraHeaders: extraHeaders)
            }

        case ("POST", "/api/clipboard"):
            let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
            let text = json?["text"] as? String ?? ""
            DispatchQueue.main.async {
                UIPasteboard.general.string = text
                self.appState?.lastClipboardSync = text
                self.appState?.lastActivityText = "Clipboard synced"
                self.sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)
            }

        case ("GET", "/api/drops"):
            DispatchQueue.main.async {
                let drops = self.appState?.drops ?? []
                let data = (try? JSONEncoder().encode(drops)) ?? Data("[]".utf8)
                self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
            }

        case ("POST", "/api/drops"):
            let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
            let text = (json?["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let sender = json?["sender"] as? String ?? "PC Browser"
            DispatchQueue.main.async {
                if !text.isEmpty {
                    self.appState?.addDrop(text: text, sender: sender)
                    self.appState?.lastActivityText = "Drop received"
                }
                self.sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)
            }

        case ("GET", "/api/contacts"):
            let q = query["q"]
            ContactsManager.shared.fetchContacts(query: q) { result in
                switch result {
                case .success(let list):
                    let data = (try? JSONEncoder().encode(list)) ?? Data("[]".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
                case .failure(let err):
                    self.sendJSON(connection: connection, object: ["error": err.localizedDescription], extraHeaders: extraHeaders)
                }
            }

        case ("POST", "/api/contacts"):
            let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] ?? [:]
            let given = json["givenName"] as? String ?? ""
            let family = json["familyName"] as? String ?? ""
            let phone = json["phone"] as? String ?? ""
            let email = json["email"] as? String ?? ""
            let org = json["organization"] as? String ?? ""
            ContactsManager.shared.addContact(givenName: given, familyName: family, phone: phone, email: email, organization: org) { result in
                switch result {
                case .success:
                    self.sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)
                case .failure(let err):
                    self.sendJSON(connection: connection, object: ["error": err.localizedDescription], extraHeaders: extraHeaders)
                }
            }

        case ("PUT", "/api/contacts"):
            let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] ?? [:]
            guard let id = json["id"] as? String, !id.isEmpty else {
                sendJSON(connection: connection, object: ["error": "Missing contact id"], extraHeaders: extraHeaders)
                return
            }
            let given = json["givenName"] as? String ?? ""
            let family = json["familyName"] as? String ?? ""
            let phone = json["phone"] as? String ?? ""
            let email = json["email"] as? String ?? ""
            let org = json["organization"] as? String ?? ""
            ContactsManager.shared.updateContact(id: id, givenName: given, familyName: family, phone: phone, email: email, organization: org) { result in
                switch result {
                case .success:
                    self.sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)
                case .failure(let err):
                    self.sendJSON(connection: connection, object: ["error": err.localizedDescription], extraHeaders: extraHeaders)
                }
            }

        case ("DELETE", "/api/contacts"):
            guard let id = query["id"] else {
                sendJSON(connection: connection, object: ["error": "Missing contact id"], extraHeaders: extraHeaders)
                return
            }
            ContactsManager.shared.deleteContact(id: id) { result in
                switch result {
                case .success:
                    self.sendJSON(connection: connection, object: ["ok": true], extraHeaders: extraHeaders)
                case .failure(let err):
                    self.sendJSON(connection: connection, object: ["error": err.localizedDescription], extraHeaders: extraHeaders)
                }
            }

        default:
            sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not Found".utf8))
        }
    }

    // MARK: - Streaming Download with HTTP Range (206 Partial Content)

    private func parseByteRange(_ rangeHeader: String?, totalSize: Int64) -> (start: Int64, end: Int64)? {
        guard totalSize > 0,
              let rangeHeader = rangeHeader?.lowercased(),
              rangeHeader.hasPrefix("bytes=") else {
            return nil
        }
        let spec = rangeHeader.dropFirst(6).split(separator: ",", maxSplits: 1).first ?? ""
        let parts = spec.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }

        let startStr = String(parts[0]).trimmingCharacters(in: .whitespaces)
        let endStr = String(parts[1]).trimmingCharacters(in: .whitespaces)

        if startStr.isEmpty, let suffixLen = Int64(endStr), suffixLen > 0 {
            let start = max(0, totalSize - suffixLen)
            return (start, totalSize - 1)
        }
        guard let start = Int64(startStr), start >= 0, start < totalSize else {
            return nil
        }
        let end = Int64(endStr).map { min($0, totalSize - 1) } ?? (totalSize - 1)
        guard end >= start else { return nil }
        return (start, end)
    }

    private func sendDataWithRangeSupport(
        connection: NWConnection,
        data: Data,
        filename: String,
        mime: String,
        inline: Bool,
        rangeHeader: String?,
        extraHeaders: [String: String]
    ) {
        let total = Int64(data.count)
        let disposition = inline ? "inline" : "attachment; filename=\"\(filename)\""
        if let range = parseByteRange(rangeHeader, totalSize: total) {
            let slice = data.subdata(in: Int(range.start)..<Int(range.end + 1))
            var hdrs = extraHeaders
            hdrs["Accept-Ranges"] = "bytes"
            hdrs["Content-Range"] = "bytes \(range.start)-\(range.end)/\(total)"
            hdrs["Content-Disposition"] = disposition
            sendResponse(connection: connection, status: "206 Partial Content", contentType: mime, extraHeaders: hdrs, body: slice)
        } else {
            var hdrs = extraHeaders
            hdrs["Accept-Ranges"] = "bytes"
            hdrs["Content-Disposition"] = disposition
            sendResponse(connection: connection, status: "200 OK", contentType: mime, extraHeaders: hdrs, body: data)
        }
    }

    private func streamFileDownload(
        connection: NWConnection,
        fileURL: URL,
        filename: String,
        inline: Bool,
        rangeHeader: String?,
        extraHeaders: [String: String]
    ) {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let fileSize = attrs[.size] as? Int64,
              let handle = try? FileHandle(forReadingFrom: fileURL) else {
            sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Cannot read file".utf8))
            return
        }

        let mime = NetworkHelpers.mimeType(for: filename)
        let encodedName = filename.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? filename
        let disposition = inline ? "inline" : "attachment; filename=\"\(filename)\"; filename*=UTF-8''\(encodedName)"

        let byteRange = parseByteRange(rangeHeader, totalSize: fileSize)
        let startOffset = byteRange?.start ?? 0
        let endOffset = byteRange?.end ?? max(0, fileSize - 1)
        let contentLength = fileSize > 0 ? (endOffset - startOffset + 1) : 0

        if startOffset > 0 {
            try? handle.seek(toOffset: UInt64(startOffset))
        }

        let statusLine = byteRange != nil ? "HTTP/1.1 206 Partial Content" : "HTTP/1.1 200 OK"
        var headers = [
            statusLine,
            "Content-Type: \(mime)",
            "Content-Length: \(contentLength)",
            "Accept-Ranges: bytes",
            "Content-Disposition: \(disposition)",
            "Cache-Control: no-store",
            "Access-Control-Allow-Origin: *",
            "Connection: close"
        ]
        if let br = byteRange {
            headers.append("Content-Range: bytes \(br.start)-\(br.end)/\(fileSize)")
        }
        for (k, v) in extraHeaders { headers.append("\(k): \(v)") }
        let headerData = Data((headers.joined(separator: "\r\n") + "\r\n\r\n").utf8)

        connection.send(content: headerData, completion: .contentProcessed { [weak self] error in
            if error != nil {
                try? handle.close()
                connection.cancel()
                return
            }
            self?.sendNextFileChunk(connection: connection, handle: handle, remaining: contentLength)
        })
    }

    private func sendNextFileChunk(connection: NWConnection, handle: FileHandle, remaining: Int64) {
        if remaining <= 0 {
            try? handle.close()
            connection.send(content: Data(), isComplete: true, completion: .contentProcessed { _ in
                connection.cancel()
            })
            return
        }

        let chunkSize = Int(min(262_144, remaining)) // 256 KB
        let data = handle.readData(ofLength: chunkSize)
        if data.isEmpty {
            try? handle.close()
            connection.send(content: Data(), isComplete: true, completion: .contentProcessed { _ in
                connection.cancel()
            })
            return
        }

        let nextRemaining = remaining - Int64(data.count)
        connection.send(content: data, completion: .contentProcessed { [weak self] error in
            if error != nil {
                try? handle.close()
                connection.cancel()
                return
            }
            self?.sendNextFileChunk(connection: connection, handle: handle, remaining: nextRemaining)
        })
    }

    private func sendJSON(connection: NWConnection, object: [String: Any], extraHeaders: [String: String] = [:]) {
        let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data("{}".utf8)
        sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", extraHeaders: extraHeaders, body: data)
    }

    private func sendResponse(
        connection: NWConnection,
        status: String,
        contentType: String,
        extraHeaders: [String: String] = [:],
        body: Data
    ) {
        var headers = [
            "HTTP/1.1 \(status)",
            "Content-Type: \(contentType)",
            "Content-Length: \(body.count)",
            "Cache-Control: no-store",
            "Access-Control-Allow-Origin: *",
            "Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS",
            "Access-Control-Allow-Headers: Content-Type, Authorization, X-AirTransfer-Token",
            "Connection: close"
        ]
        for (k, v) in extraHeaders {
            headers.append("\(k): \(v)")
        }
        let headerString = headers.joined(separator: "\r\n") + "\r\n\r\n"
        var payload = Data(headerString.utf8)
        payload.append(body)

        connection.send(content: payload, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}
