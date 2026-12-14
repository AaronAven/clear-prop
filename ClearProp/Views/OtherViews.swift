import SwiftUI

// MARK: Practice test
struct TestView: View {
    @EnvironmentObject var store: AppStore
    @State private var running: Int?
    @State private var result: TestResult?
    @State private var showPaywall = false

    struct TestResult: Identifiable {
        let id = UUID()
        let score: Int
        let right: Int
        let total: Int
        let byArea: [Area: (Int, Int)]
        let missed: [Question]
        let seconds: TimeInterval
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Timed like the real thing, with no hints until the end.").foregroundStyle(.secondary)
                VStack(spacing: 4) {
                    Text("20").font(.system(size: 56, weight: .bold, design: .rounded))
                    Text("questions · 40 minutes · 70% to pass").font(.footnote).foregroundStyle(Color(white: 0.7))
                }
                .foregroundStyle(.white).frame(maxWidth: .infinity).padding(22)
                .background(Color.cpTar, in: RoundedRectangle(cornerRadius: 22))
                VStack(spacing: 0) {
                    ForEach(Area.allCases) { a in
                        HStack { Text(a.title); Spacer(); Text("\(QuestionBank.all.filter { $0.a == a }.count) in bank").foregroundStyle(.secondary) }
                            .padding(.horizontal, 14).frame(minHeight: 46)
                        if a != Area.allCases.last { Divider().padding(.leading, 14) }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                PrimaryButton(title: "Start practice test") { running = 20 }
                Button { if store.s.pro { running = 60 } else { showPaywall = true } } label: {
                    Text("Full 60-question test").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                }
                .foregroundStyle(.primary)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14))
                if let last = store.s.lastTest {
                    Text("Last attempt: \(last)% (\(last >= 70 ? "pass" : "not yet"))").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Practice test")
        .fullScreenCover(item: Binding(get: { running.map { TestCount(n: $0) } }, set: { running = $0?.n })) { tc in
            QuizView(session: QuizSession(mode: .test, questions: store.pick(tc.n, generatedShare: 0.2), store: store, minutes: tc.n * 2),
                     onFinish: { s in finish(s) }, onClose: { running = nil })
        }
        .sheet(item: $result) { r in TestResultView(result: r) }
        .sheet(isPresented: $showPaywall) { PaywallView(limitHit: false) }
    }

    struct TestCount: Identifiable { let n: Int; var id: Int { n } }

