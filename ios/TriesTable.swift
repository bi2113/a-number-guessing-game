import SwiftUI
import UIKit

/// The list of every try. Only the rows on screen exist, and the scroll bar is
/// mapped onto the full list, so millions of tries stay smooth and none are dropped.
struct TriesTable: UIViewRepresentable {
    @ObservedObject var game: Game

    func makeUIView(context: Context) -> TriesScroll {
        let view = TriesScroll()
        view.provider = { [unowned game] index in
            let item = game.row(index)
            return (item.number, item.guess, item.guess == game.targetValue && !game.running)
        }
        return view
    }

    func updateUIView(_ view: TriesScroll, context: Context) {
        view.update(rows: game.rows, follow: game.running)
    }
}

final class TriesScroll: UIScrollView, UIScrollViewDelegate {
    private let rowHeight: CGFloat = 26
    private let maxContent: CGFloat = 8_000_000   // keeps scrolling precise
    private var rowViews: [TryRowView] = []
    private var rows = 0
    var provider: (Int) -> (number: Int, guess: Int, hit: Bool) = { _ in (0, 0, false) }

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        backgroundColor = .clear
        alwaysBounceVertical = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func update(rows: Int, follow: Bool) {
        self.rows = rows
        let height = max(bounds.height, min(CGFloat(rows) * rowHeight, maxContent))
        if contentSize.height != height { contentSize = CGSize(width: bounds.width, height: height) }
        if follow && rows > 0 {
            contentOffset = CGPoint(x: 0, y: max(0, height - bounds.height))
        }
        layoutRows()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) { layoutRows() }

    override func layoutSubviews() {
        super.layoutSubviews()
        layoutRows()
    }

    private func layoutRows() {
        guard bounds.height > 0 else { return }
        let visible = Int(ceil(bounds.height / rowHeight)) + 2
        while rowViews.count < visible {
            let view = TryRowView()
            addSubview(view)
            rowViews.append(view)
        }

        // map the scroll position onto the full list of rows
        let maxOffset = max(0, contentSize.height - bounds.height)
        let fraction = maxOffset > 0 ? min(1, max(0, Double(contentOffset.y / maxOffset))) : 0
        let span = max(0, Double(rows) - Double(bounds.height / rowHeight))
        let exact = fraction * span
        let first = Int(exact)
        let shift = CGFloat(exact - Double(first)) * rowHeight

        for (k, view) in rowViews.enumerated() {
            let index = first + k
            if index < rows {
                let item = provider(index)
                view.isHidden = false
                view.frame = CGRect(x: 0, y: contentOffset.y - shift + CGFloat(k) * rowHeight,
                                    width: bounds.width, height: rowHeight)
                view.set(number: Game.format(item.number), guess: Game.format(item.guess), hit: item.hit)
            } else {
                view.isHidden = true
            }
        }
    }
}

final class TryRowView: UIView {
    private let number = UILabel()
    private let guess = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        for label in [number, guess] {
            label.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .regular)
            label.translatesAutoresizingMaskIntoConstraints = false
            addSubview(label)
            label.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        }
        number.textColor = .secondaryLabel
        guess.textColor = .label
        number.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16).isActive = true
        guess.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func set(number: String, guess: String, hit: Bool) {
        self.number.text = number
        self.guess.text = guess
        backgroundColor = hit ? UIColor.systemGreen.withAlphaComponent(0.4) : .clear
    }
}
