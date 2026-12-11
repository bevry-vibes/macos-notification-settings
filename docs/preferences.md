# Notification preferences

This document is the reference for the macOS notification preference format. It records only the facts that the project verified. Mark each new claim as verified, inferred, or unverified.

## stores

| store | path | role |
| --- | --- | --- |
| live | `~/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted.plist` | the daemon cache; the Settings UI writes here |
| legacy | `~/Library/Preferences/com.apple.ncprefs.plist` | the boot source; `usernoted` reads it at startup |

On macOS 27.2.1, `usernoted` reads the legacy store at startup and rewrites the live store. Write both stores and restart `usernoted`. A direct write to the live store alone does not change the Settings UI.

## entry keys

| key | type | meaning |
| --- | --- | --- |
| `bundle-id` | string | the application identifier |
| `path` | string | the application path |
| `flags` | integer | a 64-bit bitmask for the toggles |
| `auth` | integer | the requested authorization options |
| `content_visibility` | integer | the preview setting |
| `grouping` | integer | the grouping setting |
| `src` | array | code-signing requirements, when present |
| `push` | dictionary | push settings, when present |
| `universal-app-id` | string | a shared application identifier, when present |

## flags

| bit | meaning | sense | status |
| --- | --- | --- | --- |
| 0 | hide from Notification Centre | set means hidden | verified |
| 1 | badge application icon | set means on | inferred |
| 2 | play sound for notification | set means on | verified |
| 3 | Temporary alert style | set means Temporary; clear means Persistent | verified |
| 4 | show notifications on desktop | set means on | verified for Home and Notes |
| 12 | hide from lock screen | set means hidden | verified |
| 25 | allow notifications | set means on | verified |
| 26 | critical alerts | set means on | verified |
| 29 | time-sensitive notifications | set means on | verified |
| 34 | summarise notifications | set means off | verified |

The bit layout can differ for some apps. The verifier compares only the known feature bits and ignores unknown bits.

## write sequence

1. Back up both stores.
2. Quit System Settings.
3. Write both stores.
4. Restart `usernoted` and wait for the daemon.
5. Run the UI pass for the visible app list.

Run `scripts/ui-apply.py` for the authoritative UI pass. It opens every app row and skips controls that macOS disables.

## capability limits

Some apps expose only Temporary alerts. macOS disables the Alert Style control for them. Google Chrome is one example. The tool cannot make those apps persistent. The rest of the target state applies.

## previews

| value | meaning | status |
| --- | --- | --- |
| 0 | Default | verified for Home |
| 1 | Never | inferred |
| 2 | When Unlocked | inferred |
| 3 | Always | inferred |

## grouping

| value | meaning | status |
| --- | --- | --- |
| 0 | Automatic | verified for Home |
| 1 | By App | inferred |
| 2 | Off | inferred |

## inspect the live store

```sh
python3 - <<'PY'
import plistlib, os
path = os.path.expanduser('~/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted.plist')
data = plistlib.load(open(path, 'rb'))
for app in data['apps']:
    if app.get('bundle-id') == 'com.apple.Home':
        print(app)
PY
```

Do not use `defaults write group.com.apple.usernoted` from a terminal. That writes a different domain under `~/Library/Preferences`. Use `plistlib` or `PlistBuddy` with the full path.

## related documents

- [DESIGN.md](../DESIGN.md) for the architecture and the decision register.
- [apps/NotificationSettingsHelper/README.md](../apps/NotificationSettingsHelper/README.md) for the UI helper protocol.
