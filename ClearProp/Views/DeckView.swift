import SwiftUI

struct DeckView: View {
    @EnvironmentObject var store: AppStore
    @State private var drill: DrillRequest?

    struct DrillRequest: Identifiable {
        let id = UUID()
        let area: Area?
        let pool: [String]?
        let title: String
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(examLine).foregroundStyle(.secondary)
                gauge
                stats
                Text("Holding short").font(.footnote).foregroundStyle(.secondary).padding(.top, 8)
                heldList
                NavigationLink { LockSetupView() } label: {
                    HStack {
                        Image(systemName: "lock.shield").font(.title3)
                        VStack(alignment: .leading) {
                            Text("Set up the lock").font(.headline)
                            Text("Connect apps with an iPhone Shortcuts automation").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(Color.cpYellow.opacity(0.18), in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                Text("By test area · tap to drill").font(.footnote).foregroundStyle(.secondary).padding(.top, 8)
                areas
                Text(store.s.sample ? "Sample pilot data. Start over in Settings to use your own."
                     : "\(QuestionBank.all.count) written questions plus generated METAR, airspace and radio questions.")
                    .font(.footnote).foregroundStyle(.secondary).padding(.vertical, 12)
            }
            .padding(.horizontal, 16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Flight deck")
        .fullScreenCover(item: $drill) { d in
            QuizView(session: QuizSession(mode: .drill(d.title),
                                          questions: store.pick(d.pool?.count ?? 12, area: d.area, pool: d.pool),
                                          store: store)) { drill = nil }
        }
    }

    private var examLine: String {
        let d = store.daysToExam
        if d > 0 { return "Knowledge test in \(d) day\(d == 1 ? "" : "s")" }
        if d == 0 { return "Test day. You've got this." }
        return "Test date passed. Update it in Settings."
    }

    private var gauge: some View {
        HStack(spacing: 8) {
            ReadinessGauge(value: store.readiness).frame(height: 190)
            VStack(alignment: .leading, spacing: 12) {
                gaugeStat("Pass line", "70%")
                gaugeStat("Weakest area", store.weakestArea.title)
                gaugeStat("Free clearances today", store.s.pro ? "Unlimited" : "\(store.freeLeft) of \(AppStore.freeLimit)")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Color.cpTar, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func gaugeStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(Color(white: 0.65))
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
        }
        .padding(.leading, 10)
        .overlay(alignment: .leading) { Rectangle().fill(Color(white: 0.25)).frame(width: 2) }
    }

    private var stats: some View {
        HStack(spacing: 8) {
            statCard("\(store.s.streak)", "day streak")
            statCard("\(store.s.day.n)", "answered today")
            statCard("\(store.accuracy)%", "accuracy")
        }
    }

    private func statCard(_ big: String, _ small: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(big).font(.title2.bold()).monospacedDigit()
            Text(small).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var heldList: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            VStack(spacing: 0) {
                ForEach(store.s.apps) { app in
                    HStack(spacing: 12) {
                        AppTile(app: app)
                        Text(app.rawValue)
                        Spacer()
                        if let until = Clearance.until(app), until > ctx.date {
                            pill(mmss(until.timeIntervalSince(ctx.date)), Color.cpGreen)
                        } else {
                            pill("Holding", Color.cpYellowInk)
                        }
                    }
                    .padding(.horizontal, 14).frame(minHeight: 52)
                    if app != store.s.apps.last { Divider().padding(.leading, 60) }
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func pill(_ text: String, _ color: Color) -> some View {
        Text(text).font(.footnote.weight(.semibold)).monospacedDigit()
            .foregroundStyle(color)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(color.opacity(0.18), in: Capsule())
    }

    private var areas: some View {
        VStack(spacing: 0) {
            ForEach(Area.allCases) { a in
                let p = store.areaPct(a)
                Button { drill = DrillRequest(area: a, pool: nil, title: a.title) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(a.title)
                            Spacer()
                            Text("\(p)%").font(.subheadline.weight(.semibold)).monospacedDigit()
                            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.secondary)
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.tertiarySystemFill))
                                Capsule().fill(p >= 70 ? Color.cpGreen : Color.cpYellow).frame(width: g.size.width * CGFloat(p) / 100)
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if a != Area.allCases.last { Divider().padding(.leading, 14) }
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}
