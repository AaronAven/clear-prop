import SwiftUI
import AppIntents

extension Color {
    static let cpYellow = Color(red: 1.0, green: 0.776, blue: 0.102)
    static let cpYellowInk = Color(red: 0.55, green: 0.39, blue: 0.0)
    static let cpTar = Color(red: 0.090, green: 0.098, blue: 0.114)
    static let cpTar2 = Color(red: 0.149, green: 0.165, blue: 0.192)
    static let cpGreen = Color(red: 0.196, green: 0.843, blue: 0.294)
}

extension Notification.Name {
    static let cpPending = Notification.Name("cpPendingClearance")
}

enum Area: String, Codable, CaseIterable, Identifiable {
    case REG, AIR, WX, LP, OPS
    var id: String { rawValue }
    var title: String {
        switch self {
        case .REG: return "Regulations"
        case .AIR: return "Airspace & charts"
        case .WX: return "Weather"
        case .LP: return "Loading & performance"
        case .OPS: return "Operations"
        }
    }
}

struct Question: Codable, Identifiable, Hashable {
    let id: String
    let a: Area
    let q: String
    let o: [String]
    let c: Int
    let x: String
    let r: String
    let fig: String?
    var generated: Bool = false

    enum CodingKeys: String, CodingKey { case id, a, q, o, c, x, r, fig }
}

enum QuestionBank {
    static let all: [Question] = {
        let url = Bundle.main.url(forResource: "questions", withExtension: "json")
            ?? Bundle.main.url(forResource: "questions", withExtension: "json", subdirectory: "Resources")
        guard let url, let data = try? Data(contentsOf: url),
              let qs = try? JSONDecoder().decode([Question].self, from: data) else { return [] }
        return qs
    }()
    static let byId: [String: Question] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}

enum HeldApp: String, Codable, CaseIterable, Identifiable, AppEnum {
    case instagram = "Instagram", tiktok = "TikTok", youtube = "YouTube", x = "X"
    case reddit = "Reddit", snapchat = "Snapchat", facebook = "Facebook", discord = "Discord"

    var id: String { rawValue }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "App"
    static let caseDisplayRepresentations: [HeldApp: DisplayRepresentation] = [
        .instagram: "Instagram", .tiktok: "TikTok", .youtube: "YouTube", .x: "X",
        .reddit: "Reddit", .snapchat: "Snapchat", .facebook: "Facebook", .discord: "Discord"
    ]

    var scheme: String {
        switch self {
        case .instagram: return "instagram://"
        case .tiktok: return "tiktok://"
        case .youtube: return "youtube://"
        case .x: return "twitter://"
        case .reddit: return "reddit://"
        case .snapchat: return "snapchat://"
        case .facebook: return "fb://"
        case .discord: return "discord://"
        }
    }
    var tint: Color {
        switch self {
        case .instagram: return Color(red: 0.76, green: 0.21, blue: 0.52)
        case .tiktok: return Color(red: 0.07, green: 0.07, blue: 0.09)
        case .youtube: return Color(red: 0.90, green: 0.13, blue: 0.09)
        case .x: return Color(red: 0.09, green: 0.09, blue: 0.11)
        case .reddit: return Color(red: 1.0, green: 0.27, blue: 0.0)
        case .snapchat: return Color(red: 0.95, green: 0.81, blue: 0.0)
        case .facebook: return Color(red: 0.09, green: 0.47, blue: 0.95)
        case .discord: return Color(red: 0.35, green: 0.40, blue: 0.95)
        }
    }
    var short: String {
        switch self {
        case .instagram: return "Ig"
        case .tiktok: return "Tk"
        case .youtube: return "Yt"
        case .x: return "X"
        case .reddit: return "Rd"
        case .snapchat: return "Sc"
        case .facebook: return "Fb"
        case .discord: return "Dc"
        }
    }
    var inkOnTint: Color { self == .snapchat ? .black : .white }
}

/// Clearance state lives in plain UserDefaults keys so the App Intent can read it quickly.
enum Clearance {
    static let d = UserDefaults.standard
    static func until(_ app: HeldApp) -> Date? { d.object(forKey: "cp.clr.\(app.rawValue)") as? Date }
    static func isCleared(_ app: HeldApp) -> Bool { (until(app) ?? .distantPast) > Date() }
    static func grant(_ app: HeldApp, minutes: Int) {
        d.set(Date().addingTimeInterval(Double(minutes * 60)), forKey: "cp.clr.\(app.rawValue)")
    }
    static func setPending(_ app: HeldApp) {
        d.set(app.rawValue, forKey: "cp.pending")
        d.set(Date(), forKey: "cp.pendingAt")
    }
    static func takePending() -> HeldApp? {
        guard let raw = d.string(forKey: "cp.pending"),
              let at = d.object(forKey: "cp.pendingAt") as? Date,
              Date().timeIntervalSince(at) < 180 else { return nil }
        d.removeObject(forKey: "cp.pending")
        return HeldApp(rawValue: raw)
    }
}

