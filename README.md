# ClassMeet

A study app for students, built with Flutter (Android first). It runs on
built-in sample data; there is no server yet.

## Run

```sh
flutter pub get
flutter run -d <device>
```

Open one screen, on sample, empty or failing data:

```sh
flutter run -d <device> --dart-define=INITIAL_ROUTE=/study --dart-define=FAKE_SCENARIO=default|empty|error
```

`FAKE_LATENCY_MS` (default 300) sets how long the sample data takes to load.
In Git Bash, prefix a route argument with `MSYS_NO_PATHCONV=1`, or the shell
turns `/study` into a Windows path. Debug builds have a `/dev` page that lists
every screen and the widget galleries.

## Check

| What | Command |
|---|---|
| Analyze | `flutter analyze` |
| Format | `dart format --output=none --set-exit-if-changed lib test test_render tool` |
| Tests | `flutter test` |
| Every screen on a device | `flutter test integration_test -d <device>` |
| Assets | `dart run tool/check_assets.dart` |

Golden images are kept per OS, in `test/goldens/windows/` and
`test/goldens/linux/`, because the two render text slightly differently.
Regenerate them on each OS with `flutter test --update-goldens test/goldens`.

Illustrations are stored as lossless WebP at 3× their size in the app.
Convert an exported PNG with `python tool/png_to_webp.py <file.png>`.

The app icon and launch screen come from the icon logo in
`assets/branding/logo_icon.png` (not bundled into the app). After changing it,
run `python tool/brand_icons.py`, then `dart run flutter_launcher_icons` and
`dart run flutter_native_splash:create` (settings in
`flutter_launcher_icons.yaml` and `flutter_native_splash.yaml`). Check the
diff: drop a launcher-icons change to `ios/Runner.xcodeproj/project.pbxproj`
(it rewrites the wrong setting) and the splash tool's whole-file rewrite of
`ios/Runner/Info.plist`.

## Release build

1. Create an upload keystore, once. Keep it and its passwords outside the
   repository, with a backup: a lost upload key has to be reset through
   Google Play support.

   ```sh
   keytool -genkeypair -v -keystore <folder>/upload-keystore.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Create `android/key.properties`, which git ignores:

   ```properties
   storeFile=<absolute path to upload-keystore.jks>
   storePassword=<store password>
   keyAlias=upload
   keyPassword=<key password>
   ```

   Without this file, release builds are signed with the debug key. They
   install for testing, but Google Play does not accept them.

3. Build the app bundle for Google Play:

   ```sh
   flutter build appbundle --obfuscate --split-debug-info=build/app/outputs/symbols
   ```

   Keep a copy of `build/app/outputs/symbols/` for every version you
   release. Obfuscated crash reports can only be read with these files:
   `flutter symbolize -i <stack trace file> -d build/app/outputs/symbols/app.android-arm64.symbols`.

4. For APKs to install directly, one per processor type:
   `flutter build apk --release --split-per-abi`.

The application id is still `com.example.classmeet`. Google Play rejects
`com.example` ids, so it has to change before the first upload.
