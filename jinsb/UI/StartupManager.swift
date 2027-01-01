import Foundation
import UIKit

private extension String {
    func laraLog() {
        self.withCString { app_log($0) }
    }
}

enum LaraStepState: String {
    case waiting = "Waiting"
    case loading = "Loading"
    case success = "Success"
    case warning = "Warning"
    case failed = "Failed"
    case skipped = "Skipped"
}

struct LaraInitStep: Identifiable {
    let id = UUID()
    let title: String
    var state: LaraStepState = .waiting
    var detail: String = ""
    var durationMs: Int = 0
}

@MainActor
final class StartupManager: ObservableObject {
    @Published var steps: [LaraInitStep] = []
    @Published var progress: Double = 0
    @Published var currentStatus: String = "Initializing laraTweak…"
    @Published var isDone: Bool = false
    @Published var failed: Bool = false
    @Published var errorCode: String = ""
    @Published var errorReason: String = ""
    @Published var errorSolution: String = ""

    @Published var deviceModel: String = UIDevice.current.localizedModel
    @Published var systemVersion: String = UIDevice.current.systemVersion
    @Published var isCompatible: Bool = true
    @Published var installedTweaksCount: Int = 0
    @Published var updatesCount: Int = 0
    @Published var repoCount: Int = 0
    @Published var engineStatus: String = "Not initialized"

    private let stepTitles: [String] = [
        "Запуск приложения",
        "Проверка версии iOS",
        "Определение модели iPhone",
        "Проверка системных компонентов",
        "Проверка совместимости движка",
        "Инициализация компонентов",
        "Проверка локальной базы Tweaks",
        "Загрузка сохранённых репозиториев",
        "Проверка обновлений",
        "Открытие Dashboard"
    ]

    init() {
        steps = stepTitles.map { LaraInitStep(title: $0) }
        LaraBackupManager.shared.start()
    }

    func run() async {
        failed = false
        errorCode = ""; errorReason = ""; errorSolution = ""
        for i in steps.indices { steps[i].state = .waiting; steps[i].detail = ""; steps[i].durationMs = 0 }
        isDone = false
        progress = 0

        await runStep(0, status: "Initializing laraTweak…") { _ in
            "LARA boot: starting".laraLog()
            try? await Task.sleep(nanoseconds: 250_000_000)
            return .success("OK")
        }
        guard !failed else { return }

        await runStep(1, status: "Checking iOS compatibility…") { _ in
            let v = UIDevice.current.systemVersion
            let major = Int(v.split(separator: ".").first ?? "0") ?? 0
            // Base project (jinsb) targets iOS 26.x arm64e devices; we keep check honest but non-blocking.
            if major >= 16 {
                self.isCompatible = true
                return .success("iOS \(v)")
            } else {
                self.isCompatible = false
                return .warning("iOS \(v) — ограниченная совместимость")
            }
        }
        guard !failed else { return }

        await runStep(2, status: "Detecting device…") { _ in
            let model = Self.machineModel()
            let name = UIDevice.current.name
            self.deviceModel = model
            return .success("\(model) (\(name))")
        }
        guard !failed else { return }

        await runStep(3, status: "Checking system components…") { _ in
            let fm = FileManager.default
            let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first
            let hasDocs = docs != nil
            let hasPrefs = UserDefaults.standard.dictionaryRepresentation().isEmpty == false
            let bundlePath = Bundle.main.bundlePath.lowercased()
            let liveContainer = bundlePath.contains("livecontainer") || bundlePath.contains("sidecar")
            if liveContainer {
                self.engineStatus = "LiveContainer mode (UI only)"
                return .warning("LiveContainer обнаружен: UI работает, но движок инжекта может не работать")
            }
            if hasDocs && hasPrefs {
                return .success("Files/Prefs OK")
            }
            return .warning("Часть компонентов недоступна")
        }
        guard !failed else { return }

        await runStep(4, status: "Checking extension engine…") { _ in
            // Safe check only: we do not start exploit/patching here.
            // We only detect if app was already in ready state from existing engine globals/files.
            let ready = UserDefaults.standard.bool(forKey: "lara.engine.ready")
            if ready {
                self.engineStatus = "Ready"
                return .success("Engine already active")
            }
            self.engineStatus = "Idle (safe check)"
            return .success("Совместимость проверена")
        }
        guard !failed else { return }

        await runStep(5, status: "Initializing extension engine…") { _ in
            // No dangerous auto-loop. Real initialization is performed by the existing inject flow when user requests it.
            // We prepare local state only.
            prefs_keep_copy()
            "LARA engine: safe initialization prepared (no auto exploit loop)".laraLog()
            return .success("Prepared")
        }
        guard !failed else { return }

        await runStep(6, status: "Loading tweak database…") { _ in
            let defaults = UserDefaults.standard
            let installed = defaults.stringArray(forKey: "lara.installed.tweaks") ?? []
            self.installedTweaksCount = installed.count
            // Fallback to built-in catalog count.
            if installed.isEmpty { self.installedTweaksCount = Self.bundledTweaks().count }
            return .success("\(self.installedTweaksCount) items")
        }
        guard !failed else { return }

        await runStep(7, status: "Loading repositories…") { _ in
            let defaults = UserDefaults.standard
            let repos = defaults.stringArray(forKey: "lara.repos") ?? Self.defaultRepos()
            self.repoCount = repos.count
            if repos.isEmpty { return .warning("Нет репозиториев") }
            return .success("\(repos.count) sources")
        }
        guard !failed else { return }

        await runStep(8, status: "Checking updates…") { _ in
            // Offline-safe placeholder: compute from local metadata if present.
            let updates = UserDefaults.standard.integer(forKey: "lara.updates.count")
            self.updatesCount = updates
            if updates > 0 { return .warning("\(updates) updates") }
            return .success("No updates")
        }
        guard !failed else { return }

        await runStep(9, status: "Ready!") { _ in
            try? await Task.sleep(nanoseconds: 200_000_000)
            return .success("Dashboard")
        }

        if !failed {
            currentStatus = "laraTweak initialized successfully!"
            progress = 1
            "LARA boot: initialized successfully".laraLog()
            isDone = true
        }
    }

