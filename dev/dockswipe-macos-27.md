# Live Space and Mission Control swipes stop working on macOS 27

Shipped in 0.1.60.

## Symptom

After updating to macOS 27 (`27.2.1` / Build `26B131`), MX Master hold-to-swipe gestures (left/right for Spaces, up for live Mission Control) do nothing. Calibration still shows button hold, live delta, and swipe direction normally; tap (Mission Control) and swipe down (App Exposé) still work because they use `CoreDockSendNotification` rather than `DockSwipe`.

## Cause

Previously `DockSwipe.swift` synthesized trackpad dock-swipes by creating a blank `CGEvent` and writing private fields (`55=30`, `110=23`, `123`, `124`, `132`, `134`, `135`, `136`, `119`, `139`, `165`, `41`) plus a companion `55=29` event.

Starting in macOS 27, WindowServer / Dock ignores those legacy `CGEvent` fields for dock swipes and requires a type-30 `CGEvent` carrying an explicit `IOHIDEvent` attached via SkyLight’s `SLEventSetIOHIDEvent`:

- Event type: `kIOHIDEventTypeDockSwipe` (`23`)
- Phase: `IOHIDEventSetPhase` (`1` began, `2` changed, `4` ended, `8` cancelled)
- Motion (`kIOHIDEventFieldDockSwipeMotion`, `(23 << 16) + 1`): `1` horizontal, `2` vertical
- Flavor (`kIOHIDEventFieldDockSwipeFlavor`, `(23 << 16) + 5`): `3` (`kIOHIDGestureFlavorDockPrimary`) — leaving flavor at `0` causes Dock to drop the event
- Progress (`kIOHIDEventFieldDockSwipeProgress`, `(23 << 16) + 2`): absolute offset
- On `.ended` / `.cancelled`: append a child `Velocity` event (`IOHIDEventCreateVelocityEvent`) with `(exitSpeed, exitSpeed, 0)`
- Do not post the legacy `type = 29` companion event on macOS 27+

`SLEventSetIOHIDEvent` copies/serializes the `IOHIDEvent` into the `CGEvent`, so the caller must `CFRelease` the temporary `IOHIDEvent` (and child velocity event after `IOHIDEventAppendEvent`) to avoid leaking.

## What we changed

- Updated `DockSwipe.swift` to branch on `ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27`: build a type-30 `CGEvent`, attach the `kIOHIDEventTypeDockSwipe` `IOHIDEvent` via `SLEventSetIOHIDEvent`, and skip the type-29 companion. Pre-macOS 27 keeps the existing legacy `CGEvent` field recipe.
- Added `DockSwipeTests` covering both the macOS 27 `IOHIDEvent` payload and the legacy pre-27 fallback.

## Do not

Leave `kIOHIDEventFieldDockSwipeFlavor` at `0` on macOS 27 (Dock ignores it; it must be `kIOHIDGestureFlavorDockPrimary` = `3`), or assume `SLEventSetIOHIDEvent` retains the caller’s `IOHIDEvent` pointer without copying.
