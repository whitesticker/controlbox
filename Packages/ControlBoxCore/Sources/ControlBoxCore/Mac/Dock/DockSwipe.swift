import AppKit
import CoreGraphics
import Darwin
import Foundation

/// Posts the same dock-swipe events a Magic Trackpad uses so Spaces,
/// Mission Control, and App Expose follow the cursor instead of jumping.
enum DockSwipe {
    enum Axis: Int {
        case horizontal = 1
        case vertical = 2
    }

    enum Phase: Int {
        case began = 1
        case changed = 2
        case ended = 4
        case cancelled = 8
    }

    final class Session {
        /// Live Spaces follow: macOS commits at most one desktop per gesture
        /// session, so each full page is ended and a new session starts.
        var locksFullPages = false
        var location: CGPoint?

        private var origin = 0.0
        private var lastDelta = 0.0
        private var pending = 0.0
        private var lastPost = Date.distantPast
        private var started = false
        private var axis: Axis = .horizontal
        private var committedPages = 0.0
        private var lastAbsolute = 0.0

        var isActive: Bool { started }
        var offset: Double { origin }
        var currentAxis: Axis { axis }

        func add(_ delta: Double, axis: Axis) {
            setAbsolute(origin + delta, axis: axis)
        }

        /// Trackpad-style: the event carries the absolute swipe progress, not a
        /// delta that can jump backward if one sample is missing or reset.
        func setAbsolute(_ offset: Double, axis: Axis) {
            self.axis = axis
            lastAbsolute = offset
            if locksFullPages, axis == .horizontal {
                consumeFullPages(total: offset)
                postRemaining(offset - committedPages)
                return
            }
            postRemaining(offset)
        }

        @discardableResult
        func end(exitSpeed: Double? = nil, snapToNearestPage: Bool = true) -> Bool {
            if locksFullPages, axis == .horizontal {
                consumeFullPages(total: lastAbsolute)
                postRemaining(lastAbsolute - committedPages, force: true)
                let locked = abs(committedPages) >= 0.5
                let did = started ? finishNearestPage(exitSpeed: exitSpeed) : false
                committedPages = 0
                lastAbsolute = 0
                return did || locked
            }
            guard started else { return false }
            if abs(pending - origin) > 0.00005 {
                origin = pending
                postAbsolute(origin, phase: .changed)
            }
            if snapToNearestPage {
                return finishNearestPage(exitSpeed: exitSpeed)
            }
            let commit = abs(origin) >= 0.28
            postAbsolute(origin, phase: commit ? .ended : .cancelled, exitSpeed: exitSpeed)
            resetLiveState()
            return commit
        }

        func cancel() {
            if started {
                postAbsolute(origin, phase: .cancelled)
            }
            resetLiveState()
            committedPages = 0
            lastAbsolute = 0
        }

        /// Space (or Mission Control page) whose center is closest to the
        /// current preview. Halfway rounds away from the start.
        static func landingPage(offset: Double, axis: Axis) -> Double {
            let page = offset.rounded()
            switch axis {
            case .horizontal:
                return page
            case .vertical:
                return min(max(page, -1), 1)
            }
        }

        /// macOS `.ended` keeps one Space and rubber-bands the rest, even at
        /// offset 2.0. End the current session at ±1 and keep going.
        private func consumeFullPages(total: Double) {
            while abs(total - committedPages) >= 1.0 {
                let sign = (total - committedPages) > 0 ? 1.0 : -1.0
                if !started {
                    started = true
                    origin = 0
                    lastDelta = 0
                    pending = 0
                    lastPost = Date()
                    postAbsolute(0, phase: .began)
                }
                origin = sign
                pending = sign
                lastDelta = sign
                lastPost = Date()
                postAbsolute(origin, phase: .changed)
                postAbsolute(origin, phase: .ended, exitSpeed: 6 * sign)
                resetLiveState()
                committedPages += sign
            }
        }

        private func postRemaining(_ remaining: Double, force: Bool = false) {
            if !started {
                guard abs(remaining) > 0.00005 else { return }
                started = true
                origin = remaining
                lastDelta = remaining
                pending = remaining
                lastPost = Date()
                postAbsolute(remaining, phase: .began)
                return
            }
            pending = remaining
            let now = Date()
            if !force {
                guard now.timeIntervalSince(lastPost) >= 1.0 / 90.0 || abs(remaining - origin) >= 0.008 else {
                    return
                }
            }
            let delta = remaining - origin
            guard abs(delta) > 0.00005 else { return }
            lastPost = now
            lastDelta = delta
            origin = remaining
            postAbsolute(remaining, phase: .changed)
        }

