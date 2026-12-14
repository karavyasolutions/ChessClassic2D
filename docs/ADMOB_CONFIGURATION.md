# Release configuration (signing + AdMob)

Debug builds always use Google's sample AdMob app ID and test ad units, so
real ads are never requested while developing.

## Android release files (not committed, see `android/.gitignore`)

`android/admob.properties`
```properties
admob.appId=ca-app-pub-7687233197856980~5823059234
```

`android/key.properties`
```properties
storeFile=upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```
`storeFile` is resolved relative to `android/`, so the keystore lives at
`android/upload-keystore.jks` (the path the `keytool` command creates).

The release ad unit IDs (banner, interstitial, rewarded) are defaults in
`lib/core/services/ads_service.dart`; a `--dart-define=ADMOB_ANDROID_*_ID=...`
overrides them.

## Build
```sh
flutter build appbundle --release   # Play Store upload (.aab)
flutter build apk --release         # local test APK
```
- A release build fails if `admob.properties` is missing.
- An `.aab` build fails if `key.properties` is missing, so a bundle can never be
  signed with the debug key. APK / `flutter run --release` fall back to debug
  signing until the keystore exists.

## iOS
No production iOS AdMob IDs yet: set `ADMOB_IOS_APP_ID` in the Release Xcode
settings and pass `--dart-define=ADMOB_IOS_{BANNER,INTERSTITIAL,REWARDED}_ID`.
Without them iOS release builds make no ad requests.
