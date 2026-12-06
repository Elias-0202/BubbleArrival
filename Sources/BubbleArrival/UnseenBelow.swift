import UIKit

/// Counts messages that arrive while the reader is scrolled up in history, and remembers the
/// first one, so a "jump to latest" button can show a number and take the reader to where the
/// new messages begin.
///
/// ```swift
/// let unseen = UnseenBelowTracker<Message.ID>()
/// // on scroll:
/// unseen.distanceFromLatest = distanceFromBottom
/// // when live messages arrive (not history pages, not your own):
/// unseen.noteArrivals(newIDsFromTheOtherPerson)
/// badge.setCount(unseen.count)
/// // on tap:
/// if let id = unseen.firstUnseen { scrollToCenter(id) } else { scrollToBottom() }
/// unseen.clear()
/// ```
public final class UnseenBelowTracker<ItemID: Hashable> {
    /// Further than this from the newest message counts as reading history.
    public var threshold: CGFloat = 300
    /// Keep this updated from `scrollViewDidScroll`. Coming back within `threshold` clears the count.
    public var distanceFromLatest: CGFloat = 0 {
        didSet { if !isReadingHistory { clear() } }
    }
    public var isReadingHistory: Bool { distanceFromLatest > threshold }
    public private(set) var count = 0
    public private(set) var firstUnseen: ItemID?

    public init() {}

    /// Call with newly arrived live items. Ignored unless the reader is in history.
    public func noteArrivals<S: Sequence>(_ ids: S) where S.Element == ItemID {
        guard isReadingHistory else { return }
        for id in ids {
            if firstUnseen == nil { firstUnseen = id }
            count += 1
        }
    }

    public func clear() {
        count = 0
        firstUnseen = nil
    }
}

/// A small count bubble to pin on the corner of a "jump to latest" button.
/// It pops in from 30 % scale with a spring, rolls when the number changes and shrinks away at 0.
public final class UnseenBadgeView: UIView {
    private let label = UILabel()
    public private(set) var count = 0

    public init(tint: UIColor = UIColor(red: 0.85, green: 0.47, blue: 0.34, alpha: 1)) {
        super.init(frame: .zero)
        backgroundColor = tint
        isUserInteractionEnabled = false
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        addSubview(label)
        alpha = 0
        transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    public override var intrinsicContentSize: CGSize {
        let w = label.intrinsicContentSize.width + 10
        return CGSize(width: max(17, w), height: 15)
    }
    public override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds
        layer.cornerRadius = bounds.height / 2
    }

    public func setCount(_ n: Int) {
        let old = count
        count = n
        guard n != old else { return }
        let reduce = UIAccessibility.isReduceMotionEnabled
        if n > 0 {
            if old > 0, !reduce {
                let roll = CATransition()
                roll.type = .push
                roll.subtype = n > old ? .fromTop : .fromBottom
                roll.duration = 0.18
                label.layer.add(roll, forKey: "roll")
            }
            label.text = n > 99 ? "99+" : "\(n)"
            accessibilityLabel = label.text
            invalidateIntrinsicContentSize()
        }
        let shown = n > 0
        guard shown != (old > 0) else { return }
        let target = shown ? CGAffineTransform.identity : CGAffineTransform(scaleX: 0.3, y: 0.3)
        if reduce {
            transform = .identity
            UIView.animate(withDuration: 0.18) { self.alpha = shown ? 1 : 0 }
        } else {
            UIView.animate(withDuration: 0.32, delay: 0, usingSpringWithDamping: 0.86, initialSpringVelocity: 0,
                           options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.alpha = shown ? 1 : 0
                self.transform = target
            }
        }
    }
}
