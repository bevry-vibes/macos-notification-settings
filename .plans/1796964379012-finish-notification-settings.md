* Assisted-by: OpenCode · DeepSeek V4.1 Flash <opencode-opencodego-deepseekv41flash@local>
* Companion: [1796964379012-finish-notification-settings.companion.md](1796964379012-finish-notification-settings.companion.md)

# Finish macOS Notification Settings

## goal

Finish the helper app. Map the remaining preference bits. Implement apply, verify, and restore. Add an authoritative UI pass. Verify the result on the machine.

## result

- Allow notifications is bit 25.
- Temporary alert style is bit 3. Persistent is bit 3 clear.
- Desktop is bit 4.
- The legacy `com.apple.ncprefs.plist` is the boot store. `usernoted` reads it at startup. The group plist is the daemon cache.
- The app writes both stores, restarts `usernoted`, verifies the known feature bits, and restores a backup.
- The app includes `scripts/ui-apply.py`, which opens every app row in the Settings list and sets the controls.
- The app includes `scripts/ui_client.py`, the file protocol client for the helper.
- The verifier treats system-managed and capability-limited differences as warnings. `--strict` fails on every difference.
- Chrome and Shortcuts keep Temporary alerts because macOS disables their Alert Style control.

## second pass

The app reopened the Settings list and processed 62 of the 83 rows. The 49 rows from BusyContacts to Revu Smart Flashcards were already in the target state. Safari failed to open. The Mac locked again before Screen Sharing onward.

`scripts/ui-apply.py` now starts `caffeinate -dimsu` to keep the Mac awake. It stops if `CGSSessionScreenIsLocked` is set.

## verification

- `scripts/build-helper.sh` builds and signs the helper.
- `scripts/configure-notifications.py --verify --app com.apple.Notes` passes.
- The helper reports `trusted: true`.
- CI syntax checks pass.

## next

1. Unlock the Mac.
2. Run `caffeinate -dimsu ~/Projects/vibes/automate-apple-shortcuts-automations/.venv/bin/python scripts/ui-apply.py`.
3. Wait for the finish cue. The pass is idempotent.
4. Run `python3 scripts/configure-notifications.py --verify`.

## open items

- Run the UI pass over the remaining rows after unlock. Retry Safari.
- Confirm the Temporary-only limit for Chrome and Shortcuts.
- Add a release workflow for the signed helper app.