    private func finish(_ s: QuizSession) {
        var by: [Area: (Int, Int)] = [:]
        for (q, ok) in s.results {
            let cur = by[q.a] ?? (0, 0)
            by[q.a] = (cur.0 + (ok ? 1 : 0), cur.1 + 1)
        }
        let r = TestResult(score: s.score, right: s.results.filter { $0.1 }.count, total: s.results.count, byArea: by,
                           missed: s.results.filter { !$0.1 }.map { $0.0 }, seconds: Date().timeIntervalSince(s.started))
        var st = store.s
        st.lastTest = r.score
        store.s = st
        running = nil
        result = r
    }
}

struct TestResultView: View {
    let result: TestView.TestResult
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 6) {
                        Text("\(result.score)%").font(.system(size: 64, weight: .bold, design: .rounded))
                        Text(result.score >= 70 ? "Pass" : "Not yet: 70% to pass")
                            .font(.headline).foregroundStyle(result.score >= 70 ? Color.cpGreen : Color.cpYellowInk)
                        Text("\(result.right) of \(result.total) correct in \(mmss(result.seconds))").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                Section("By area") {
                    ForEach(Area.allCases.filter { result.byArea[$0] != nil }) { a in
                        let v = result.byArea[a] ?? (0, 0)
                        HStack { Text(a.title); Spacer(); Text("\(v.0)/\(v.1)").monospacedDigit() }
                    }
                }
                if !result.missed.isEmpty {
                    Section("Missed") {
                        ForEach(result.missed) { q in MissedRow(q: q) }
                    }
                }
            }
            .navigationTitle("Result")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct MissedRow: View {
    let q: Question
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AreaTag(area: q.a)
            Text(q.q).font(.subheadline.weight(.semibold))
            Text(q.o[q.c]).foregroundStyle(Color.cpGreen).font(.subheadline.weight(.semibold))
            Text(q.x).font(.subheadline)
            Text(q.r).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: Logbook
struct LogbookView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab = 0
    @State private var drilling = false
    var missed: [Question] { store.s.missed.compactMap { QuestionBank.byId[$0] } }

    var body: some View {
        List {
            Picker("", selection: $tab) {
                Text("Missed (\(missed.count))").tag(0)
                Text("Clearances (\(store.s.log.count))").tag(1)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            if tab == 0 {
                if missed.isEmpty {
                    Text("No missed questions. Questions you get wrong land here with the right answer and the reason.").foregroundStyle(.secondary)
                } else {
                    Button("Drill all \(missed.count)") { drilling = true }.font(.headline)
                    ForEach(missed) { q in MissedRow(q: q) }
                }
            } else {
                if store.s.log.isEmpty {
                    Text("No clearances yet.").foregroundStyle(.secondary)
                }
                ForEach(Array(store.s.log.reversed().prefix(40))) { e in
                    HStack(spacing: 12) {
                        AppTile(app: e.app)
                        VStack(alignment: .leading) {
                            Text(e.app.rawValue)
                            Text("\(e.q) questions cleared").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(e.t, style: .relative).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Logbook")
        .fullScreenCover(isPresented: $drilling) {
            QuizView(session: QuizSession(mode: .drill("missed questions"), questions: store.pick(min(15, missed.count), pool: missed.map(\.id)), store: store)) {
                drilling = false
            }
        }
    }
}

// MARK: Settings
struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var showPaywall = false
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section("Flight plan") {
                DatePicker("Knowledge test date", selection: $store.s.exam, displayedComponents: .date)
                Picker("Questions per clearance", selection: $store.s.per) { ForEach([3, 5, 10], id: \.self) { Text("\($0)").tag($0) } }
                Picker("Cleared for", selection: $store.s.win) { ForEach([10, 15, 30], id: \.self) { Text("\($0) min").tag($0) } }
            }
            Section("Apps holding short") {
                ForEach(HeldApp.allCases) { app in
                    Toggle(isOn: Binding(get: { store.s.apps.contains(app) }, set: { on in
                        var st = store.s
                        if on { if !st.apps.contains(app) { st.apps.append(app) } } else { st.apps.removeAll { $0 == app } }
                        store.s = st
                    })) { HStack { AppTile(app: app, size: 28); Text(app.rawValue) } }
                }
                NavigationLink("Set up the lock in Shortcuts") { LockSetupView() }
            }
            Section("Subscription") {
                Button { showPaywall = true } label: {
                    HStack { Text("Clear Prop Pro").foregroundStyle(.primary); Spacer(); Text(store.s.pro ? "Active" : "Free").foregroundStyle(.secondary) }
                }
            }
            Section("Prototype") {
                Button("Load a sample pilot") { store.loadSample() }
                Button("Replay onboarding") { var st = store.s; st.onboarded = false; store.s = st }
                Button("Start over", role: .destructive) { confirmReset = true }
            }
            Section {
                Text("Questions are written from 14 CFR Part 107, the Remote Pilot Study Guide, the PHAK and the AIM. Not affiliated with the FAA. Payments are simulated in this build.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showPaywall) { PaywallView(limitHit: false) }
        .confirmationDialog("Erase all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Erase everything", role: .destructive) { store.reset() }
        }
    }
}

// MARK: Paywall (prototype)
struct PaywallView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let limitHit: Bool
    @State private var plan = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                DroneScene(mode: .hold).frame(height: 200).clipShape(RoundedRectangle(cornerRadius: 20))
                Text(limitHit ? "That's today's \(AppStore.freeLimit) free clearances." : "Pass the first time.")
                    .font(.system(size: 30, weight: .bold))
                Text(limitHit ? "Go Pro to keep earning screen time with every question." : "Everything you need from now to test day.")
                    .foregroundStyle(Color(white: 0.75))
                ForEach(["Unlimited clearances, every app", "Full 60-question timed practice tests",
                         "Readiness by test area and a daily plan to test day", "Missed-question drills that come back until you know them"], id: \.self) { f in
                    Label(f, systemImage: "checkmark.circle.fill").symbolRenderingMode(.palette).foregroundStyle(.white, Color.cpYellow)
                }
                planRow(1, "Until test day", "One payment, 90 days", "$19.99", best: true)
                planRow(0, "Weekly", "Cancel anytime", "$3.99/wk", best: false)
                PrimaryButton(title: plan == 1 ? "Get Pro for $19.99" : "Try 3 days free") {
                    var st = store.s; st.pro = true; store.s = st; dismiss()
                }
                Button("Not now") { dismiss() }.foregroundStyle(Color.cpYellow).frame(maxWidth: .infinity, minHeight: 44)
                Text("Prototype pricing. No payment is taken.").font(.footnote).foregroundStyle(Color(white: 0.55)).frame(maxWidth: .infinity)
            }
            .foregroundStyle(.white)
            .padding(20)
        }
        .background(Color.cpTar.ignoresSafeArea())
    }

    private func planRow(_ tag: Int, _ title: String, _ sub: String, _ price: String, best: Bool) -> some View {
        Button { plan = tag } label: {
            HStack(spacing: 12) {
                Image(systemName: plan == tag ? "largecircle.fill.circle" : "circle").foregroundStyle(plan == tag ? Color.cpYellow : .gray).font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title).font(.headline)
                        if best { Text("Best value").font(.caption.bold()).foregroundStyle(.black).padding(.horizontal, 8).padding(.vertical, 2).background(Color.cpYellow, in: Capsule()) }
                    }
                    Text(sub).font(.footnote).foregroundStyle(Color(white: 0.65))
                }
                Spacer()
                Text(price).font(.headline)
            }
            .padding(14)
            .background(Color.cpTar2, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(plan == tag ? Color.cpYellow : Color(white: 0.25), lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

// MARK: Lock setup (Shortcuts automation)
struct LockSetupView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section {
                Text("Until Apple approves Screen Time access, Clear Prop holds apps short with an iPhone Shortcuts automation. Set it up once for each app.")
            }
            Section("For each app holding short") {
                step(1, "Open Shortcuts, tap Automation, then the + button.")
                step(2, "Choose App, pick the app (for example Instagram), and keep \"Is Opened\" ticked.")
                step(3, "Choose Run Immediately and turn off Notify When Run.")
                step(4, "Tap Create New Shortcut, search for Clear Prop, and add \"Hold App Short\".")
                step(5, "Set the app in that action to the same app, then tap Done.")
            }
            Section {
                Button("Open Shortcuts") { if let u = URL(string: "shortcuts://") { openURL(u) } }
            } footer: {
                Text("Opening a held app now bounces you here for questions. Once you're cleared, it opens normally until the timer runs out. If your iOS version asks before continuing, use \"Is App Cleared\" with an If action, then \"Start Clearance\".")
            }
            Section("Apps to set up") {
                ForEach(store.s.apps) { app in HStack { AppTile(app: app, size: 28); Text(app.rawValue) } }
            }
        }
        .navigationTitle("Set up the lock")
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)").font(.footnote.bold()).frame(width: 24, height: 24).background(Color.cpYellow, in: Circle()).foregroundStyle(.black)
            Text(text)
        }
    }
}
