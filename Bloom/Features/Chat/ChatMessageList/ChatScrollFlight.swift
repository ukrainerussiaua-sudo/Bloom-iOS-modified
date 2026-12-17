//
//  ChatScrollFlight.swift
//  Bloom
//

import UIKit

/// Drives an upward fling past a page insert: UIKit stops its deceleration when the item count
/// changes, so the list takes the glide over at lift-off and runs the same curve itself.
final class ChatScrollFlight {
    /// `UIScrollView.DecelerationRate.normal` decays at 0.998 per millisecond, i.e. exp(-2t).
    private static let decay: CGFloat = 2
    private static let minimumVelocity: CGFloat = 40

    /// Called when the glide ends on its own, so the list can settle deferred layout work.
    var onStop: (() -> Void)?

    private weak var scrollView: UIScrollView?
    private nonisolated(unsafe) var displayLink: CADisplayLink?
    private var velocity: CGFloat = 0
    private var lastStep: CFTimeInterval = 0

    deinit {
        displayLink?.invalidate()
    }

    func attach(_ scrollView: UIScrollView) {
        self.scrollView = scrollView
    }

    /// `velocity` is the lift-off speed in points per second; the curve decays it like `.normal`.
    func begin(velocity speed: CGFloat) {
        guard let scrollView, speed > 1 else { return }
        cancel()
        velocity = speed
        lastStep = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(step))
        // Follow the display instead of a fixed rate: ProMotion needs the system's maximum.
        if let maxRate = scrollView.window?.screen.maximumFramesPerSecond, maxRate > 60 {
            let rate = Float(maxRate)
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: rate, preferred: rate)
        }
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func cancel() {
        stop()
    }

    @objc private func step() {
        guard let scrollView, !scrollView.isTracking, !scrollView.isDragging else {
            stop()
            return
        }
        let now = CACurrentMediaTime()
        let deltaTime = min(now - lastStep, 1.0 / 30.0)
        lastStep = now
        velocity *= exp(-Self.decay * CGFloat(deltaTime))
        guard abs(velocity) > Self.minimumVelocity else {
            finish()
            return
        }
        let minY = -scrollView.contentInset.top
        let maxY = max(minY, scrollView.contentSize.height - scrollView.bounds.height + scrollView.contentInset.bottom)
        let next = min(max(scrollView.contentOffset.y + velocity * CGFloat(deltaTime), minY), maxY)
        scrollView.contentOffset.y = next
        if next == minY || next == maxY {
            finish()
        }
    }

    private func finish() {
        stop()
        onStop?()
    }

    private func stop() {
        displayLink?.invalidate()
        displayLink = nil
        velocity = 0
    }
}
