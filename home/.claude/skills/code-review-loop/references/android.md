# Android and Kotlin checklist

Load during lenses 1 and 3 for an Android app. The OWASP MASVS is the wider frame; these are the usual finds.

## Contents
- Manifest and components
- Network and TLS
- Secrets in the APK
- WebView
- Intents and deep links
- Storage, data and logs
- Self-update and downloads
- Release build
- App and server compatibility
- Play requirements

## Manifest and components

- components with `android:exported="true"` and no permission
- `android:debuggable`, `allowBackup` or data extraction rules that expose private data
- dangerous permissions requested but unused (least privilege)
- `FileProvider` paths that share too much (`<root-path>`, `<external-path path=".">`)

## Network and TLS

- `usesCleartextTraffic` and the network security config
- custom `TrustManager`s or `HostnameVerifier`s that accept everything
- pinning that's broken, or missing where it matters

## Secrets in the APK

API keys in `strings.xml`, `BuildConfig`, `local.properties` or a committed `google-services.json`. Anything in an APK can be pulled out, so treat those keys as public and check they're restricted (a Maps key locked to the package name and signing certificate; Firebase or Supabase rules that don't trust the client). A signing keystore or its passwords in the repo is critical.

## WebView

`setJavaScriptEnabled` combined with `addJavascriptInterface`, file or content access turned on, untrusted URLs loaded.

## Intents and deep links

Mutable `PendingIntent`s, intents forwarded from untrusted input (intent redirection), deep links that skip validation.

## Storage, data and logs

- tokens or personal data in plain `SharedPreferences` or DataStore, or on external storage
- `Log` calls with sensitive data that survive release builds
- raw SQL built from strings in Room or SQLite
- Room with `fallbackToDestructiveMigration()`: a schema bump silently wipes user data. Check each version step has a migration, the schemas are exported, and a migration test exists

## Self-update and downloads

If the app downloads and installs its own updates, plugins or other code:
- HTTPS only
- the APK's signing certificate checked against the installed app's (or a pinned hash) before install
- no downgrade: refuse a version older than the installed one
- the update URL and metadata can't be redirected by untrusted input

## Release build

R8/minify turned off; debug-only code, flags or endpoints reachable in release.

## App and server compatibility

Old app versions stay installed for months. If the app reads JSON or calls endpoints the project also serves, check that the server keeps the fields and endpoints old versions use, and that the app tolerates fields it doesn't know.

## Play requirements

`targetSdk` behind Google Play's current requirement. Look up the deadline: it moves every year, and Play blocks updates once an app is past it.
