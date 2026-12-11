# macOS Notification Settings

Set every macOS app to the same notification behaviour from one command:

- allow notifications;
- show notifications only in Notification Centre;
- use persistent alerts;
- disable badges and sounds;
- use the default preview setting;
- group notifications automatically;
- summarise notifications;
- enable time-sensitive and critical alerts when the app supports them.

**Status:** experimental. The preference format is verified on macOS 27.2.1 (build 26B131). The helper app works. The batch configurator is incomplete.

## why this exists

macOS has no public command-line interface or supported API to set another app's notification preferences. System Settings is the only official interface. The settings live in a `usernoted` group preference file. Apple does not document the format.

This project uses two pieces:

1. **Notification Settings Helper** — a small Swift app that reads and drives System Settings with Accessibility. macOS grants Accessibility to this app alone, not to the terminal.
2. **`scripts/configure-notifications.py`** — a stdlib Python tool that reads the live preference file, reports the current state, and will apply the target state.

## what is verified

- The live store is `~/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted.plist`.
- `~/Library/Preferences/com.apple.ncprefs.plist` is a legacy cache. The System Settings UI did not update it in the tests.
- The System Settings UI writes to the group store after a delay of about five seconds.
- The helper app can read the Settings UI and click controls. A true `CGEvent` click works for SwiftUI controls. `AXPress` works for some AppKit controls.
- Verified flag bits: 0 (hide from Notification Centre, inverted), 2 (sound), 4 (desktop), 12 (hide from lock screen, inverted), 26 (critical alerts), 29 (time-sensitive alerts), 34 (summarise off, inverted).

Read [DESIGN.md](DESIGN.md) for the full table, the evidence, and the open items. Read [docs/preferences.md](docs/preferences.md) for the preference reference.

## build the helper

```sh
scripts/build-helper.sh
scripts/install-helper.sh
```

The helper uses the Command Line Tools SDK because the Xcode macOS SDK on this machine has no Swift modules. The build script finds a working SDK and falls back to the default SDK.

Sign the helper with a stable identity when one exists. The script prefers `Aural Code Signing`, then the `NCSettingsHelper Code Signing` identity, then ad-hoc signing. A stable identity keeps the Accessibility grant valid across rebuilds.

## use the helper

The helper polls `/tmp/nc_helper_cmd.json` and writes `/tmp/nc_helper_result.json`. It supports these commands:

| command | purpose |
| --- | --- |
| `trust` | report Accessibility trust; set `prompt` to request it |
| `windows` | list System Settings windows |
| `dump` | dump the Accessibility tree |
| `find` | find nodes by text or role |
| `press` | perform `AXPress` on a node path |
| `click` | post a true mouse click |
| `key` | post a key event |
| `type` | type text |
| `focus` | focus a node |
| `setvalue` | set an Accessibility value |
| `activate` | activate System Settings |
| `quit` | stop the helper |

See [apps/NotificationSettingsHelper/README.md](apps/NotificationSettingsHelper/README.md) for the protocol.

## report the current preferences

```sh
python3 scripts/configure-notifications.py --report
python3 scripts/configure-notifications.py --backup
```

`--apply` is not implemented until the allow-notifications and alert-style bits are mapped.

## safety

The helper moves the pointer and clicks. Before any UI automation, play the three-beat cue and announce the action with a voice. Finish with two beeps. Do not run automation while the user is using the machine.

```sh
afplay /System/Library/Sounds/Glass.aiff && sleep 1 \
  && afplay /System/Library/Sounds/Glass.aiff && sleep 1 \
  && afplay /System/Library/Sounds/Glass.aiff
# ... automation ...
afplay /System/Library/Sounds/Glass.aiff && afplay /System/Library/Sounds/Ping.aiff
```

The [say-voice](https://github.com/bevry-vibes/say-voice) tool speaks the action with an installed Siri voice.

## license

<!-- LICENSE/ -->

## License

Unless stated otherwise all works are:

- Copyright &copy; [Benjamin Lupton](https://balupton.com)

and licensed under:

- [Reciprocal Public License 1.5](http://spdx.org/licenses/RPL-1.5.html)

<!-- /LICENSE -->