        private func finishNearestPage(exitSpeed: Double?) -> Bool {
            let page = Self.landingPage(offset: origin, axis: axis)
            if abs(page) < 0.5 {
                postAbsolute(origin, phase: .cancelled, exitSpeed: exitSpeed ?? 0)
                resetLiveState()
                return false
            }
            if abs(page - origin) > 0.00005 {
                origin = page
                postAbsolute(origin, phase: .changed)
            }
            let sign = page > 0 ? 1.0 : -1.0
            postAbsolute(origin, phase: .ended, exitSpeed: exitSpeed ?? 6 * sign)
            resetLiveState()
            return true
        }

        private func resetLiveState() {
            started = false
            origin = 0
            lastDelta = 0
            pending = 0
        }

        private func postAbsolute(_ offset: Double, phase: Phase, exitSpeed: Double? = nil) {
            let speed: Double
            if let exitSpeed {
                speed = exitSpeed
            } else if phase == .ended || phase == .cancelled {
                speed = lastDelta * 100
            } else {
                speed = 0
            }
            postPair(offset: offset, axis: axis, phase: phase, exitSpeed: speed, location: location)
        }
    }

    static func play(axis: Axis, offset: Double) {
        let session = Session()
        let steps = 8
        let step = offset / Double(steps)
        session.add(step, axis: axis)
        for _ in 1..<steps {
            session.add(step, axis: axis)
        }
        session.end(snapToNearestPage: false)
    }

    /// DualSense button desktop switch only. One Space; 1.5 peeks into the next.
    static func playOneSpace(axis: Axis, towardPositive: Bool, at location: CGPoint? = nil) {
        let session = Session()
        session.location = location
        let sign = towardPositive ? 1.0 : -1.0
        let steps = 10
        for step in 1...steps {
            session.setAbsolute(sign * Double(step) / Double(steps), axis: axis)
        }
        session.end(exitSpeed: 6 * sign)
    }

    static var horizontalSpan: Double {
        max(NSScreen.main?.frame.width ?? 1440, 800)
    }

    static var verticalSpan: Double {
        max((NSScreen.main?.frame.height ?? 900) * 1.7, 700)
    }

    static var verticalSwipeSpan: Double {
        max(NSScreen.main?.frame.height ?? 900, 600) * 0.7
    }

    /// Same physical travel as a desktop switch at the same haptic-speed slider.
    static var liveVerticalSpan: Double {
        horizontalSpan
    }

    private static func field(_ raw: UInt32) -> CGEventField {
        CGEventField(rawValue: raw)!
    }

