import Foundation
import UIKit

final class LaraBackupManager {
    static let shared = LaraBackupManager()
    private let fileName = "lara_tweaks_backup.json"
    private var observer: NSObjectProtocol?

    private init() {}

    var backupURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(fileName)
    }

    func start() {
        restoreIfNeeded()
        backupNow()
        observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.backupNow()
        }
    }

    func backupNow() {
        let defaults = UserDefaults.standard
        let dict = defaults.dictionaryRepresentation()
        var prefs: [String: Any] = [:]
        for (k, v) in dict {
            if k.hasPrefix("pref.") || k.hasPrefix("lara.") || k == "injectOnLaunch" || k == "returnToHomeScreen" {
                // Only JSON-safe values
                if JSONSerialization.isValidJSONObject([ "v": [v] ]) || (v is String) || (v is NSNumber) || (v is Bool) || (v is Int) || (v is Double) || (v is [Any]) || (v is [String: Any]) {
                    prefs[k] = v
                }
            }
        }
        guard JSONSerialization.isValidJSONObject(prefs),
              let url = backupURL,
              let data = try? JSONSerialization.data(withJSONObject: prefs, options: [.prettyPrinted, .sortedKeys]) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func restoreIfNeeded() {
        guard let url = backupURL,
              let data = try? Data(contentsOf: url),
              let prefs = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        let d = UserDefaults.standard
        var restored = 0
        for (k, v) in prefs {
            if d.object(forKey: k) == nil {
                d.set(v, forKey: k)
                restored += 1
            }
        }
        if d.object(forKey: "injectOnLaunch") == nil {
            d.set(true, forKey: "injectOnLaunch")
        }
        if restored > 0 {
            d.synchronize()
            NSLog("[laraTweak] restored %d prefs from backup", restored)
        }
    }

    @discardableResult
    func importBackup(from url: URL) -> Bool {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url),
              let prefs = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        let d = UserDefaults.standard
        for (k, v) in prefs { d.set(v, forKey: k) }
        d.synchronize()
        backupNow()
        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: nil)
        return true
    }

    func exportURL() -> URL? {
        backupNow()
        guard let url = backupURL, FileManager.default.fileExists(atPath: url.path) else { return nil }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("laraTweak-config.json")
        try? FileManager.default.removeItem(at: temp)
        do {
            try FileManager.default.copyItem(at: url, to: temp)
            return temp
        } catch {
            return url
        }
    }
}
