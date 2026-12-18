import Foundation
import Network
import UIKit

final class LocalHTTPServer {
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.airshare.httpserver", qos: .userInitiated)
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
            throw NSError(domain: "AirShare", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid port"])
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
        DispatchQueue.main.async {
            self.appState?.isServerRunning = false
        }
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        receiveRequest(on: connection, buffer: Data(), expectedBodyLength: nil, headerEndIndex: nil)
    }

    private func receiveRequest(
        on connection: NWConnection,
        buffer: Data,
        expectedBodyLength: Int?,
        headerEndIndex: Int?
    ) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self = self else { return }
            if let error = error {
                connection.cancel()
                _ = error
                return
            }

            var acc = buffer
            if let data = data, !data.isEmpty {
                acc.append(data)
            }

            var hEnd = headerEndIndex
            var bodyLen = expectedBodyLength

            if hEnd == nil, let range = acc.range(of: Data("\r\n\r\n".utf8)) {
                hEnd = range.upperBound
                let headerData = acc.subdata(in: 0..<range.lowerBound)
                if let headerStr = String(data: headerData, encoding: .utf8) {
                    bodyLen = self.parseContentLength(from: headerStr)
                } else {
                    bodyLen = 0
                }
            }

            if let hEnd = hEnd, let bodyLen = bodyLen {
                let currentBodyCount = acc.count - hEnd
                if currentBodyCount >= bodyLen || isComplete {
                    let headerData = acc.subdata(in: 0..<hEnd)
                    let bodyEnd = min(acc.count, hEnd + bodyLen)
                    let bodyData = acc.subdata(in: hEnd..<bodyEnd)
                    self.processHTTPRequest(headerData: headerData, bodyData: bodyData, connection: connection)
                    return
                }
            } else if isComplete {
                connection.cancel()
                return
            }

