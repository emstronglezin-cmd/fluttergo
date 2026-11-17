/// Single source of truth for the Flutter Go CLI version.
///
/// This value MUST stay in sync with `pubspec.yaml` and is checked by
/// `scripts/verify_installation.ps1` / CI. Release builds are also verified
/// against the git tag (vX.Y.Z) in the release workflow.
const String flutterGoVersion = '0.10.0';