enum DayKey {
    static func of(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

struct Hist: Codable { var n = 0; var k = 0; var l = false }
struct DayStat: Codable { var d: String; var n = 0; var c = 0; var clr = 0 }
struct LogEntry: Codable, Identifiable { var id = UUID(); var app: HeldApp; var t: Date; var q: Int }

struct AppState: Codable {
    var onboarded = false
    var exam: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    var per = 3
    var win = 15
    var apps: [HeldApp] = [.instagram, .tiktok, .youtube]
    var hist: [String: Hist] = [:]
    var missed: [String] = []
    var streak = 0
    var last: String? = nil
    var day = DayStat(d: DayKey.of(Date()))
    var log: [LogEntry] = []
    var pro = false
    var lastTest: Int? = nil
    var sample = false
}

@MainActor
final class AppStore: ObservableObject {
    static let freeLimit = 3
    private let key = "cp.state.v1"

    @Published var s: AppState { didSet { save() } }

    init() {
        if let data = UserDefaults.standard.data(forKey: "cp.state.v1"),
           let st = try? JSONDecoder().decode(AppState.self, from: data) {
            s = st
        } else {
            s = AppState()
        }
        rollDay()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: key) }
    }

    func rollDay() {
        let today = DayKey.of(Date())
        if s.day.d != today { s.day = DayStat(d: today) }
    }

    // MARK: progress
    func mastery(_ id: String) -> Double {
        guard let h = s.hist[id] else { return 0 }
        if !h.l { return 0.2 }
        return h.k >= 2 ? 1 : 0.7
    }
    func areaPct(_ a: Area) -> Int {
        let qs = QuestionBank.all.filter { $0.a == a }
        guard !qs.isEmpty else { return 0 }
        return Int((100 * qs.reduce(0) { $0 + mastery($1.id) } / Double(qs.count)).rounded())
    }
    var readiness: Int {
        let qs = QuestionBank.all
        guard !qs.isEmpty else { return 0 }
        return Int((100 * qs.reduce(0) { $0 + mastery($1.id) } / Double(qs.count)).rounded())
    }
    var accuracy: Int {
        var n = 0, k = 0
        for h in s.hist.values { n += h.n; k += h.k }
        return n == 0 ? 0 : Int((100 * Double(k) / Double(n)).rounded())
    }
    var daysToExam: Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: s.exam)).day ?? 0
    }
    var weakestArea: Area { Area.allCases.min { areaPct($0) < areaPct($1) } ?? .REG }
    var freeLeft: Int { max(0, AppStore.freeLimit - s.day.clr) }
    var canClear: Bool { s.pro || freeLeft > 0 }

    func record(_ q: Question, ok: Bool) {
        rollDay()
        var st = s
        if !q.generated {
            var h = st.hist[q.id] ?? Hist()
            h.n += 1
            if ok { h.k += 1 }
            h.l = ok
            st.hist[q.id] = h
            if ok { st.missed.removeAll { $0 == q.id } }
            else if !st.missed.contains(q.id) { st.missed.append(q.id) }
        }
        st.day.n += 1
        if ok {
            st.day.c += 1
            let today = DayKey.of(Date())
            let yesterday = DayKey.of(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
            if st.last != today {
                st.streak = (st.last == yesterday) ? st.streak + 1 : 1
                st.last = today
            }
        }
        s = st
    }

    func grant(_ app: HeldApp, questions: Int) {
        Clearance.grant(app, minutes: s.win)
        var st = s
        st.day.clr += 1
        st.log.append(LogEntry(app: app, t: Date(), q: questions))
        s = st
    }

    func pick(_ n: Int, area: Area? = nil, pool: [String]? = nil, generatedShare: Double = 0.3) -> [Question] {
        let base: [Question] = pool.map { $0.compactMap { QuestionBank.byId[$0] } }
            ?? QuestionBank.all.filter { area == nil || $0.a == area }
        func weight(_ q: Question) -> Double {
            if s.missed.contains(q.id) { return 3 }
            if s.hist[q.id] == nil { return 2 }
            return mastery(q.id) < 1 ? 1.2 : 0.5
        }
        var out = base.shuffled()
            .map { ($0, weight($0) + Double.random(in: -0.6...0.6)) }
            .sorted { $0.1 > $1.1 }
            .prefix(n)
            .map { $0.0 }
        if pool == nil {
            for i in out.indices where Double.random(in: 0...1) < generatedShare {
                if let g = Generators.make(area: area) { out[i] = g }
            }
        }
        return out
    }

    func loadSample() {
        var st = AppState()
        st.onboarded = true
        st.sample = true
        st.exam = Calendar.current.date(byAdding: .day, value: 23, to: Date()) ?? Date()
        st.apps = [.instagram, .tiktok, .youtube, .reddit]
        let rate: [Area: Double] = [.REG: 0.82, .AIR: 0.62, .WX: 0.55, .LP: 0.7, .OPS: 0.8]
        var seed: UInt64 = 107
        func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 33) / Double(1 << 31) }
        for q in QuestionBank.all where rnd() < 0.62 {
            let ok = rnd() < (rate[q.a] ?? 0.7)
            let n = 1 + Int(rnd() * 3)
            st.hist[q.id] = Hist(n: n, k: ok ? max(1, n - 1) : n / 2, l: ok)
            if !ok { st.missed.append(q.id) }
        }
        st.streak = 6
        st.last = DayKey.of(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        st.day = DayStat(d: DayKey.of(Date()), n: 4, c: 3, clr: 1)
        let now = Date()
        let entries: [(HeldApp, Double)] = [(.tiktok, 26), (.instagram, 205), (.youtube, 1460), (.instagram, 1580), (.reddit, 2890)]
        for (app, mins) in entries {
            st.log.append(LogEntry(app: app, t: now.addingTimeInterval(-mins * 60), q: 3))
        }
        s = st
    }

    func reset() {
        for a in HeldApp.allCases { UserDefaults.standard.removeObject(forKey: "cp.clr.\(a.rawValue)") }
        s = AppState()
    }
}