            self.receiveRequest(on: connection, buffer: acc, expectedBodyLength: bodyLen, headerEndIndex: hEnd)
        }
    }

    private func parseContentLength(from header: String) -> Int {
        for line in header.components(separatedBy: "\r\n") {
            let parts = line.split(separator: ":", maxSplits: 1)
            if parts.count == 2 && parts[0].trimmingCharacters(in: .whitespaces).lowercased() == "content-length" {
                return Int(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0
            }
        }
        return 0
    }

    private func processHTTPRequest(headerData: Data, bodyData: Data, connection: NWConnection) {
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

        DispatchQueue.main.async {
            self.appState?.lastActivityText = "\(method) \(path)"
        }

        if method == "OPTIONS" {
            sendResponse(connection: connection, status: "204 No Content", contentType: "text/plain", body: Data())
            return
        }

        route(method: method, path: path, query: query, body: bodyData, connection: connection)
    }

    private func route(
        method: String,
        path: String,
        query: [String: String],
        body: Data,
        connection: NWConnection
    ) {
        switch (method, path) {
        case ("GET", "/"):
            sendResponse(connection: connection, status: "200 OK", contentType: "text/html; charset=utf-8", body: Data(WebDashboardHTML.content.utf8))

        case ("GET", "/api/info"):
            DispatchQueue.main.async {
                UIDevice.current.isBatteryMonitoringEnabled = true
                let level = UIDevice.current.batteryLevel
                let batteryPct = level >= 0 ? Int(level * 100) : 100
                let storage = NetworkHelpers.deviceStorageInfo()
                let info: [String: Any] = [
                    "deviceName": UIDevice.current.name,
                    "systemVersion": UIDevice.current.systemVersion,
                    "batteryPercent": batteryPct,
                    "freeStorage": NetworkHelpers.formatBytes(storage.freeBytes),
                    "totalStorage": NetworkHelpers.formatBytes(storage.totalBytes),
                    "ip": NetworkHelpers.getWiFiIPAddress() ?? "0.0.0.0",
                    "port": self.port
                ]
                let data = (try? JSONSerialization.data(withJSONObject: info)) ?? Data("{}".utf8)
                self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)
            }

        case ("GET", "/api/files"):
            let files = FileStorageManager.shared.listFiles()
            let data = (try? JSONEncoder().encode(files)) ?? Data("[]".utf8)
            sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)

        case ("POST", "/api/upload"):
            let rawName = query["name"] ?? "upload_\(Int(Date().timeIntervalSince1970))"
            let safeName = (rawName as NSString).lastPathComponent
            do {
                try FileStorageManager.shared.saveFile(data: body, named: safeName)
                DispatchQueue.main.async {
                    self.appState?.refreshFiles()
                    self.appState?.transferCount += 1
                }
                sendJSON(connection: connection, object: ["ok": true, "name": safeName])
            } catch {
                sendResponse(connection: connection, status: "500 Internal Server Error", contentType: "text/plain", body: Data(error.localizedDescription.utf8))
            }

        case ("GET", "/api/download"):
            guard let name = query["name"], let fileURL = FileStorageManager.shared.fileURL(for: name),
                  let data = try? Data(contentsOf: fileURL) else {
                sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("File not found".utf8))
                return
            }
            let mime = NetworkHelpers.mimeType(for: name)
            let encodedName = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
            let extra = ["Content-Disposition": "attachment; filename=\"\(name)\"; filename*=UTF-8''\(encodedName)"]
            DispatchQueue.main.async {
                self.appState?.transferCount += 1
            }
            sendResponse(connection: connection, status: "200 OK", contentType: mime, extraHeaders: extra, body: data)

        case ("DELETE", "/api/files"):
            guard let name = query["name"] else {
                sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Missing name".utf8))
                return
            }
            FileStorageManager.shared.deleteFile(named: name)
            DispatchQueue.main.async {
                self.appState?.refreshFiles()
            }
            sendJSON(connection: connection, object: ["ok": true])

        case ("GET", "/api/photos"):
            let offset = Int(query["offset"] ?? "0") ?? 0
            let limit = min(Int(query["limit"] ?? "40") ?? 40, 100)
            PhotoLibraryManager.shared.fetchAssets(offset: offset, limit: limit) { result in
                switch result {
                case .success(let page):
                    let data = (try? JSONEncoder().encode(page)) ?? Data("{}".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)
                case .failure(let err):
                    let errObj = ["error": err.localizedDescription]
                    let data = (try? JSONSerialization.data(withJSONObject: errObj)) ?? Data("{}".utf8)
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)
                }
            }

        case ("GET", "/api/photo/thumb"):
            guard let id = query["id"] else {
                sendResponse(connection: connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Missing id".utf8))
                return
            }
            PhotoLibraryManager.shared.fetchThumbnail(assetId: id) { data in
                if let data = data {
                    self.sendResponse(connection: connection, status: "200 OK", contentType: "image/jpeg", body: data)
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
                    let extra = ["Content-Disposition": "attachment; filename=\"\(filename)\""]
                    DispatchQueue.main.async {
                        self.appState?.transferCount += 1
                    }
                    self.sendResponse(connection: connection, status: "200 OK", contentType: mime, extraHeaders: extra, body: data)
                } else {
                    self.sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not found".utf8))
                }
            }

        case ("GET", "/api/clipboard"):
            DispatchQueue.main.async {
                let text = UIPasteboard.general.string ?? ""
                self.sendJSON(connection: connection, object: ["text": text])
            }

        case ("POST", "/api/clipboard"):
            let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
            let text = json?["text"] as? String ?? ""
            DispatchQueue.main.async {
                UIPasteboard.general.string = text
                self.appState?.lastClipboardSync = text
                self.sendJSON(connection: connection, object: ["ok": true])
            }

        case ("GET", "/api/drops"):
            DispatchQueue.main.async {
                let drops = self.appState?.drops ?? []
                let data = (try? JSONEncoder().encode(drops)) ?? Data("[]".utf8)
                self.sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)
            }

        case ("POST", "/api/drops"):
            let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
            let text = (json?["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let sender = json?["sender"] as? String ?? "PC Browser"
            DispatchQueue.main.async {
                if !text.isEmpty {
                    self.appState?.addDrop(text: text, sender: sender)
                }
                self.sendJSON(connection: connection, object: ["ok": true])
            }

        default:
            sendResponse(connection: connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not Found".utf8))
        }
    }

    private func sendJSON(connection: NWConnection, object: [String: Any]) {
        let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data("{}".utf8)
        sendResponse(connection: connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)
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
            "Access-Control-Allow-Origin: *",
            "Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS",
            "Access-Control-Allow-Headers: Content-Type",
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
