import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private let appGroupId = "group.com.airtransfer.local"
    private let statusLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .large)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        processSharedItems()
    }

    private func setupUI() {
        view.backgroundColor = UIColor.systemBackground
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.startAnimating()

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "Sending to AirTransfer..."
        statusLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0

        view.addSubview(spinner)
        view.addSubview(statusLabel)

        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -20),
            statusLabel.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 16),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
    }

    private func processSharedItems() {
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        let group = DispatchGroup()
        var savedCount = 0
        let lock = NSLock()

        let incomingDir: URL? = {
            guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
                return nil
            }
            let dir = containerURL.appendingPathComponent("Incoming", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }()

        for item in items {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.item.identifier) {
                    group.enter()
                    provider.loadFileRepresentation(forTypeIdentifier: UTType.item.identifier) { url, _ in
                        guard let url = url else {
                            group.leave()
                            return
                        }
                        if let incomingDir = incomingDir {
                            let dest = Self.uniqueDestination(in: incomingDir, filename: url.lastPathComponent)
                            if (try? FileManager.default.copyItem(at: url, to: dest)) != nil {
                                lock.lock(); savedCount += 1; lock.unlock()
                            }
                            group.leave()
                        } else {
                            // Fallback when sideloaded with free Apple ID (no App Group): stream to local server on 8080/1111
                            self.uploadToLocalServer(fileURL: url) { ok in
                                if ok {
                                    lock.lock(); savedCount += 1; lock.unlock()
                                }
                                group.leave()
                            }
                        }
                    }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    group.enter()
                    provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { data, _ in
                        if let text = data as? String {
                            let name = "SharedNote_\(Int(Date().timeIntervalSince1970)).txt"
                            if let incomingDir = incomingDir {
                                let dest = Self.uniqueDestination(in: incomingDir, filename: name)
                                if (try? Data(text.utf8).write(to: dest)) != nil {
                                    lock.lock(); savedCount += 1; lock.unlock()
                                }
                                group.leave()
                            } else {
                                let temp = FileManager.default.temporaryDirectory.appendingPathComponent(name)
                                try? Data(text.utf8).write(to: temp)
                                self.uploadToLocalServer(fileURL: temp) { ok in
                                    try? FileManager.default.removeItem(at: temp)
                                    if ok {
                                        lock.lock(); savedCount += 1; lock.unlock()
                                    }
                                    group.leave()
                                }
                            }
                        } else {
                            group.leave()
                        }
                    }
                }
            }
        }

        group.notify(queue: .main) {
            if savedCount > 0 {
                self.finish(message: "Added \(savedCount) item(s) to AirTransfer!")
            } else if incomingDir == nil {
                self.finish(message: "Start AirTransfer server or use 'Open in AirTransfer' to import.")
            } else {
                self.finish(message: "Done")
            }
        }
    }

    private func uploadToLocalServer(fileURL: URL, completion: @escaping (Bool) -> Void) {
        let filename = fileURL.lastPathComponent.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "SharedFile"
        let portsToTry = [8080, 1111, 8000, 8888]
        tryUpload(fileURL: fileURL, encodedName: filename, ports: portsToTry, index: 0, completion: completion)
    }

    private func tryUpload(fileURL: URL, encodedName: String, ports: [Int], index: Int, completion: @escaping (Bool) -> Void) {
        guard index < ports.count,
              let url = URL(string: "http://127.0.0.1:\(ports[index])/api/upload?name=\(encodedName)") else {
            completion(false)
            return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 3.0
        URLSession.shared.uploadTask(with: req, fromFile: fileURL) { _, response, error in
            if error == nil, let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                completion(true)
            } else {
                self.tryUpload(fileURL: fileURL, encodedName: encodedName, ports: ports, index: index + 1, completion: completion)
            }
        }.resume()
    }

    private func finish(message: String) {
        spinner.stopAnimating()
        statusLabel.text = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
        }
    }

    private static func uniqueDestination(in folder: URL, filename: String) -> URL {
        let base = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        var candidate = folder.appendingPathComponent(filename)
        var i = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            let next = ext.isEmpty ? "\(base) (\(i))" : "\(base) (\(i)).\(ext)"
            candidate = folder.appendingPathComponent(next)
            i += 1
        }
        return candidate
    }
}
