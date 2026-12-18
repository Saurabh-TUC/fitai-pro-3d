# FitAI Pro 3D

Flutter fitness and workout-tracking app with a Three.js-powered interactive 3D exercise stage rendered inside WebView.

## Requirements
- Flutter stable (Dart SDK constraint: >=3.6.0 <4.0.0)
- Android Studio / Android SDK for local Android builds

## Run locally
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Build Android APK
```bash
flutter build apk --release
```
The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.

## GitHub Actions
- **Flutter CI** runs formatting, static analysis and tests on pushes and pull requests to `main`.
- **Build FitAI Pro Android APK** builds a release APK on pushes to `main` and on manual dispatch. Download the `FitAI_Pro_3D_APK` artifact from the workflow run.

## 3D stage
The exercise stage uses Three.js in a Flutter WebView. An internet connection is required to load the Three.js library from its CDN.
