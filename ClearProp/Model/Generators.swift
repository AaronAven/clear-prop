import Foundation

/// Creates fresh, always-correct questions from templates so the bank never goes stale.
enum Generators {
    static let wxRef = "Aviation Weather Handbook (FAA-H-8083-28)"
    static let nato = ["Alfa", "Bravo", "Charlie", "Delta", "Echo", "Foxtrot", "Golf", "Hotel", "India", "Juliett",
                       "Kilo", "Lima", "Mike", "November", "Oscar", "Papa", "Quebec", "Romeo", "Sierra", "Tango",
                       "Uniform", "Victor", "Whiskey", "X-ray", "Yankee", "Zulu"]

    static let all: [() -> Question] = [
        ceiling, wind, zulu, tower, obstacle, runway, cloudClearance, visibility,
        accident, phonetic, loadFactor, dewPoint, altimeter
    ]

    static func make(area: Area? = nil) -> Question? {
        for _ in 0..<25 {
            guard let g = all.randomElement() else { return nil }
            let q = g()
            if area == nil || q.a == area { return q }
        }
        return nil
    }

    // MARK: helpers
    private static func q(_ a: Area, _ text: String, _ opts: [String], _ x: String, _ r: String) -> Question {
        Question(id: "g-" + UUID().uuidString, a: a, q: text, o: opts, c: 0, x: x, r: r, fig: nil, generated: true)
    }
    private static func uniq3(_ arr: [String]) -> [String] {
        var out: [String] = []
        for v in arr where !out.contains(v) && out.count < 3 { out.append(v) }
        return out
    }
    private static func ft(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return (f.string(from: NSNumber(value: n)) ?? "\(n)") + " ft"
    }
    private static func num(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }
    private static func p3(_ n: Int) -> String { String(format: "%03d", n) }
    private static func p2(_ n: Int) -> String { String(format: "%02d", n) }

    // MARK: generators
    static func ceiling() -> Question {
        let n = Int.random(in: 2...3)
        var hs: [Int] = []
        var h = Int.random(in: 3...12)
        for _ in 0..<n { hs.append(h); h += Int.random(in: 4...15) }
        let ci = Int.random(in: (n == 2 ? 0 : 1)...(n - 1))
        var cov: [String] = hs.indices.map { i in
            if i < ci { return ["FEW", "SCT"].randomElement()! }
            if i == ci { return ["BKN", "OVC"].randomElement()! }
            return "OVC"
        }
        if cov[ci] == "OVC" { cov = Array(cov[0...ci]); hs = Array(hs[0...ci]) }
        let grp = hs.indices.map { cov[$0] + p3(hs[$0]) }.joined(separator: " ")
        let ceil = hs[ci] * 100
        return q(.WX, "A METAR reports \(grp). What is the ceiling?",
                 uniq3([ft(ceil) + " AGL", ft(hs[0] * 100) + " AGL", ft(hs[hs.count - 1] * 100) + " AGL",
                        ft(ceil * 10) + " AGL", ft(ceil + 500) + " AGL"]),
                 "The ceiling is the lowest broken (BKN) or overcast (OVC) layer. Heights are in hundreds of feet AGL.", wxRef)
    }

    static func wind() -> Question {
        let d = Int.random(in: 1...36) * 10
        let s = Int.random(in: 4...22)
        let g = Bool.random() ? s + Int.random(in: 6...14) : 0
        let code = p3(d) + p2(s) + (g > 0 ? "G\(g)" : "") + "KT"
        let opp = (d + 180 - 1) % 360 + 1
        let gust = g > 0 ? ", gusting \(g)" : ""
        return q(.WX, "A METAR shows wind \(code). What does it mean?",
                 ["From \(p3(d))° at \(s) knots\(gust)",
                  "Toward \(p3(d))° at \(s) knots\(gust)",
                  "From \(p3(opp))° at \(g > 0 ? g : s + 10) knots\(g > 0 ? ", gusting \(s)" : "")"],
                 "METAR wind is the direction it blows from, in degrees true, then speed and gusts in knots.", wxRef)
    }

    static func zulu() -> Question {
        let h = Int.random(in: 0...23)
        let m = [0, 15, 30, 45, 53].randomElement()!
        func fmt(_ x: Int) -> String {
            let hh = x % 12 == 0 ? 12 : x % 12
            return "\(hh):\(p2(m)) \(x < 12 ? "a.m." : "p.m.")"
        }
        return q(.WX, "You're on Pacific Standard Time (UTC−8). A report is time-stamped \(p2(h))\(p2(m))Z. What local time is that?",
                 [fmt((h + 16) % 24), fmt((h + 8) % 24), fmt((h + 17) % 24)],
                 "Subtract 8 hours from Zulu time for PST (7 for PDT).", wxRef)
    }

    static func tower() -> Question {
        let h = Int.random(in: 4...30) * 50
        return q(.REG, "You're inspecting a \(ft(h)) tower. What's the highest you may fly?",
                 uniq3(["\(ft(h + 400)) AGL, within 400 ft of the tower", "400 ft AGL",
                        "\(ft(h + 200)) AGL, within 200 ft of the tower", "\(ft(h + 500)) AGL, anywhere nearby"]),
                 "Within a 400 ft radius of a structure, you may fly up to 400 ft above its uppermost limit.", "14 CFR 107.51(b)")
    }

    static func obstacle() -> Question {
        let e = Int.random(in: 3...40) * 50
        let a = Int.random(in: 4...30) * 50
        let t = e + a
        return q(.AIR, "A tower's top is charted at \(num(t)) ft MSL on ground \(num(e)) ft MSL. How tall is it above the ground?",
                 uniq3([ft(a), ft(t), ft(a + 400), ft(max(50, a - 200))]),
                 "Height above ground = top elevation (MSL) minus ground elevation (MSL).", "Remote Pilot Study Guide (FAA-G-8082-22)")
    }

