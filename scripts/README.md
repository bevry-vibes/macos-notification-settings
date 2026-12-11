# scripts

| script | purpose |
| --- | --- |
| `build-helper.sh` | build and sign `Notification Settings Helper.app` into `build/` |
| `install-helper.sh` | build, install to `~/Applications`, register, and open the helper |
| `configure-notifications.py` | report, apply, verify, and restore the notification state |
| `run.py` | run complete, new, or divergent modes |
| `ui_client.py` | send commands to the running Notification Settings Helper |
| `ui-apply.py` | open every app in the Settings list and set the target controls |

## safety

The helper moves the pointer and posts key events. Before UI automation, play the three-beat cue and announce the action. Finish with two beeps. Do not operate the machine while the user is using it.

`configure-notifications.py --apply --yes` writes both stores. `--verify` checks the target. `--strict` fails on every difference.

`ui-apply.py` is the authoritative pass. Run it while System Settings is on the Notifications pane and the helper is trusted. It opens each app row and sets the controls. It skips controls that macOS disables.

The UI pass needs PyObjC for the screen-lock check. Use the GUI automation venv or install `pyobjc-framework-Quartz`. It starts `caffeinate -dimsu` to keep the Mac awake, and it stops if the screen locks.
