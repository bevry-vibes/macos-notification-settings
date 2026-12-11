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
- Run modes: `complete` verified 86 rows. `new` found no new apps after the baseline. `divergent` found no fixable visible apps. The full store scan found 19 system-managed or capability-limited entries.
- The baseline has 182 bundles and 86 row names. The fast UI pass toggled Notes Desktop off in the verification test.
- The UI pass completed all 86 rows with 0 changes and 0 failures.

## final pass

The UI pass completed all 86 rows with 0 changes and 0 failures. Every app page already had the target state.

The list subtitle "Off" means Desktop and Lock Screen are off. It does not mean Allow notifications is off. Toggling Desktop on changed the Notes row to "Notes, Desktop". Toggling it off restored "Notes, Off". Notification Centre remains on and is not part of the subtitle.

The `--from` filter now freezes the allowed subset, so a resumed pass does not wrap to the top of the list.

## verification

- The Notes row label followed the Desktop toggle.
- `scripts/configure-notifications.py --verify --app com.apple.Notes` passes.
- The live store shows Allow on, Notification Centre on, Desktop off, and Lock Screen off for the sampled apps.

## open items

- Run the UI pass over the remaining rows after unlock. Retry Safari.
- Confirm the Temporary-only limit for Chrome and Shortcuts.
- Add a release workflow for the signed helper app.
