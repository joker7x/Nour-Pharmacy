/// The build this code is. Kept in one place so the launch record the phone
/// sends says which build it came from - a diagnostic that cannot name its own
/// build is a number nobody can trust after the next install.
///
/// `build_tag_test` reads `pubspec.yaml` and fails when the two drift apart,
/// so this is never a number typed by hand that quietly goes stale.
const String buildTag = '0.9.67+2127';
