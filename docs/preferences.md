# Notification preferences

This document is the reference for the macOS notification preference format. It records only the facts that the project verified. Mark each new claim as verified, inferred, or unverified.

## stores

| store | path | role |
| --- | --- | --- |
| live | `~/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted.plist` | the System Settings UI writes here on macOS 27.2.1 |
| legacy | `~/Library/Preferences/com.apple.ncprefs.plist` | an older cache; the UI did not update it in the tests |

The live store is the source of truth on macOS 27.2.1. A direct write needs a restart of `usernoted` and a wait of about five seconds.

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
| 4 | show notifications on desktop | set means on | verified |
| 12 | hide from lock screen | set means hidden | verified |
| 26 | critical alerts | set means on | verified |
| 29 | time-sensitive notifications | set means on | verified |
| 34 | summarise notifications | set means off | verified |
| unknown | allow notifications | unknown | unverified |
| unknown | alert style | unknown | unverified |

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
