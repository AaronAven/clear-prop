import AppIntents
import Foundation

/// Run from a Shortcuts automation ("When Instagram is opened").
/// If the app is already cleared it finishes silently; otherwise it opens Clear Prop to the quiz.
struct HoldShortIntent: AppIntent, ForegroundContinuableIntent {
    static let title: LocalizedStringResource = "Hold App Short"
    static let description = IntentDescription("Sends you to Clear Prop for Part 107 questions unless that app is already cleared.")

    @Parameter(title: "App", default: .instagram)
    var app: HeldApp

    static var parameterSummary: some ParameterSummary {
        Summary("Hold \(\.$app) short")
    }

    init() {}
    init(app: HeldApp) { self.app = app }

    func perform() async throws -> some IntentResult {
        if Clearance.isCleared(app) { return .result() }
        Clearance.setPending(app)
        throw needsToContinueInForegroundError("\(app.rawValue) is holding short. Clear your questions to continue.") {
            NotificationCenter.default.post(name: .cpPending, object: nil)
        }
    }
}

/// Fallback building blocks if the one-step version asks for confirmation on your iOS version.
struct IsClearedIntent: AppIntent {
    static let title: LocalizedStringResource = "Is App Cleared"
    static let description = IntentDescription("Returns true if the app is inside its Clear Prop clearance window.")

    @Parameter(title: "App", default: .instagram)
    var app: HeldApp

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        .result(value: Clearance.isCleared(app))
    }
}

struct StartClearanceIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Clearance"
    static let description = IntentDescription("Opens Clear Prop to clear the chosen app.")
    static let openAppWhenRun: Bool = true

    @Parameter(title: "App", default: .instagram)
    var app: HeldApp

    @MainActor
    func perform() async throws -> some IntentResult {
        Clearance.setPending(app)
        NotificationCenter.default.post(name: .cpPending, object: nil)
        return .result()
    }
}

struct ClearPropShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: HoldShortIntent(),
                    phrases: ["Hold short with \(.applicationName)"],
                    shortTitle: "Hold App Short",
                    systemImageName: "hand.raised.fill")
    }
}
