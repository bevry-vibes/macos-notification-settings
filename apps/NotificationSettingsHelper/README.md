# Notification Settings Helper

`Notification Settings Helper.app` is a small Swift app that reads and drives the macOS System Settings interface. macOS grants Accessibility to this app alone. Do not grant Accessibility to a terminal or to Ghostty.

## build and install

```sh
scripts/build-helper.sh
scripts/install-helper.sh
```

The build uses SwiftPM and writes `build/Notification Settings Helper.app`. The install copies the app to `~/Applications`, registers it with LaunchServices, and opens it.

## permission

The app asks for Accessibility through the shared `macos-tcc` package. Enable `Notification Settings Helper` in Privacy & Security → Accessibility. Relaunch the app after the grant. The app is signed with a stable identity so a rebuild does not invalidate the grant.

The prompt and the Accessibility row name the app, not the terminal.

## protocol

The app polls `/tmp/nc_helper_cmd.json`. It writes `/tmp/nc_helper_result.json` and updates `/tmp/nc_helper_status.json`.

Example:

```sh
printf '%s' '{"cmd":"trust"}' > /tmp/nc_helper_cmd.json
cat /tmp/nc_helper_result.json
```

## commands

| command | fields | result |
| --- | --- | --- |
| `trust` | `prompt` | `trusted` |
| `windows` | `pid` | window titles and frames |
| `dump` | `max_depth`, `max_nodes` | the Accessibility tree |
| `find` | `text`, `role`, `max_depth`, `max_nodes` | matching nodes |
| `press` | `path` | `ok` |
| `click` | `x`, `y`, `double` | `ok` |
| `key` | `code`, `down`, `flags` | `ok` |
| `type` | `text` | `ok` |
| `focus` | `path` | `ok` |
| `setvalue` | `path`, `value` | `ok` |
| `activate` | none | `ok` |
| `quit` | none | `ok` |

A `path` is an array of child indexes from the application element. Use `find` to get a current path. Do not cache a path across a render.

## safety

The helper moves the pointer and posts key events. Before UI automation, play the three-beat cue and announce the action. Finish with two beeps. Do not operate the machine while the user is using it.
