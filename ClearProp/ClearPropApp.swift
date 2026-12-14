import SwiftUI

@main
struct ClearPropApp: App {
    @StateObject private var store = AppStore()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.scenePhase) private var phase
    @State private var clearing: HeldApp?

    var body: some View {
        Group {
            if store.s.onboarded { MainTabs() } else { OnboardingView() }
        }
        .tint(.cpYellowInk)
        .fullScreenCover(item: $clearing) { app in
            ClearanceFlow(app: app).environmentObject(store)
        }
        .onChange(of: phase) { _, p in
            if p == .active { store.rollDay(); checkPending() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .cpPending)) { _ in checkPending() }
        .onAppear { checkPending() }
    }

    private func checkPending() {
        guard clearing == nil, let app = Clearance.takePending(), !Clearance.isCleared(app) else { return }
        clearing = app
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            NavigationStack { DeckView() }
                .tabItem { Label("Flight deck", systemImage: "gauge.with.dots.needle.67percent") }
            NavigationStack { TestView() }
                .tabItem { Label("Practice test", systemImage: "checklist") }
            NavigationStack { LogbookView() }
                .tabItem { Label("Logbook", systemImage: "book.closed") }
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
