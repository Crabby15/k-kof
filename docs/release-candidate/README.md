# Release candidate

## Runtime logs

The app writes structured events to the Dart/Flutter developer log under the
`JasaDekat` tag. Startup, Flutter framework errors, uncaught platform and
asynchronous errors, app foreground/background lifecycle changes, service
loads, booking reads, and booking save outcomes are recorded. Logs deliberately
exclude passwords, tokens, and user supplied booking content.

To inspect logs while the app runs:

```sh
flutter logs
```

Or use Android logcat:

```sh
adb logcat -s flutter
```

## Android APK

Build a release APK from the repository root:

```sh
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. The current Android
Gradle configuration signs release builds with the debug key. This APK is for
review/testing and must be signed with the production release key before public
distribution.

## GitHub issue backlog

Ten reviewed backlog drafts (five bugs and five feature requests) are in
[`github-issues.json`](github-issues.json). After authenticating GitHub CLI for
the repository account, create them with:

```powershell
./scripts/create_github_issues.ps1
```

The script targets `Crabby15/k-kof` and creates the needed labels. Check for
duplicates before rerunning because GitHub does not deduplicate issue creation.
