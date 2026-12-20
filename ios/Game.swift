import Foundation
import AudioToolbox

/// The game logic. Up to `limit` there are no repeated guesses; above it,
/// guesses are made live and only the latest `keep` are listed.
final class Game: ObservableObject {
    static let limit = 10_000_000
    static let keep = 100_000
    static let maxValue = 9_007_199_254_740_991
    static let rates = [2, 5, 10, 25, 50, 200, 1000, 10000, 100000, 0]   // 0 = instant
    static let defaultSpeed = 4

    @Published var big = "-"
    @Published var message = "Type a number"
    @Published var running = false
    @Published var rows = 0

    var speed = Game.defaultSpeed
    var playSound = false

    private var pool: [Int32] = []
    private var guesses: [Int] = []
    private var live = false
    private var tries = 0
    private var needed = 0
    private var target = 0
    private var top = 0
    private var pending = 0.0
    private var timer: Timer?

    private static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f
    }()

    static func format(_ n: Int) -> String {
        formatter.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    /// Accepts 5000000, 5,000,000 or 5.000.000.
    static func parse(_ text: String) -> Int? {
        var t = text.trimmingCharacters(in: .whitespaces)
        if t.range(of: #"^\d{1,3}([.,]\d{3})+$"#, options: .regularExpression) != nil {
            t = t.replacingOccurrences(of: "[.,]", with: "", options: .regularExpression)
        }
        guard t.range(of: #"^\d{1,16}$"#, options: .regularExpression) != nil,
              let value = Int(t), value <= maxValue else { return nil }
        return value
    }

    var targetValue: Int { target }

    func row(_ index: Int) -> (number: Int, guess: Int) {
        if live {
            guard index < guesses.count else { return (0, -1) }
            return (tries - guesses.count + index + 1, guesses[index])
        }
        guard index < pool.count else { return (0, -1) }
        return (index + 1, Int(pool[index]))
    }

    func toggle(text: String, range: Int) {
        if running {
            stop("Stopped after \(Game.format(tries)) tries")
            return
        }
        let limit = range > 0 ? range : Game.maxValue
        guard let n = Game.parse(text), n <= limit else {
            message = "Type a whole number from 0 to \(Game.format(limit))."
            return
        }

        rows = 0
        target = n
        top = range > 0 ? range : min(Game.maxValue, max(100, (n + 99) / 100 * 100))
        live = top > Game.limit
        guesses = []
        pool = []
        if !live {
            // shuffle step by step until the number comes up, so nothing repeats
            pool = Array(0...Int32(top))
            var i = 0
            while true {
                pool.swapAt(i, Int.random(in: i..<pool.count))
                if Int(pool[i]) == n { break }
                i += 1
            }
            needed = i + 1
        }

        tries = 0
        pending = 0
        message = "Searching 0 - \(Game.format(top))..."
        running = true
        let t = Timer(timeInterval: 0.03, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)   // keeps running while scrolling
        timer = t
    }

    private func tick() {
        let rate = Game.rates[speed]
        pending += Double(rate) * 0.03
        let step = rate == 0 ? (live ? Game.keep : needed) : Int(pending)
        if step == 0 { return }
        pending = max(0, pending - Double(step))

        var found = false
        var last = 0
        if live {
            var k = 0
            while k < step && !found {
                last = Int.random(in: 0...top)
                guesses.append(last)
                tries += 1
                found = last == target
                k += 1
            }
            if guesses.count > Game.keep { guesses.removeFirst(guesses.count - Game.keep) }
            rows = guesses.count
        } else {
            tries = min(needed, tries + step)
            last = Int(pool[tries - 1])
            found = tries == needed
            rows = tries
        }

        big = Game.format(last)
        if found {
            stop("Found in \(Game.format(tries)) tries (range 0 - \(Game.format(top)))")
            if playSound { AudioServicesPlaySystemSound(1025) }
        }
    }

    func stop(_ text: String) {
        timer?.invalidate()
        timer = nil
        running = false
        message = text
    }

    func clear() {
        stop("Type a number")
        rows = 0
        big = "-"
        pool = []
        guesses = []
    }
}
