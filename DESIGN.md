* Assisted-by: OpenCode · DeepSeek V4.1 Flash <opencode-opencodego-deepseekv41flash@local>

# Design

## 1. Problem and goals

macOS stores per-app notification settings in an undocumented preference format. The System Settings UI is the only official editor. The user wants one target state for every app:

- allow notifications;
- show notifications only in Notification Centre;
- use persistent alerts;
- disable badges and sounds;
- use the default preview setting;
- group notifications automatically;
- summarise notifications;
- enable time-sensitive and critical alerts where the app supports them.

The goals are:

- read the live state;
- apply the target state to every app;
- verify the result;
- avoid a terminal-wide Accessibility grant;
- keep a safe backup and a restore path.

The non-goals are:

- iOS or iPadOS;
- global Focus or Do Not Disturb changes;
- notifications that an app never requested;
- a network service.

## 2. Architecture

The project has two parts.

**Notification Settings Helper.app** is a native Swift app. It has `LSUIElement` set and no Dock icon. It polls a JSON command file. It has a dedicated Accessibility grant. It can dump the System Settings Accessibility tree, find elements, click, type, and press. The helper has no network listener.

**`scripts/configure-notifications.py`** is a stdlib Python CLI. It reads the live group preference file, reports the current state, backs up both stores, and will apply the target state. The apply step waits for the missing bit mapping.

The source is in `apps/NotificationSettingsHelper`. The preference reference is in `docs/preferences.md`.

## 3. Protocol and data decisions

### preference stores

- The live store is `~/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted.plist`.
- The legacy store is `~/Library/Preferences/com.apple.ncprefs.plist`.
- On macOS 27.2.1, the System Settings UI updated the live store. It did not update the legacy store. Treat the live store as the source of truth.
- The live store has an `apps` array. Each entry has `bundle-id`, `flags`, `auth`, `content_visibility`, `grouping`, and `path`. Some entries also have `push`, `src`, or `universal-app-id`.
- `flags` is a 64-bit bitmask.
- `content_visibility` controls previews. The assumed values are 0 = Default, 1 = Never, 2 = When Unlocked, and 3 = Always. The value 0 is verified for Home.
- `grouping` controls grouping. The assumed values are 0 = Automatic, 1 = By App, and 2 = Off. The value 0 is verified for Home.
- `auth` records the requested authorization options. Bits 16 and 256 appear for critical and time-sensitive support. This is inferred from the Home and Messages values.

### verified and inferred flags

| bit | meaning | sense | evidence |
| --- | --- | --- | --- |
| 0 | hide from Notification Centre | set means hidden | verified by toggling Notification Centre on Home |
| 1 | badge application icon | set means on | inferred from the older layout; not verified on macOS 27 |
| 2 | play sound for notification | set means on | verified by toggling Play sound on Home |
| 4 | show notifications on desktop | set means on | verified by toggling Desktop on Home |
| 12 | hide from lock screen | set means hidden | verified by toggling Lock Screen on Home |
| 26 | critical alerts | set means on | verified by toggling Critical alerts on Home |
| 29 | time-sensitive notifications | set means on | verified by toggling Time Sensitive on Home |
| 34 | summarise notifications | set means off | verified by toggling Summarise notifications on Home |
| unknown | allow notifications | unknown | not mapped |
| unknown | alert style | unknown | Temporary and Persistent were not mapped |

### Home reference state

The Home settings page is the reference state. The screenshot and the Accessibility values agree.

| setting | value |
| --- | --- |
| Allow notifications | on |
| Desktop | off |
| Notification Centre | on |
| Lock Screen | off |
| Alert Style | Persistent |
| Time Sensitive Notifications | on |
| Critical alerts | on |
| Badge application icon | off |
| Play sound for notification | off |
| Show previews | Default |
| Notification grouping | Automatic |
| Summarise notifications | on |

The live entry for Home had `flags = 0x37881140`, `auth = 375`, `content_visibility = 0`, and `grouping = 0` before the control sweep. The legacy entry had `flags = 0x35a81151`. The legacy value did not follow the UI.

### helper protocol

