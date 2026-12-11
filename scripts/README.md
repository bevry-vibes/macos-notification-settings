# scripts

| script | purpose |
| --- | --- |
| `build-helper.sh` | build and sign `Notification Settings Helper.app` into `build/` |
| `install-helper.sh` | build, install to `~/Applications`, register, and open the helper |
| `configure-notifications.py` | report the live notification state or back up both stores |

## safety

The helper moves the pointer and posts key events. Before UI automation, play the three-beat cue and announce the action. Finish with two beeps. Do not operate the machine while the user is using it.

`configure-notifications.py --apply` is not implemented. The allow-notifications and alert-style bits are still unknown.
