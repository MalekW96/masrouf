import Foundation
import Security
import CryptoKit
import UserNotifications

enum Storage {
    static var docs: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static var dataFile: URL { docs.appendingPathComponent("data.json") }
    static var photosDir: URL {
        let d = docs.appendingPathComponent("photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    /// Keep only safe filename characters so paths can't escape their folder.
    static func safeName(_ name: String) throws -> String {
        let last = name.split(separator: "/").last.map(String.init) ?? ""
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")
        let cleaned = String(last.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
        guard !cleaned.isEmpty, cleaned != ".", cleaned != ".." else { throw BridgeError(message: "Bad file name") }
        return cleaned
    }
}

/// In-app updates of the page. A downloaded page is used only while it is newer than the built-in one;
/// if it fails to start twice in a row it is removed automatically.
enum WebUpdates {
    private static var dir: URL { Storage.docs.appendingPathComponent("web", isDirectory: true) }
    private static var file: URL { dir.appendingPathComponent("index.html") }
    private static var versionFile: URL { dir.appendingPathComponent("version.txt") }
    private static let defaults = UserDefaults.standard

    static var shellVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        return "\(v).\(b)"
    }

    static var bundledVersion: String {
        guard let u = Bundle.main.url(forResource: "version", withExtension: "txt", subdirectory: "Web"),
              let s = try? String(contentsOf: u, encoding: .utf8) else { return "0" }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static var downloadedVersion: String? {
        (try? String(contentsOf: versionFile, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static var updateIsActive: Bool {
        guard let v = downloadedVersion, FileManager.default.fileExists(atPath: file.path) else { return false }
        return compare(v, bundledVersion) > 0
    }

    static var activeVersion: String { updateIsActive ? (downloadedVersion ?? bundledVersion) : bundledVersion }

    static func indexHTML() -> Data? {
        if updateIsActive, let d = try? Data(contentsOf: file) { return d }
        guard let u = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") else { return nil }
        return try? Data(contentsOf: u)
    }

    static func install(html: String, version: String, sha256: String) throws {
        let data = Data(html.utf8)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard !sha256.isEmpty, digest.lowercased() == sha256.lowercased() else {
            throw BridgeError(message: "the download was damaged (checksum mismatch)")
        }
        guard html.contains("const APP_VERSION=\"\(version)\"") else {
            throw BridgeError(message: "the downloaded file is not version \(version)")
        }
        guard compare(version, bundledVersion) > 0 else {
            throw BridgeError(message: "it is not newer than the built-in version")
        }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
        try Data(version.utf8).write(to: versionFile, options: .atomic)
        defaults.set(false, forKey: "updateConfirmed")
        defaults.set(0, forKey: "updateLaunches")
    }

    static func reset() {
        try? FileManager.default.removeItem(at: dir)
        defaults.set(true, forKey: "updateConfirmed")
        defaults.set(0, forKey: "updateLaunches")
    }

    static func confirm() {
        defaults.set(true, forKey: "updateConfirmed")
        defaults.set(0, forKey: "updateLaunches")
    }

    static func checkRollback() {
        guard updateIsActive else { return }
        if defaults.object(forKey: "updateConfirmed") == nil || defaults.bool(forKey: "updateConfirmed") { return }
        let n = defaults.integer(forKey: "updateLaunches") + 1
        if n > 2 { reset() } else { defaults.set(n, forKey: "updateLaunches") }
    }

    static func compare(_ a: String, _ b: String) -> Int {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }
        let y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let d = (i < x.count ? x[i] : 0) - (i < y.count ? y[i] : 0)
            if d != 0 { return d }
        }
        return 0
    }
}

enum Keychain {
    private static let service = "com.masrouf.app"

    static func get(_ key: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: key,
                                kSecReturnData as String: true,
                                kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    static func set(_ key: String, _ value: String) {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: service,
                                   kSecAttrAccount as String: key]
        SecItemDelete(base as CFDictionary)
        guard !value.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }
}

/// One-shot "week closes" reminders; the page sends the next ~10 every time data changes.
enum Reminders {
    static func schedule(_ items: [[String: Any]]) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { pending in
            let old = pending.map(\.identifier).filter { $0.hasPrefix("masrouf-week-") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            let now = Date()
            for (i, item) in items.enumerated() {
                guard let ms = (item["at"] as? NSNumber)?.doubleValue else { continue }
                let date = Date(timeIntervalSince1970: ms / 1000)
                if date <= now { continue }
                let content = UNMutableNotificationContent()
                content.title = item["title"] as? String ?? "Masrouf"
                content.body = item["body"] as? String ?? ""
                content.sound = .default
                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                center.add(UNNotificationRequest(identifier: "masrouf-week-\(i)", content: content, trigger: trigger))
            }
        }
    }
}
