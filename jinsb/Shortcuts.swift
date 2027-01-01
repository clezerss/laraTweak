//  Shortcuts.swift - the action "Inject" for the Shortcuts app, Siri and the Action button.
//  iOS starts laraTweak in the background for it. (Injection itself: inject_in_background in ViewController.m.)
import AppIntents

struct InjectFailure: Error, CustomLocalizedStringResourceConvertible {
    let text: String
    var localizedStringResource: LocalizedStringResource { "\(text)" }
}

struct InjectIntent: AppIntent {
    static let title: LocalizedStringResource = "Inject laraTweak"
    static let description = IntentDescription("Applies laraTweak tweaks without opening the app.")
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult {
        let why: String? = await withCheckedContinuation { c in inject_in_background { c.resume(returning: $0) } }
        if let why { throw InjectFailure(text: why) }
        return .result()
    }
}

struct LaraTweakShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: InjectIntent(), phrases: ["Inject with \(.applicationName)", "Apply tweaks with \(.applicationName)"], shortTitle: "Inject", systemImageName: "bolt.fill")
    }
}
