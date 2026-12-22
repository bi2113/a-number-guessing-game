import Foundation
import AudioToolbox

/// The game logic. Up to `limit` nothing repeats. Above it, each guess is worked out
/// from its try number and a random seed, so every try can be listed without storing any.
final class Game: ObservableObject {
    static let limit = 10_000_000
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
    private var seed: UInt64 = 0
    private var live = false
    private var tries = 0
    private var needed = 0
    private var target = 0
    private var top = 0
    private var pending = 0.0
    private var timer: Timer?
    private var job = 0   // lets a cancelled background shuffle be ignored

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

    /// The guess made on try number `index` (a fast counter-based random generator).
    @inline(__always)
    private static func guess(seed: UInt64, index: Int, top: Int) -> Int {
        var z = seed &+ UInt64(index) &* 0x9E3779B97F4A7C15
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z ^= z >> 31
        return Int(z % UInt64(top + 1))
    }

    func row(_ index: Int) -> (number: Int, guess: Int) {
        guard index >= 0, index < rows else { return (0, -1) }
        if live { return (index + 1, Game.guess(seed: seed, index: index, top: top)) }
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
        pool = []
        seed = UInt64.random(in: 0...UInt64.max)
        tries = 0
        pending = 0
        running = true
        job += 1
        let id = job

        if live {
            begin()
            return
        }

        // Shuffle in the background so big ranges never freeze the screen.
        message = "Preparing..."
        let size = top
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var shuffled = Array(0...Int32(size))
            var i = 0
            while true {
                shuffled.swapAt(i, Int.random(in: i..<shuffled.count))   // no repeats
                if Int(shuffled[i]) == n { break }
                i += 1
            }
            let result = shuffled
            let count = i + 1
            DispatchQueue.main.async {
                guard let self = self, self.job == id, self.running else { return }
                self.pool = result
                self.needed = count
                self.begin()
            }
        }
    }

    private func begin() {
        message = "Searching 0 - \(Game.format(top))..."
        let t = Timer(timeInterval: 0.03, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)   // keeps running while scrolling
        timer = t
    }

    private func tick() {
        let rate = Game.rates[speed]
        pending += Double(rate) * 0.03
        let step = rate == 0 ? (live ? Int.max : needed) : Int(pending)
        if step == 0 { return }
        pending = max(0, pending - Double(step))

        var found = false
        var last = 0
        if live {
            // instant mode works for a few milliseconds per tick, so the screen stays smooth
            let deadline = CFAbsoluteTimeGetCurrent() + 0.01
            var k = 0
            while k < step && !found {
                last = Game.guess(seed: seed, index: tries, top: top)
                tries += 1
                found = last == target
                k += 1
                if rate == 0 && k & 0xFFFF == 0 && CFAbsoluteTimeGetCurrent() > deadline { break }
            }
            rows = tries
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
        job += 1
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
    }
}
