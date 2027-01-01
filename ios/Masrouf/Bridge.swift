import UIKit
import UserNotifications

struct BridgeError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum Bridge {
    static func encode(_ obj: [String: Any]) -> String {
        guard let d = try? JSONSerialization.data(withJSONObject: obj, options: [.fragmentsAllowed]),
              let s = String(data: d, encoding: .utf8) else { return "{\"ok\":false,\"error\":\"encode\"}" }
        return s
    }

    static func handle(cmd: String, args: [String: Any], vc: WebViewController,
                       done: @escaping (Result<Any?, Error>) -> Void) {
        func str(_ k: String) throws -> String {
            guard let v = args[k] as? String else { throw BridgeError(message: "Missing \(k)") }
            return v
        }
        do {
            switch cmd {
            case "info":
                done(.success(["platform": "ios",
                               "shellVersion": WebUpdates.shellVersion,
                               "bundledVersion": WebUpdates.bundledVersion,
                               "activeVersion": WebUpdates.activeVersion]))
            case "loadData":
                done(.success(try? String(contentsOf: Storage.dataFile, encoding: .utf8)))
            case "saveData":
                try Data(try str("json").utf8).write(to: Storage.dataFile, options: .atomic)
                done(.success(true))
            case "savePhoto":
                let name = try Storage.safeName(try str("name"))
                guard let d = Data(base64Encoded: try str("base64"), options: .ignoreUnknownCharacters) else {
                    throw BridgeError(message: "Bad photo data")
                }
                try d.write(to: Storage.photosDir.appendingPathComponent(name), options: .atomic)
                done(.success("photos/\(name)"))
            case "deletePhoto":
                let name = try Storage.safeName(try str("name"))
                try? FileManager.default.removeItem(at: Storage.photosDir.appendingPathComponent(name))
                done(.success(true))
            case "getKey":
                done(.success(Keychain.get("apiKey")))
            case "setKey":
                Keychain.set("apiKey", (args["value"] as? String) ?? "")
                done(.success(true))
            case "installUpdate":
                try WebUpdates.install(html: try str("html"), version: try str("version"),
                                       sha256: (args["sha256"] as? String) ?? "")
                done(.success(true))
            case "resetUpdate":
                WebUpdates.reset(); done(.success(true))
            case "appReady":
                WebUpdates.confirm(); done(.success(true))
            case "reload":
                DispatchQueue.main.async { vc.reloadApp() }
                done(.success(true))
            case "openUrl":
                let s = try str("url")
                guard s.hasPrefix("https://"), let u = URL(string: s) else { throw BridgeError(message: "Only https links can be opened") }
                DispatchQueue.main.async { UIApplication.shared.open(u) }
                done(.success(true))
            case "notifPermission":
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
                    done(.success(ok ? "granted" : "denied"))
                }
            case "scheduleReminders":
                Reminders.schedule(args["items"] as? [[String: Any]] ?? [])
                done(.success(true))
            case "shareText":
                let name = try Storage.safeName(try str("name"))
                let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
                try Data(try str("text").utf8).write(to: url, options: .atomic)
                DispatchQueue.main.async {
                    let av = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    av.popoverPresentationController?.sourceView = vc.view
                    av.popoverPresentationController?.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 1, height: 1)
                    vc.present(av, animated: true)
                }
                done(.success(true))
            case "shareFile":
                let name = try Storage.safeName(try str("name"))
                guard let data = Data(base64Encoded: try str("b64")) else { throw BridgeError(message: "Bad file data") }
                let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
                try data.write(to: url, options: .atomic)
                DispatchQueue.main.async {
                    let av = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    av.popoverPresentationController?.sourceView = vc.view
                    av.popoverPresentationController?.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 1, height: 1)
                    vc.present(av, animated: true)
                }
                done(.success(true))
            case "http":
                try http(args, done: done)
            default:
                throw BridgeError(message: "Unknown command: \(cmd)")
            }
        } catch {
            done(.failure(error))
        }
    }

    /// Network requests go through the app so browser CORS rules don't apply. https only.
    private static func http(_ args: [String: Any], done: @escaping (Result<Any?, Error>) -> Void) throws {
        guard let s = args["url"] as? String, s.hasPrefix("https://"), let url = URL(string: s) else {
            throw BridgeError(message: "Only https requests are allowed")
        }
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 90)
        req.httpMethod = (args["method"] as? String) ?? "GET"
        (args["headers"] as? [String: Any])?.forEach { k, v in req.setValue("\(v)", forHTTPHeaderField: k) }
        if let b = args["body"] as? String, !b.isEmpty { req.httpBody = Data(b.utf8) }
        URLSession.shared.dataTask(with: req) { data, resp, err in
            if let err = err { done(.failure(err)); return }
            let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
            let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            done(.success(["status": status, "text": text]))
        }.resume()
    }
}
