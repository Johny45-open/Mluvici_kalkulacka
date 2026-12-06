# Plan: Auto-import JSON result refactoring

## Problem
`_checkAutoImportAtStartup()` swallows `FileSystemException` via `debugPrint` only, and folder selection announces "folder set" before import result. Hash may be written without clear user feedback. Imported config can disable TTS before success announcement.

## Minimal changes

### `lib/auto_import.dart`
Add:
```dart
enum AutoImportStatus { success, fileNotFound, invalidJson, invalidConfiguration, permissionDenied, cancelled, unchanged, failure }
class AutoImportOutcome { final AutoImportStatus status; final String? details; const ... }
```
Wrap read errors: map `FileSystemException` (code/permission) and `PlatformException` to appropriate status; `jsonDecode` failure -> invalidJson.

### `lib/calculator_screen.dart`
- `_chooseAutoImportFolder`: after setting folder, run `_checkAutoImportAtStartup(force: true)` and announce single final result; do not separately announce folder-set success that masks failure. Keep folder-set message only on true completion.
- `_checkAutoImportAtStartup`: handle each status:
  - unchanged: return silently.
  - fileNotFound/permissionDenied/invalidJson/invalidConfiguration: announce via `announceEvent` (error) + `_showAccessibleSnackBar` with details; keep original config; do not write hash.
  - cancelled: announce cancelled; keep original; no hash.
  - success: persist hash after `_applyContract`; announce success. Ensure announcement happens before TTS-disabling runtime apply (pass callback or announce prior to applying global settings).
  - failure: announce generic failure with details.
- Only call `prefs.setString('autoImportLastHash', ...)` after successful persist+apply.

### TTS ordering
Modify `_applyContract` to invoke an optional `VoidCallback onBeforeRuntimeApply` after persist succeeds and before `_applyGlobalSettingsToRuntime`, so success can be announced while old TTS settings still active. Fallback to system reader channel otherwise.

### Android SAF
`MainActivity.kt` already searches only direct children (no recursion). Keep; optionally map permission errors. No change needed except error codes maybe.

### Tests (`test/auto_import_test.dart`)
Add cases for statuses above and hash-not-written-on-failure.

## Risks
- Over-announcing: ensure one final channel.
- Backward compat: keep v1/v2/v3 contract support unchanged.<|end|><|start|>start=bash<|channel|>analysis <|constrain|>xml<|message|><rfl:parameter name="command">
mkdir -p .kilo/plans