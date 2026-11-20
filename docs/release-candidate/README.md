# Release candidate preparation

## Runtime logs

The app writes structured messages to the Dart/Flutter runtime log under the `JasaDekat.*` logger names. Flutter framework errors, uncaught platform errors, uncaught asynchronous errors, app startup, and booking save outcomes are recorded with stack traces where available. Do not include passwords, tokens, or private user content in log messages.

On Android, view logs while running the app with:

```powershell
adb logcat
```

Filter for `JasaDekat` in Android Studio Logcat or your terminal. Release logs are runtime diagnostics; collecting and uploading crash reports requires a separately configured crash reporting service.

## APK

Build with the repository Flutter SDK:

```powershell
..\..\flutter\bin\flutter.bat build apk --release
```

Expected output: `build\app\outputs\flutter-apk\app-release.apk`.

The current Android release build uses the debug signing key and the example application ID `com.example.jasa_dekat`. Treat this APK as a locally installable review artifact only. Before Play Store distribution, configure a permanent unique application ID and protected upload key, verify target SDK and Play Console requirements, and build a signed Android App Bundle. Never commit the upload key or its passwords.

## GitHub issues

Ten reviewed issue drafts (five observed bugs and five feature requests) are in `github-issues.json`. After authenticating GitHub CLI with an account that can write to `Crabby15/k-kof`, run:

```powershell
.\scripts\create_github_issues.ps1
```

The script creates the labels and issues in the configured repository. It is safe to inspect/edit the drafts before running. GitHub CLI authentication is required; this environment currently has no authenticated GitHub session.