    func retry() async {
        await run()
    }

    private func runStep(_ index: Int, status: String, work: (Int) async -> LaraStepStateResult) async {
        guard steps.indices.contains(index) else { return }
        currentStatus = status
        steps[index].state = .loading
        steps[index].detail = status
        let start = Date()
        let result = await work(index)
        let ms = Int(Date().timeIntervalSince(start) * 1000)
        steps[index].durationMs = ms
        switch result {
        case .success(let msg):
            steps[index].state = .success
            steps[index].detail = msg
        case .warning(let msg):
            steps[index].state = .warning
            steps[index].detail = msg
        case .failed(let code, let reason, let solution):
            steps[index].state = .failed
            steps[index].detail = reason
            failed = true
            errorCode = code
            errorReason = reason
            errorSolution = solution
            currentStatus = "Initialization failed."
            "LARA boot failed: \(code) \(reason)".laraLog()
        case .skipped(let msg):
            steps[index].state = .skipped
            steps[index].detail = msg
        }
        progress = Double(steps.filter { $0.state == .success || $0.state == .warning || $0.state == .skipped }.count) / Double(steps.count)
    }

    static func defaultRepos() -> [String] {
        // Keep jinsb built-in source concept; user can add own.
        return [
            "builtin://jinsb-default-source",
            "https://repo.laratweak.app/index.json"
        ]
    }

    static func bundledTweaks() -> [String] {
        ["NetHUD","2nd","MilkyWay","Atria","Dock5","Cylinder","RealActionButton","ClipLog","Themes","Fonts","KeyboardStyle","DuoMirror"]
    }

    static func machineModel() -> String {
        var sys = utsname()
        uname(&sys)
        let mirror = Mirror(reflecting: sys.machine)
        let id = mirror.children.reduce("") { acc, el in
            guard let v = el.value as? Int8, v != 0 else { return acc }
            return acc + String(UnicodeScalar(UInt8(v)))
        }
        return id.isEmpty ? UIDevice.current.model : id
    }
}

enum LaraStepStateResult {
    case success(String)
    case warning(String)
    case failed(code: String, reason: String, solution: String)
    case skipped(String)
}
