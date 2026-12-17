//
//  DebugOverlay.swift
//  Bloom
//

#if DEBUG
    import SwiftUI
    import UIKit

    /// A tiny always-on performance HUD for debug builds: FPS, frame time, a frame-time graph,
    /// process footprint split into an app estimate and Go's live/reserved memory, and dropped
    /// frames. It publishes at 10 Hz so it does not fight the app.
    struct DebugOverlay: View {
        @State private var metrics: DebugMetrics

        init(bloomRootMemory: @escaping @MainActor () -> BloomRootMemory) {
            _metrics = State(initialValue: DebugMetrics(bloomRootMemory: bloomRootMemory))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                HStack(spacing: Theme.spacing.sm) {
                    Text(verbatim: "\(Int(metrics.fps)) FPS")
                    Text(verbatim: String(format: "%.1f ms", metrics.frameMilliseconds))
                    Text(verbatim: String(format: "Process %.0f MB", metrics.processMegabytes))
                }
                Text(verbatim: metrics.memorySummary)
                Text(verbatim: metrics.goSummary)
                Canvas { context, size in
                    let samples = metrics.samples
                    let count = max(samples.count, 1)
                    let step = size.width / CGFloat(count)
                    var path = Path()
                    for (index, sample) in samples.enumerated() {
                        let height = min(sample / 33.3, 1) * size.height
                        path.addRect(
                            CGRect(
                                x: CGFloat(index) * step,
                                y: size.height - height,
                                width: max(step - 1, 1),
                                height: height
                            )
                        )
                    }
                    context.fill(path, with: .color(graphColor))
                }
                .frame(width: 120, height: 28)
                HStack(spacing: Theme.spacing.sm) {
                    Text(verbatim: "Dropped \(metrics.droppedFrames)")
                    Text(verbatim: "Frame budget 16.7 ms")
                }
            }
            .font(.system(size: 9, weight: .semibold, design: .monospaced))
            .foregroundStyle(Theme.colors.white)
            .padding(Theme.spacing.sm)
            .background(Theme.colors.black.opacity(0.72), in: RoundedRectangle(cornerRadius: Theme.radius.xs))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius.xs)
                    .stroke(Theme.colors.border, lineWidth: Theme.borderWidth.md)
            }
            .allowsHitTesting(false)
            .onAppear { metrics.start() }
            .onDisappear { metrics.stop() }
        }

        private var graphColor: Color {
            guard !metrics.samples.isEmpty else { return Theme.colors.green }
            if metrics.frameMilliseconds > 24 {
                return Theme.colors.red
            }
            if metrics.frameMilliseconds > 18 {
                return Theme.colors.yellow
            }
            return Theme.colors.green
        }
    }

    /// A separate passthrough window so the HUD stays above sheets, alerts and the chat.
    @MainActor
    final class DebugOverlayWindow {
        static let shared = DebugOverlayWindow()
        private var window: UIWindow?

        func show(bloomRootMemory: @escaping @MainActor () -> BloomRootMemory) {
            guard window == nil,
                  let scene = UIApplication.shared.connectedScenes
                      .compactMap({ $0 as? UIWindowScene })
                      .first
            else { return }

            let root = DebugOverlay(bloomRootMemory: bloomRootMemory)
                .padding(.top, 56)
                .padding(.trailing, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            let host = UIHostingController(rootView: root)
            host.view.backgroundColor = .clear
            host.view.isUserInteractionEnabled = false

            let window = UIWindow(windowScene: scene)
            window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue + 1)
            window.backgroundColor = .clear
            window.isOpaque = false
            window.isUserInteractionEnabled = false
            window.rootViewController = host
            window.isHidden = false
            self.window = window
        }
    }

    @MainActor
    @Observable
    private final class DebugMetrics {
        private(set) var fps: Double = 0
        private(set) var frameMilliseconds: Double = 0
        private(set) var memorySummary = ""
        private(set) var goSummary = ""
        private(set) var processMegabytes: Double = 0
        private(set) var samples: [Double] = []
        private(set) var droppedFrames = 0

        @ObservationIgnored private let bloomRootMemory: @MainActor () -> BloomRootMemory
        @ObservationIgnored private let target = DisplayLinkTarget()
        @ObservationIgnored private var link: CADisplayLink?
        @ObservationIgnored private var lastTimestamp: CFTimeInterval = 0
        @ObservationIgnored private var pending: [Double] = []
        @ObservationIgnored private var pendingDrops = 0
        @ObservationIgnored private var lastPublish: CFTimeInterval = 0
        @ObservationIgnored private var lastMemoryUpdate: CFTimeInterval = 0

        init(bloomRootMemory: @escaping @MainActor () -> BloomRootMemory) {
            self.bloomRootMemory = bloomRootMemory
        }

        func start() {
            guard link == nil else { return }
            target.onTick = { [weak self] timestamp in self?.record(timestamp) }
            let link = CADisplayLink(target: target, selector: #selector(DisplayLinkTarget.tick(_:)))
            // Let ProMotion pick 60/80/120 instead of pinning the link to 60 Hz.
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
            link.add(to: .main, forMode: .common)
            self.link = link
        }

        func stop() {
            link?.invalidate()
            link = nil
        }

        private func record(_ timestamp: CFTimeInterval) {
            defer { lastTimestamp = timestamp }
            guard lastTimestamp > 0 else { return }
            let delta = timestamp - lastTimestamp
            guard delta > 0, delta < 1 else { return }
            if delta > 1.0 / 55.0 {
                pendingDrops += 1
            }
            pending.append(delta * 1000)
            if pending.count > 60 {
                pending.removeFirst(pending.count - 60)
            }
            guard timestamp - lastPublish > 0.1 else { return }
            lastPublish = timestamp
            // A 60-frame average is steadier than the last frame, which swings with every hitch.
            let average = pending.reduce(0, +) / Double(pending.count)
            samples = pending
            droppedFrames += pendingDrops
            pendingDrops = 0
            frameMilliseconds = average
            fps = average > 0 ? 1000 / average : 0
            if timestamp - lastMemoryUpdate >= 1 {
                lastMemoryUpdate = timestamp
                updateMemory()
            }
        }

        private func updateMemory() {
            let memory = DebugMemory(totalBytes: Self.footprintBytes(), goMemory: bloomRootMemory())
            processMegabytes = memory.processMB
            memorySummary = String(
                format: "App %.0f MB   Go used %.0f MB",
                memory.appMB,
                memory.goUsedMB
            )
            goSummary = String(
                format: "Go reserved %.0f MB",
                memory.goReservedMB
            )
        }

        private static func footprintBytes() -> UInt64 {
            var info = task_vm_info_data_t()
            var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
            let result = withUnsafeMutablePointer(to: &info) { pointer in
                pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                    task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), rebound, &count)
                }
            }
            guard result == KERN_SUCCESS else { return 0 }
            return info.phys_footprint
        }
    }

    @MainActor
    private final class DisplayLinkTarget: NSObject {
        var onTick: ((CFTimeInterval) -> Void)?

        @objc func tick(_ link: CADisplayLink) {
            onTick?(link.timestamp)
        }
    }
#endif