    static func runway() -> Question {
        let n = Int.random(in: 1...36)
        let opp = n > 18 ? n - 18 : n + 18
        if Bool.random() {
            return q(.AIR, "Runway \(p2(n)) is aligned with a heading of about:",
                     uniq3(["\(p3(n * 10))° magnetic", "\(p3(opp * 10))° magnetic", "\(p3((n * 10 + 90 - 1) % 360 + 1))° magnetic"]),
                     "Runway numbers are the magnetic heading rounded to the nearest 10°, with the last zero dropped.", "Aeronautical Information Manual 2-3-3")
        }
        return q(.AIR, "What is the number on the opposite end of runway \(p2(n))?",
                 uniq3([p2(opp), p2((n + 8) % 36 + 1), p2(37 - n), p2((n + 3) % 36 + 1), p2((n + 12) % 36 + 1)]),
                 "The two ends of a runway differ by 180°, so their numbers differ by 18.", "Aeronautical Information Manual 2-3-3")
    }

    static func cloudClearance() -> Question {
        let c = Int.random(in: 5...13) * 100
        let best = min(400, c - 500)
        let right = best <= 0 ? "You can't fly: you need 500 ft below the clouds" : "\(ft(best)) AGL"
        return q(.REG, "The ceiling is broken at \(ft(c)) AGL. What's the highest you may fly?",
                 uniq3([right, "\(ft(min(400, c))) AGL", "\(ft(c - 200)) AGL", "\(ft(c)) AGL", "400 ft AGL"]),
                 "Stay at least 500 ft below clouds, and never above 400 ft AGL in open terrain.", "14 CFR 107.51(b), (d)")
    }

    static func visibility() -> Question {
        let v = ["1", "1 1/2", "2", "2 1/2", "3", "4", "5", "7", "10"].randomElement()!
        let ok = !v.contains("/") && (Int(v) ?? 0) >= 3
        let opts = ok
            ? ["Yes, it meets the 3 statute mile minimum", "No, you need 5 statute miles", "Only with a visual observer"]
            : ["No, you need at least 3 statute miles", "Yes, if you stay below 200 ft", "Yes, with a visual observer"]
        return q(.REG, "Flight visibility from your control station is \(v) statute mile\(v == "1" ? "" : "s"). May you fly?", opts,
                 "Part 107 requires at least 3 statute miles of flight visibility from the control station.", "14 CFR 107.51(c)")
    }

    static func accident() -> Question {
        let own = Int.random(in: 3...18) * 100
        let other = [150, 300, 450, 600, 900, 1400, 2500].randomElement()!
        let opts = other > 500
            ? ["Yes, to the FAA within 10 calendar days", "No, damage under $5,000 is exempt", "Yes, to the NTSB within 24 hours"]
            : ["No, damage to other property is $500 or less", "Yes, because the total is over $500", "Yes, to the FAA within 24 hours"]
        return q(.REG, "Your drone crashes: $\(num(own)) of damage to the drone and $\(num(other)) to a parked car. No one is hurt. Must you report it?", opts,
                 "Report within 10 days if property other than the drone has damage over $500, or anyone is seriously injured or loses consciousness. Damage to the drone itself doesn't count.",
                 "14 CFR 107.9")
    }

    static func phonetic() -> Question {
        let i = Int.random(in: 0..<26)
        let letter = String(UnicodeScalar(65 + i)!)
        let others = nato.enumerated().filter { $0.offset != i }.map { $0.element }.shuffled()
        return q(.OPS, "How do you say the letter \(letter) on the radio?", [nato[i], others[0], others[1]],
                 "Pilots use the ICAO phonetic alphabet so letters aren't misheard.", "Aeronautical Information Manual, ch. 4")
    }

    static func loadFactor() -> Question {
        let b = [(30, "1.15"), (45, "1.41"), (60, "2")].randomElement()!
        let wrong = ["1.15", "1.41", "2", "3"].filter { $0 != b.1 }.shuffled()
        return q(.LP, "In a level \(b.0)° banked turn, what is the load factor?", ["\(b.1) G", "\(wrong[0]) G", "\(wrong[1]) G"],
                 "Load factor = 1 ÷ cos(bank angle): about 1.15 G at 30°, 1.41 G at 45° and 2 G at 60°.",
                 "Pilot's Handbook of Aeronautical Knowledge (FAA-H-8083-25)")
    }

    static func dewPoint() -> Question {
        let t = Int.random(in: -5...32)
        let d = t - Int.random(in: 0...12)
        func f(_ x: Int) -> String { x < 0 ? "M" + p2(-x) : p2(x) }
        return q(.WX, "A METAR contains \(f(t))/\(f(d)). What is the dew point?",
                 uniq3(["\(d)°C", "\(d == 0 ? 2 : -d)°C", "\(t)°C", "\(d + 3)°C"]),
                 "The group is temperature/dew point in °C. M means minus.", wxRef)
    }

    static func altimeter() -> Question {
        let a = Int.random(in: 2960...3040)
        let s = String(a)
        let i2 = s.index(s.startIndex, offsetBy: 2)
        let i1 = s.index(s.startIndex, offsetBy: 1)
        return q(.WX, "A METAR ends with A\(s). What is the altimeter setting?",
                 ["\(s[..<i2]).\(s[i2...]) inHg", "\(s[..<i1]).\(s[i1...]) inHg", "\(s) millibars"],
                 "The A group is the altimeter setting in inches of mercury, without the decimal point.", wxRef)
    }
}
