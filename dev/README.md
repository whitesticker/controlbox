# Control Box problem log

One issue type per file. These are failures we already hit while working on DualSense, Apple TV remote, and MX Master support.

## Read in this order (MX Master)

0. [mx-master-3s-hid.md](mx-master-3s-hid.md) — current 3S hardware: BLE `0xB034`, nested `0xFF43` / `0x11`, CID `0x00C3`.

0a. [logitech-generic-hidpp.md](logitech-generic-hidpp.md) — safe generic discovery, capabilities, identity, dynamic controls, and reporting ownership.

1. [mx-master-4-pointer-and-haptic.md](mx-master-4-pointer-and-haptic.md) — current working model: sliders, defaults, haptic vs gesture-button pipelines, what not to do.
2. [mx-master-4-ble-haptic.md](mx-master-4-ble-haptic.md) — BLE hardware: report `0x02` button 7, nested HID++ `0x11`.
3. [haptic-vs-back-gesture.md](haptic-vs-back-gesture.md) — raw-XY capability gating and the earlier Back-gesture failures.
4. [todo.md](todo.md) — HID / MX fix list.
5. [roadmap.md](roadmap.md) — product backlog (mic, HUD, MX Keys remapping, window management, onboarding, product page, settings export, Pointer & Scroll vs System Settings). MX Mechanical settings, System Monitor (top), Dock Previews, per-app mouse profiles, SmartShift, and thumb-wheel sensitivity are shipped. See [per-app-mouse-profiles.md](per-app-mouse-profiles.md), [mx-smartshift.md](mx-smartshift.md).

HID primer and “should we drop HID++?” live in chat and `AGENTS.md`. This folder is incident notes, the MX4 working model, plus that list. Repeating timers and system-API polls are listed in [polling-loops.md](polling-loops.md).

## Incident notes