The helper uses two files:

- `/tmp/nc_helper_cmd.json` for a command;
- `/tmp/nc_helper_result.json` for the result;
- `/tmp/nc_helper_status.json` for the current status.

The helper writes the result atomically. The commands are `trust`, `windows`, `dump`, `find`, `press`, `click`, `key`, `type`, `focus`, `setvalue`, `activate`, and `quit`.

`trust` reports `AXIsProcessTrusted()`. If the command has `prompt: true`, it calls `AXIsProcessTrustedWithOptions` with the prompt option. The prompt names `Notification Settings Helper`.

`find` searches by text and role. `press` performs `AXPress`. `click` posts a true `CGEvent` mouse click at native screen coordinates. `type` posts Unicode key events.

The helper is signed with a stable identity. The current machine has the `Aural Code Signing` identity. The build script prefers that identity, then a `NCSettingsHelper Code Signing` identity, then ad-hoc signing.

## 4. Hard-won lessons and revisions

### the legacy plist is not the live store

The first assumption was wrong. On macOS 27.2.1, `com.apple.ncprefs.plist` is a legacy cache. The System Settings UI wrote only `group.com.apple.usernoted.plist`. A write to the legacy file did not change the Settings UI or the effective settings. Do not treat the legacy file as the primary store.

### the live store has a write delay

The live store updates after a delay of about five seconds. A read before the delay shows stale flags. Wait at least five seconds after a UI change. Restart `usernoted` after a direct write, then wait again.

### a terminal-wide Accessibility grant is not acceptable

The user rejected Accessibility for Ghostty and Terminal. The correct scope is a dedicated app. A native app bundle launched by LaunchServices is its own TCC subject. The prompt names the app. Use a stable signature so the grant survives rebuilds.

### a Python helper is not the app

A launcher that `exec`s Python becomes Python for TCC. The grant did not apply to the app. A native Swift binary solved the attribution problem. Keep the helper logic in the app binary.

### the probe app is a weak calibration tool

A custom app can read its own notification settings. Authorization state and the live store made the probe slow and unstable. The System Settings UI for Home is a better calibration source. Read the UI values, toggle one control, wait, and diff the live flags.

### the Accessibility tree re-renders

`AXPress` can work for a SwiftUI checkbox, but the tree re-renders and node paths change. Re-find each control by its label or by its position after every change. Use a true click when `AXPress` does not change the value.

### the first bit sweep was noisy

The first sweep used stale paths and read the store too soon. Use one control at a time. Verify the UI value. Wait for the debounce. Restore the control before the next test.

### the user shares the machine

The user is often using the machine. Announce automation with the three-beat cue and a voice. Stop when the user asks. Do not click while the user is working.

## 5. Decision register

| decision | reason | reopen when |
| --- | --- | --- |
| Use a dedicated helper app for Accessibility | the user rejected a terminal-wide grant | a supported public API replaces the UI automation |
| Use a native Swift helper | a Python child did not receive the app's TCC identity | a stable signed Python app is proven to work |
| Use the usernoted group plist as the live store | the System Settings UI updates it on macOS 27 | a new macOS version changes the store |
| Use a stable signing identity | ad-hoc signing breaks the grant on every build | the project ships a notarised release |
| Use a file-based command protocol | no network listener and simple debugging | a supported XPC interface becomes available |
| Wait for the five-second debounce | the live store is written asynchronously | the delay changes |
| Announce UI automation with sound and voice | the user shares the machine | the user opts out |
| Do not implement apply until the full mapping is known | a partial write can change the wrong settings | the allow and alert-style bits are verified |

## 6. Open items

- Map the allow-notifications bit.
- Map the alert-style bits for Temporary and Persistent.
- Verify the badge bit and the preview and grouping values.
- Determine whether setting the allow bit grants notifications to an app that never requested authorization.
- Implement `--apply`, `--verify`, and `--restore` in `scripts/configure-notifications.py`.
- Add a capability check for time-sensitive and critical alerts.
- Add a backup manifest and a restore test.
- Add a release workflow for the signed helper app.
- Generate the transcript companion for the scaffold plan.
