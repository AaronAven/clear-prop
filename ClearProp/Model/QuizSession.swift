import SwiftUI

@MainActor
final class QuizSession: ObservableObject {
    enum Mode: Equatable {
        case clear(HeldApp)
        case drill(String)
        case test
    }

    let mode: Mode
    let store: AppStore
    let need: Int
    let started = Date()
    let deadline: Date?

    @Published var queue: [Question]
    @Published var index = 0
    @Published var picked: Int?
    @Published var order: [Int] = [0, 1, 2].shuffled()
    @Published var got = 0
    @Published var done = 0
    @Published var right = 0
    @Published var finished = false
    @Published var results: [(Question, Bool)] = []

    init(mode: Mode, questions: [Question], need: Int = 0, store: AppStore, minutes: Int? = nil) {
        self.mode = mode
        self.store = store
        self.need = need
        self.queue = questions.isEmpty ? QuestionBank.all.shuffled().prefix(3).map { $0 } : questions
        self.deadline = minutes.map { Date().addingTimeInterval(Double($0 * 60)) }
    }

    var isTest: Bool { mode == .test }
    var current: Question { queue[min(index, queue.count - 1)] }
    var answered: Bool { picked != nil }
    var lastWasRight: Bool { picked.map { order[$0] == current.c } ?? false }
    var clearedAll: Bool {
        if case .clear = mode { return got >= need }
        return false
    }

    func choose(_ displayIndex: Int) {
        if isTest { picked = displayIndex; return }
        guard picked == nil else { return }
        picked = displayIndex
        let ok = order[displayIndex] == current.c
        store.record(current, ok: ok)
        done += 1
        if ok {
            right += 1
            got += 1
        } else if case .clear = mode {
            queue.append(current)
        }
    }

    func next() {
        if isTest {
            guard let p = picked else { return }
            let ok = order[p] == current.c
            results.append((current, ok))
            store.record(current, ok: ok)
            if index + 1 >= queue.count { finished = true; return }
        } else if case .clear = mode, got >= need {
            finished = true
            return
        }
        if index + 1 >= queue.count {
            if case .clear = mode {
                queue += store.pick(4)
            } else {
                finished = true
                return
            }
        }
        index += 1
        picked = nil
        order = [0, 1, 2].shuffled()
    }

    func timeUp() {
        guard isTest, !finished else { return }
        for q in queue.dropFirst(results.count) { results.append((q, false)) }
        finished = true
    }

    var score: Int {
        guard !results.isEmpty else { return 0 }
        return Int((100 * Double(results.filter { $0.1 }.count) / Double(results.count)).rounded())
    }
}