    static var usesIOHIDPayload: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27
    }

    static var systemNaturalScrollDirection: Bool {
        guard let value = CFPreferencesCopyAppValue(
            "com.apple.swipescrolldirection" as CFString,
            kCFPreferencesAnyApplication
        ) else {
            return true
        }
        return (value as? Bool) ?? true
    }

    static func makePair(
        offset: Double,
        axis: Axis,
        phase: Phase,
        exitSpeed: Double,
        location: CGPoint? = nil,
        useIOHIDPayload: Bool = usesIOHIDPayload,
        naturalScrollDirection: Bool = systemNaturalScrollDirection
    ) -> (event: CGEvent?, companion: CGEvent?) {
        if useIOHIDPayload,
           let event = CGEvent(source: nil),
           let dockControlType = CGEventType(rawValue: 30) {
            event.type = dockControlType
            // macOS 27 applies the system Natural Scrolling flip itself to
            // horizontal kIOHIDEventTypeDockSwipe events. DockSwipe callers
            // pass Space-index coordinates (+1 = Space to the right, matching
            // pre-27 field 136 = 0), so pre-flip horizontal progress/velocity
            // when system Natural Scrolling is enabled.
            let sign = (axis == .horizontal && naturalScrollDirection) ? -1.0 : 1.0
            if PrivateHID.attachDockSwipe(
                to: event,
                offset: offset * sign,
                axis: axis,
                phase: phase,
                exitSpeed: exitSpeed * sign
            ) {
                if let location {
                    event.location = location
                }
                return (event, nil)
            }
        }

        let companion = CGEvent(source: nil)
        companion?.setDoubleValueField(field(55), value: 29)
        companion?.setDoubleValueField(field(41), value: 33231)

        let event = CGEvent(source: nil)
        event?.setDoubleValueField(field(55), value: 30)
        event?.setDoubleValueField(field(110), value: 23)
        event?.setDoubleValueField(field(132), value: Double(phase.rawValue))
        event?.setDoubleValueField(field(134), value: Double(phase.rawValue))
        event?.setDoubleValueField(field(124), value: offset)

        var offsetFloat = Float(offset)
        var offsetBits: UInt32 = 0
        memcpy(&offsetBits, &offsetFloat, MemoryLayout<Float>.size)
        event?.setIntegerValueField(field(135), value: Int64(offsetBits))
        event?.setDoubleValueField(field(41), value: 33231)

        let weird: Double
        switch axis {
        case .horizontal: weird = 1.401298464324817e-45
        case .vertical: weird = 2.802596928649634e-45
        }
        event?.setDoubleValueField(field(119), value: weird)
        event?.setDoubleValueField(field(139), value: weird)
        event?.setDoubleValueField(field(123), value: Double(axis.rawValue))
        event?.setDoubleValueField(field(165), value: Double(axis.rawValue))
        event?.setIntegerValueField(field(136), value: 0)

        if phase == .ended || phase == .cancelled {
            event?.setDoubleValueField(field(129), value: exitSpeed)
            event?.setDoubleValueField(field(130), value: exitSpeed)
        }

        if let location {
            event?.location = location
            companion?.location = location
        }
        return (event, companion)
    }

    private static func postPair(
        offset: Double,
        axis: Axis,
        phase: Phase,
        exitSpeed: Double,
        location: CGPoint? = nil
    ) {
        let pair = makePair(
            offset: offset,
            axis: axis,
            phase: phase,
            exitSpeed: exitSpeed,
            location: location
        )
        if let event = pair.event {
            event.post(tap: .cgSessionEventTap)
        }
        if let companion = pair.companion {
            companion.post(tap: .cgSessionEventTap)
        }
    }

    /// macOS 27 ignores legacy DockSwipe CGEvent fields and expects a type-30
    /// `CGEvent` carrying an explicit `kIOHIDEventTypeDockSwipe` `IOHIDEvent`
    /// with `kIOHIDGestureFlavorDockPrimary` (`3`), attached via SkyLight's
    /// `SLEventSetIOHIDEvent`, without the legacy type-29 companion event.
    enum PrivateHID {
        static let dockSwipeType: UInt32 = 23
        static let dockSwipeBase: UInt32 = dockSwipeType << 16
        static let fieldMask: UInt32 = dockSwipeBase + 0
        static let fieldMotion: UInt32 = dockSwipeBase + 1
        static let fieldProgress: UInt32 = dockSwipeBase + 2
        static let fieldFlavor: UInt32 = dockSwipeBase + 5
        /// `kIOHIDGestureFlavorDockPrimary` from `IOHIDEventTypes.h`.
        static let dockPrimaryFlavor: Int64 = 3

        private typealias SetIOHIDEventFn = @convention(c) (CGEvent, UnsafeMutableRawPointer) -> Void
        private typealias CopyIOHIDEventFn = @convention(c) (CGEvent) -> UnsafeMutableRawPointer?
        private typealias CreateEventFn = @convention(c) (CFAllocator?, UInt32, UInt64, UInt32) -> UnsafeMutableRawPointer?
        private typealias CreateVelocityEventFn = @convention(c) (CFAllocator?, UInt64, Double, Double, Double, UInt32) -> UnsafeMutableRawPointer?
        private typealias SetPhaseFn = @convention(c) (UnsafeMutableRawPointer, UInt32) -> Void
        private typealias GetPhaseFn = @convention(c) (UnsafeMutableRawPointer) -> UInt32
        private typealias GetTypeFn = @convention(c) (UnsafeMutableRawPointer) -> UInt32
        private typealias SetIntFn = @convention(c) (UnsafeMutableRawPointer, UInt32, Int64) -> Void
        private typealias GetIntFn = @convention(c) (UnsafeMutableRawPointer, UInt32) -> Int64
        private typealias SetDoubleFn = @convention(c) (UnsafeMutableRawPointer, UInt32, Double) -> Void
        private typealias GetDoubleFn = @convention(c) (UnsafeMutableRawPointer, UInt32) -> Double
        private typealias AppendEventFn = @convention(c) (UnsafeMutableRawPointer, UnsafeMutableRawPointer, UInt32) -> Void
        private typealias ReleaseFn = @convention(c) (UnsafeMutableRawPointer) -> Void

        private struct Symbols {
            let setIOHIDEvent: SetIOHIDEventFn
            let copyIOHIDEvent: CopyIOHIDEventFn?
            let createEvent: CreateEventFn
            let createVelocityEvent: CreateVelocityEventFn?
            let setPhase: SetPhaseFn
            let getPhase: GetPhaseFn?
            let getType: GetTypeFn?
            let setInt: SetIntFn
            let getInt: GetIntFn?
            let setDouble: SetDoubleFn
            let getDouble: GetDoubleFn?
            let appendEvent: AppendEventFn?
            let release: ReleaseFn
        }

        private static let symbols: Symbols? = {
            let skyLight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOLOAD | RTLD_NOW)
                ?? dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
            let ioKit = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOLOAD | RTLD_NOW)
                ?? dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
            let coreFoundation = dlopen("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation", RTLD_NOLOAD | RTLD_NOW)
                ?? dlopen("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation", RTLD_NOW)

            guard let skyLight, let ioKit, let coreFoundation,
                  let setIOHIDEventPtr = dlsym(skyLight, "SLEventSetIOHIDEvent"),
                  let createEventPtr = dlsym(ioKit, "IOHIDEventCreate"),
                  let setPhasePtr = dlsym(ioKit, "IOHIDEventSetPhase"),
                  let setIntPtr = dlsym(ioKit, "IOHIDEventSetIntegerValue"),
                  let setDoublePtr = dlsym(ioKit, "IOHIDEventSetDoubleValue"),
                  let releasePtr = dlsym(coreFoundation, "CFRelease")
            else {
                return nil
            }

            return Symbols(
                setIOHIDEvent: unsafeBitCast(setIOHIDEventPtr, to: SetIOHIDEventFn.self),
                copyIOHIDEvent: dlsym(skyLight, "SLEventCopyIOHIDEvent").map { unsafeBitCast($0, to: CopyIOHIDEventFn.self) },
                createEvent: unsafeBitCast(createEventPtr, to: CreateEventFn.self),
                createVelocityEvent: dlsym(ioKit, "IOHIDEventCreateVelocityEvent").map { unsafeBitCast($0, to: CreateVelocityEventFn.self) },
                setPhase: unsafeBitCast(setPhasePtr, to: SetPhaseFn.self),
                getPhase: dlsym(ioKit, "IOHIDEventGetPhase").map { unsafeBitCast($0, to: GetPhaseFn.self) },
                getType: dlsym(ioKit, "IOHIDEventGetType").map { unsafeBitCast($0, to: GetTypeFn.self) },
                setInt: unsafeBitCast(setIntPtr, to: SetIntFn.self),
                getInt: dlsym(ioKit, "IOHIDEventGetIntegerValue").map { unsafeBitCast($0, to: GetIntFn.self) },
                setDouble: unsafeBitCast(setDoublePtr, to: SetDoubleFn.self),
                getDouble: dlsym(ioKit, "IOHIDEventGetDoubleValue").map { unsafeBitCast($0, to: GetDoubleFn.self) },
                appendEvent: dlsym(ioKit, "IOHIDEventAppendEvent").map { unsafeBitCast($0, to: AppendEventFn.self) },
                release: unsafeBitCast(releasePtr, to: ReleaseFn.self)
            )
        }()

        @discardableResult
        static func attachDockSwipe(
            to event: CGEvent,
            offset: Double,
            axis: Axis,
            phase: Phase,
            exitSpeed: Double
        ) -> Bool {
            guard let symbols else { return false }
            guard let hid = symbols.createEvent(nil, dockSwipeType, 0, 0) else { return false }
            defer { symbols.release(hid) }

            symbols.setPhase(hid, UInt32(phase.rawValue))
            symbols.setInt(hid, fieldMotion, Int64(axis.rawValue))
            symbols.setInt(hid, fieldFlavor, dockPrimaryFlavor)
            symbols.setDouble(hid, fieldProgress, offset)

            if phase == .ended || phase == .cancelled,
               let createVelocity = symbols.createVelocityEvent,
               let append = symbols.appendEvent,
               let velocity = createVelocity(nil, 0, exitSpeed, exitSpeed, 0, 0) {
                append(hid, velocity, 0)
                symbols.release(velocity)
            }

            symbols.setIOHIDEvent(event, hid)
            return true
        }

        struct AttachedSummary: Equatable {
            let type: UInt32
            let phase: UInt32
            let motion: Int64
            let progress: Double
            let flavor: Int64
        }

        static func inspectAttached(on event: CGEvent) -> AttachedSummary? {
            guard let symbols,
                  let copy = symbols.copyIOHIDEvent,
                  let getType = symbols.getType,
                  let getPhase = symbols.getPhase,
                  let getInt = symbols.getInt,
                  let getDouble = symbols.getDouble,
                  let hid = copy(event)
            else {
                return nil
            }
            defer { symbols.release(hid) }
            return AttachedSummary(
                type: getType(hid),
                phase: getPhase(hid),
                motion: getInt(hid, fieldMotion),
                progress: getDouble(hid, fieldProgress),
                flavor: getInt(hid, fieldFlavor)
            )
        }
    }
}
