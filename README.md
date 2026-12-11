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

**Status:** experimental. The preference format is verified on macOS 27.2.1 (build 26B131). The helper app and the preference tool work.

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
- Verified flag bits: 0 (hide from Notification Centre, inverted), 2 (sound), 3 (Temporary alert style), 4 (desktop), 12 (hide from lock screen, inverted), 25 (allow notifications), 26 (critical alerts), 29 (time-sensitive alerts), 34 (summarise off, inverted).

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

## use the preference tool

```sh
python3 scripts/configure-notifications.py --report
python3 scripts/configure-notifications.py --backup
python3 scripts/configure-notifications.py --apply --yes
python3 scripts/configure-notifications.py --verify
python3 scripts/configure-notifications.py --verify --strict
python3 scripts/configure-notifications.py --restore "<backup directory>"
```

`--apply` creates a backup, writes both preference stores, quits System Settings, restarts `usernoted`, and waits for the daemon. Run `--verify` after the apply. `--strict` fails on every store difference. The default reports system-managed and capability-limited differences as warnings.

`--apply` without `--yes` prints the planned changes and does not write.

If the Settings list still shows apps as Off, run the authoritative UI pass:

```sh
python3 scripts/ui-apply.py
```

The UI pass opens every app row and sets the controls. It skips controls that macOS disables. It plays the three-beat cue before it starts and two beeps when it finishes. Plan for about ten minutes.

## known limits

- Some apps expose only Temporary alerts. macOS disables the Alert Style control for them. Google Chrome is one example. The tool cannot make those apps persistent.
- A few system notification agents keep Desktop on in the live cache after a restart. The tool reports them. They are not user-facing app settings.
- An app that never requested notification authorization may show Allow notifications on, but macOS may not deliver notifications until the app requests permission.
- The `flags` encoding can differ for some apps. The verifier compares the known feature bits and ignores unknown bits.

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
