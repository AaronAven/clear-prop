import SwiftUI

struct QuizView: View {
    @StateObject private var s: QuizSession
    let onClose: () -> Void
    var onFinish: ((QuizSession) -> Void)? = nil

    init(session: @autoclosure @escaping () -> QuizSession, onFinish: ((QuizSession) -> Void)? = nil, onClose: @escaping () -> Void) {
        _s = StateObject(wrappedValue: session())
        self.onFinish = onFinish
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(headline).font(.footnote).foregroundStyle(.secondary)
                            Spacer()
                            AreaTag(area: s.current.a)
                        }
                        Text(s.current.q).font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                        if let f = s.current.fig { ChartFigure(kind: f) }
                        VStack(spacing: 10) {
                            ForEach(0..<min(3, s.current.o.count), id: \.self) { di in option(di) }
                        }
                        if s.answered && !s.isTest { feedback.id("fb") }
                    }
                    .padding(20)
                }
                .onChange(of: s.picked) { _, _ in
                    withAnimation { proxy.scrollTo("fb", anchor: .bottom) }
                }
            }
            footer.padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .onChange(of: s.finished) { _, done in
            guard done else { return }
            if let f = onFinish { f(s) } else { onClose() }
        }
        .id(s.current.id)
        .animation(.easeOut(duration: 0.2), value: s.picked)
    }

    private var headline: String {
        switch s.mode {
        case .clear(let app): return "Clearance for \(app.rawValue)"
        case .drill(let t): return "Drill: \(t)"
        case .test: return "Practice test"
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "xmark").font(.subheadline.weight(.bold)).frame(width: 36, height: 36)
                    .background(Color(.tertiarySystemFill), in: Circle())
            }
            .foregroundStyle(.primary)
            .accessibilityLabel("Close")
            switch s.mode {
            case .clear:
                HStack(spacing: 5) {
                    ForEach(0..<s.need, id: \.self) { i in
                        Capsule().fill(i < s.got ? Color.cpGreen : (i == s.got ? Color.cpYellow : Color(.tertiarySystemFill))).frame(height: 6)
                    }
                }
            case .drill:
                Text("\(s.done) answered · \(s.right) correct").font(.footnote).foregroundStyle(.secondary)
                Spacer()
            case .test:
                Text("\(s.index + 1) of \(s.queue.count)").font(.footnote).foregroundStyle(.secondary)
                Spacer()
                if let deadline = s.deadline {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        Text(mmss(deadline.timeIntervalSince(ctx.date))).font(.headline).monospacedDigit()
                            .onChange(of: ctx.date) { _, now in if now >= deadline { s.timeUp() } }
                    }
                }
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 8)
    }

    private func option(_ di: Int) -> some View {
        let oi = s.order[di]
        let isRight = oi == s.current.c
        let revealed = s.answered && !s.isTest
        let border: Color = revealed ? (isRight ? .cpGreen : (s.picked == di ? .red : Color(.separator)))
            : (s.picked == di ? .blue : Color(.separator))
        return Button { s.choose(di) } label: {
            HStack(alignment: .top, spacing: 12) {
                Text(["A", "B", "C"][di]).font(.footnote.bold())
                    .frame(width: 26, height: 26)
                    .background(revealed && isRight ? Color.cpGreen : (revealed && s.picked == di ? Color.red : Color(.tertiarySystemFill)), in: Circle())
                    .foregroundStyle(revealed && (isRight || s.picked == di) ? .white : .primary)
                Text(s.current.o[oi]).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(border, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .disabled(revealed)
    }

    private var feedback: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(s.lastWasRight ? "Correct" : "Not quite").font(.headline).foregroundStyle(s.lastWasRight ? Color.cpGreen : .red)
            Text(s.current.x)
            Text(s.current.r).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder private var footer: some View {
        if s.isTest {
            PrimaryButton(title: s.index + 1 < s.queue.count ? "Next question" : "Finish test") { s.next() }
                .disabled(!s.answered).opacity(s.answered ? 1 : 0.5)
        } else if s.answered {
            if s.clearedAll, case .clear = s.mode {
                PrimaryButton(title: "Get cleared", color: .cpGreen, ink: .white) { s.next() }
            } else {
                PrimaryButton(title: "Continue") { s.next() }
            }
        }
    }
}