| File | Symptom |
|---|---|
| [bluetooth-paired-devices-heap-corruption.md](bluetooth-paired-devices-heap-corruption.md) | App crashes on launch or while listing devices |
| [hid-open-seize-dual-mouse.md](hid-open-seize-dual-mouse.md) | Crash or dead input with two Logitech mice |
| [hidpp-divert-steals-pointer.md](hidpp-divert-steals-pointer.md) | Pointer dies until the mouse is power-cycled |
| [extra-buttons-missing-in-calibration.md](extra-buttons-missing-in-calibration.md) | Haptic / back / forward / gesture button do not light up |
| [mx4-gesture-button-freezes-pointer.md](mx4-gesture-button-freezes-pointer.md) | MX4 gesture button swipe freezes the pointer or hitches |
| [mx4-clicks-missing-in-calibration.md](mx4-clicks-missing-in-calibration.md) | MX4 left / right / wheel stay idle in Calibration |
| [thumb-wheel-smooth-scroll-dead.md](thumb-wheel-smooth-scroll-dead.md) | Thumb wheel scroll does nothing with Smooth scrolling on; tabs still work |
| [focused-host-still-injects.md](focused-host-still-injects.md) | Gestures still run the Mac while Control Box is focused |
| [adhoc-signing-resets-tcc.md](adhoc-signing-resets-tcc.md) | Accessibility / Input Monitoring must be re-added every build |
| [mx-master-3s-wrong-usage-page.md](mx-master-3s-wrong-usage-page.md) | 3S never attaches while Master 4 does |
| [mx-master-3s-hid.md](mx-master-3s-hid.md) | BLE 3S HID++ lives on the mouse device, not a second collection |
| [mx-settings-panel-wrong-model.md](mx-settings-panel-wrong-model.md) | 3S is controlled from the remembered MX4 settings panel |
| [mx-master-4-ble-haptic.md](mx-master-4-ble-haptic.md) | BLE MX4 haptic/HID++ live on the mouse report, not `0xFF00` |
| [mx-mechanical-hid.md](mx-mechanical-hid.md) | BLE MX Mechanical HID++ lives on the keyboard device; settings only |
| [logi-bolt-receiver.md](logi-bolt-receiver.md) | Bolt-only MX 3S / 4 never attach; `C548` is slots, not the mouse |
| [bolt-pair-mouse-asks-keyboard-code.md](bolt-pair-mouse-asks-keyboard-code.md) | Bolt pairing a mouse asks for a typed keyboard code |
| [two-same-model-mice-one-row.md](two-same-model-mice-one-row.md) | Two MX Master 3S share one sidebar row |
| [mappings-lost-after-mac-sleep.md](mappings-lost-after-mac-sleep.md) | Mouse mappings stop after Mac sleep / wake |
| [bolt-name-non-ascii.md](bolt-name-non-ascii.md) | Bolt page shows a Chinese device name as "3"; rename byte limit |
| [device-rename-wrong-device.md](device-rename-wrong-device.md) | Rename wrote to the newly selected device or was silently dropped; commit on Return, per-device retry |
| [monitor-ignores-ddc-reads.md](monitor-ignores-ddc-reads.md) | External monitor brightness does nothing (monitor ignores DDC reads) |
| [clicks-dead-system-wide.md](clicks-dead-system-wide.md) | Clicks stop working from every device (a held Magic Mouse, not Control Box) |
| [haptic-swipe-scales-with-dpi.md](haptic-swipe-scales-with-dpi.md) | High DPI makes hold-to-swipe much faster than 1000 DPI |
| [dockswipe-down-skips-app-expose.md](dockswipe-down-skips-app-expose.md) | Swipe down never opens App Exposé |
| [haptic-tap-starts-swipe.md](haptic-tap-starts-swipe.md) | A tap also peeks Spaces or Mission Control |
| [dockswipe-progress-snapback.md](dockswipe-progress-snapback.md) | Spaces / Mission Control jump backward mid-swipe |
| [dockswipe-button-overshoot.md](dockswipe-button-overshoot.md) | L1/R1 desktop switch peeks into the next Space and bounces |
| [dockswipe-commit-nearest.md](dockswipe-commit-nearest.md) | Gesture Space swipe only lands one desktop, or pops back to the start |
| [dockswipe-macos-27.md](dockswipe-macos-27.md) | Live Space and Mission Control swipes stop working after updating to macOS 27 |
| [app-switcher-no-bar.md](app-switcher-no-bar.md) | Next/Previous application swaps apps with no Command-Tab bar |
| [app-switcher-window-preview.md](app-switcher-window-preview.md) | Application switcher has no window cards |
| [app-switcher-preview-arrow-keys.md](app-switcher-preview-arrow-keys.md) | App switcher preview ignores Left/Right and then lags Tab by one |
| [caps-lock-modifier.md](caps-lock-modifier.md) | Caps Lock toggles caps instead of acting as a modifier |
| [media-gesture-skip-dead.md](media-gesture-skip-dead.md) | Media left/right does not skip tracks |
| [gesture-owner-haptic-only.md](gesture-owner-haptic-only.md) | Gesture ownership follows each control’s raw-XY capability |
| [haptic-vs-back-gesture.md](haptic-vs-back-gesture.md) | Earlier Back-gesture failures and current safety limits |
| [ddc-identity-from-wrong-framebuffer.md](ddc-identity-from-wrong-framebuffer.md) | Displays lists an extra monitor; a named slider does not drive that panel |
| [arrangement-duplicate-combo.md](arrangement-duplicate-combo.md) | Display Arrangement lists the same monitors as two groups |
| [process-tap-exclusive.md](process-tap-exclusive.md) | Per-app volume does nothing while FineTune or another tap mixer is open |
| [macbook-app-volume-binary.md](macbook-app-volume-binary.md) | MacBook speakers: per-app slider is 100% or silence |
| [macbook-app-volume-system-lag.md](macbook-app-volume-system-lag.md) | Sequoia: moving a Sound slider freezes the whole Mac |
| [audio-permission-stale.md](audio-permission-stale.md) | Permissions still asks after System Audio Recording is granted |
| [mac-panes-gated-on-mx.md](mac-panes-gated-on-mx.md) | Window Grab and Pointer & Scroll stay off until an MX Master is attached |
| [per-app-mouse-profiles.md](per-app-mouse-profiles.md) | One MX mouse uses a different Control mapping per frontmost app |
| [mx-wheel-modes.md](mx-wheel-modes.md) | Thumb wheel uses one continuous mode; main wheel stays native |
| [mx-smartshift.md](mx-smartshift.md) | Free Spin / Ratchet + SmartShift sensitivity; Calibration thumb-wheel gain |
| [mx-wheel-fires-thumb.md](mx-wheel-fires-thumb.md) | Main-wheel CGEvents pulse the thumb mapping |
| [move-windows-across-spaces.md](move-windows-across-spaces.md) | Dock modifier click could not pull another app’s window off its Space (feature removed) |
| [window-grab-only-own-app.md](window-grab-only-own-app.md) | Window grab moves Control Box but not Finder, Safari, or other apps |
| [night-shift-hijack-hang.md](night-shift-hijack-hang.md) | App beachballs on launch while Night Shift take-over is on |
| [night-shift-flips-dark-mode.md](night-shift-flips-dark-mode.md) | Relaunch forces Dark while Night Shift take-over is on |
| [night-shift-max-not-yellow.md](night-shift-max-not-yellow.md) | Chart top is not as yellow as System Settings More Warm |
| [night-shift-beyond-apple-yellow.md](night-shift-beyond-apple-yellow.md) | Apple Night Shift cannot go below 2700 K |
| [space-switch-wallpaper-black.md](space-switch-wallpaper-black.md) | MacBook wallpaper goes black when switching Spaces |
| [trackpad-scroll-lag-with-mx.md](trackpad-scroll-lag-with-mx.md) | MacBook trackpad scroll stutters once an MX Master is attached |
| [device-settings-scroll-lag.md](device-settings-scroll-lag.md) | Device sidebar page stutters when scrolled, even disconnected |
| [system-monitor-reorder.md](system-monitor-reorder.md) | System Monitor dashboard rows cannot be dragged in settings |
| [system-monitor-arrow-jitter.md](system-monitor-arrow-jitter.md) | Menu bar ↑/↓ arrows slide when the speed digits change length |
| [system-monitor-menu-bar-icon.md](system-monitor-menu-bar-icon.md) | System Monitor menu bar icon items are chosen in the pane (two drag rows), fixed width per item |
| [system-monitor-memory-pressure.md](system-monitor-memory-pressure.md) | System Monitor memory pressure was RAM in use; now `kern.memorystatus_level`, colored by the kernel's pressure level |
| [system-monitor-top-processes.md](system-monitor-top-processes.md) | System Monitor top-process lists: memory footprint and energy from a long-lived `top`, network as current speed via `nettop -n` |
| [system-monitor-menu-lag-and-gaps.md](system-monitor-menu-lag-and-gaps.md) | System Monitor menu lags under load; detail submenus gap when Top processes changes count; NSMenu's submenu delay (dropdown is now panels) |
| [system-monitor-sensor-groups.md](system-monitor-sensor-groups.md) | Which SMC key prefixes go in which Sensors submenu group |
| [system-monitor-history-submenu.md](system-monitor-history-submenu.md) | History as a third-level submenu opened over the main menu; now a column inside the detail submenu (drawn with `Canvas`; see menu-lag note) |
| [menu-bar-extras-and-login.md](menu-bar-extras-and-login.md) | Launch at Login, Hide Dock / Command-Q, brightness and Sound extras |
| [glass-panel-square-box.md](glass-panel-square-box.md) | Square box behind a glass menu panel while it is the key window |
| [control-center-panel.md](control-center-panel.md) | The Control Box extra was only Open / Quit; now a Control Center–style panel, edited in its pane |
| [dock-window-preview.md](dock-window-preview.md) | Dock hover does not show window thumbnails |
| [dock-preview-lists-window-chrome.md](dock-preview-lists-window-chrome.md) | Dock preview cards include inspectors and mini widgets |
| [dock-preview-other-space-icon.md](dock-preview-other-space-icon.md) | Other-Space Dock preview is only the app icon |
| [shake-to-focus.md](shake-to-focus.md) | Shaking a window does not hide the others |
| [modifier-chip-tint.md](modifier-chip-tint.md) | Modifier chips do not look selected on older macOS |
| [apple-tv-battery-registry-cpu.md](apple-tv-battery-registry-cpu.md) | Idle Control Box pegs a CPU core when the Apple TV remote is attached |
| [poll-timer-cpu.md](poll-timer-cpu.md) | After the battery walk, idle Debug still sits at 10–20% CPU |
| [main-thread-stalls-lag-whole-mac.md](main-thread-stalls-lag-whole-mac.md) | After a day up, typing, pointer, and scroll lag across the whole Mac |
| [polling-loops.md](polling-loops.md) | Inventory of timers and system-API polls (start here when idle CPU or a loop looks wrong) |
| [generic-gamepad.md](generic-gamepad.md) | Non-Sony controller is "Not supported yet"; plan for a `GamepadSession` base with DualSense as a subclass, plus its Calibration page |
