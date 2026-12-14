import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    @State private var step = 0

    var body: some View {
        switch step {
        case 0: welcome
        case 1: FlightPlanStep { step = 2 } back: { step = 0 }
        default: AppPickStep { finish() } back: { step = 1 }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "airplane.departure").foregroundStyle(Color.cpYellow)
                Text("Clear Prop").font(.headline)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24).padding(.top, 8)
            DroneScene(mode: .hold)
                .frame(height: 280)
                .padding(.top, 8)
            VStack(alignment: .leading, spacing: 12) {
                Text("Your apps hold short until you're cleared.")
                    .font(.system(size: 40, weight: .bold)).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Answer a few real Part 107 questions to unlock Instagram, TikTok and anything else that eats your study time.")
                    .font(.body).foregroundStyle(Color(white: 0.75))
            }
            .padding(24)
            Spacer()
            VStack(spacing: 8) {
                PrimaryButton(title: "Get started") { step = 1 }
                Button("Skip, load a sample pilot") { store.loadSample() }
                    .foregroundStyle(Color.cpYellow).frame(minHeight: 44)
            }
            .padding(.horizontal, 24).padding(.bottom, 20)
        }
        .background(Color.cpTar.ignoresSafeArea())
    }

    private func finish() {
        var st = store.s
        st.onboarded = true
        store.s = st
    }
}

struct FlightPlanStep: View {
    @EnvironmentObject var store: AppStore
    let next: () -> Void
    let back: () -> Void
    var body: some View {
        Form {
            Section {
                DatePicker("Knowledge test date", selection: $store.s.exam, in: Date()..., displayedComponents: .date)
            } header: { Text("When is your test?") }
            Section {
                Picker("Questions per clearance", selection: $store.s.per) {
                    ForEach([3, 5, 10], id: \.self) { Text("\($0)").tag($0) }
                }.pickerStyle(.segmented)
            } header: { Text("Questions per clearance") }
            Section {
                Picker("Cleared for", selection: $store.s.win) {
                    ForEach([10, 15, 30], id: \.self) { Text("\($0) min").tag($0) }
                }.pickerStyle(.segmented)
            } header: { Text("Cleared for") } footer: {
                Text("The real test is 60 multiple-choice questions in 2 hours, and you need 70% to pass.")
            }
            Section { PrimaryButton(title: "Continue", action: next) }.listRowBackground(Color.clear)
        }
        .navigationTitle("Flight plan")
        .safeAreaInset(edge: .top) {
            HStack { Button("Back", action: back).padding(.horizontal); Spacer() }
                .overlay(Text("Set your flight plan").font(.headline))
                .padding(.vertical, 8)
        }
    }
}

struct AppPickStep: View {
    @EnvironmentObject var store: AppStore
    let done: () -> Void
    let back: () -> Void
    let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Button("Back", action: back)
                Text("What should hold short?").font(.largeTitle.bold())
                Text("You'll connect each one to an iPhone Shortcuts automation in the next step.")
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(HeldApp.allCases) { app in
                        let on = store.s.apps.contains(app)
                        Button {
                            var st = store.s
                            if on { st.apps.removeAll { $0 == app } } else { st.apps.append(app) }
                            store.s = st
                        } label: {
                            VStack(spacing: 8) {
                                AppTile(app: app, size: 48)
                                Text(app.rawValue).font(.footnote).foregroundStyle(.primary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 96)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? Color.cpYellow : .clear, lineWidth: 2))
                            .overlay(alignment: .topTrailing) {
                                if on { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.cpYellow).padding(6) }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                PrimaryButton(title: "Continue", action: done)
                    .disabled(store.s.apps.isEmpty)
                    .opacity(store.s.apps.isEmpty ? 0.5 : 1)
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
    }
}
