import SwiftUI

/// Shown when a Shortcuts automation sends you here: shield → questions → cleared.
struct ClearanceFlow: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let app: HeldApp
    @State private var stage = 0
    @State private var showPaywall = false

    var body: some View {
        Group {
            switch stage {
            case 0: shield
            case 1:
                QuizView(session: QuizSession(mode: .clear(app), questions: store.pick(store.s.per + 6), need: store.s.per, store: store),
                         onFinish: { session in
                             store.grant(app, questions: session.need)
                             stage = 2
                         },
                         onClose: { stage = 0 })
            default: ClearedView(app: app) { openURL(URL(string: app.scheme)!); dismiss() } done: { dismiss() }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView(limitHit: true) }
    }

    private var shield: some View {
        VStack(spacing: 0) {
            Spacer()
            ZStack(alignment: .bottomTrailing) {
                AppTile(app: app, size: 96)
                Image(systemName: "hourglass").font(.headline).foregroundStyle(.black)
                    .frame(width: 38, height: 38).background(Color.cpYellow, in: Circle())
                    .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 3))
                    .offset(x: 10, y: 10)
            }
            .padding(.bottom, 26)
            Text("\(app.rawValue) is holding short").font(.title2.bold())
            Text("Clear \(store.s.per) Part 107 question\(store.s.per == 1 ? "" : "s") to get cleared for \(store.s.win) minutes.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal, 32).padding(.top, 6)
            Spacer()
            VStack(spacing: 6) {
                PrimaryButton(title: "Get cleared") {
                    if store.canClear { stage = 1 } else { showPaywall = true }
                }
                Button("Not now") { dismiss() }.frame(minHeight: 44)
            }
            .padding(.horizontal, 28).padding(.bottom, 24)
        }
    }
}

struct ClearedView: View {
    @EnvironmentObject var store: AppStore
    let app: HeldApp
    let open: () -> Void
    let done: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            DroneScene(mode: .lift).frame(height: 220)
            Text("Cleared to scroll").font(.system(size: 36, weight: .bold)).foregroundStyle(.white)
            Text("\(app.rawValue) is unlocked. Readiness is now \(store.readiness)%.").foregroundStyle(Color(white: 0.75))
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                let until = Clearance.until(app) ?? ctx.date
                let left = max(0, until.timeIntervalSince(ctx.date))
                let total = Double(store.s.win * 60)
                ZStack {
                    Circle().stroke(Color(white: 0.17), lineWidth: 10)
                    Circle().trim(from: 0, to: total > 0 ? left / total : 0)
                        .stroke(Color.cpGreen, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(mmss(left)).font(.system(size: 40, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
                }
                .frame(width: 180, height: 180)
            }
            .padding(.vertical, 6)
            Text("CLEAR PROP: \(app.rawValue.uppercased()), CLEARED FOR \(store.s.win) MINUTES.")
                .font(.system(.footnote, design: .monospaced)).foregroundStyle(Color.cpGreen)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal, 24)
            Spacer()
            VStack(spacing: 8) {
                PrimaryButton(title: "Open \(app.rawValue)", color: .cpGreen, ink: .white, action: open)
                PrimaryButton(title: "Back to flight deck", color: .cpTar2, ink: .white, action: done)
            }
            .padding(.horizontal, 24).padding(.bottom, 20)
        }
        .background(Color.cpTar.ignoresSafeArea())
    }
}
