## What
Migrates the package to the standalone `cupertino_ui` and `material_ui` packages
that replace the SDK's Cupertino/Material libraries in Flutter 3.50.

## Why
On Flutter 3.50 the CN widgets only read the old SDK Cupertino theme, so they ignored
the app's theme and fell back to the device appearance. After this change they follow the
app's `cupertino_ui` theme (brightness and tint).

## How
- Ran `dart fix --apply --code=migrate_design_widgets` on lib/, test/ and example/ (mechanical)
- Added `cupertino_ui` and `material_ui` dependencies; raised the Flutter/SDK minimums
- No public API changes intended

## Testing
- flutter analyze: clean
- flutter test: passing
- Ran the example app on iOS (simulator/device); dark/light switching now works

## Notes
- Requires Flutter 3.50+, which may need a major version bump or a separate branch.