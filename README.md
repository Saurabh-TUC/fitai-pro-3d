# FitAI Pro 3D

Flutter fitness and workout-tracking app with a Three.js-powered interactive 3D exercise stage rendered inside an Android WebView.

## Requirements

- Flutter stable (Dart SDK constraint: >=3.6.0 <4.0.0)
- Android Studio and Android SDK for Android development
- Java 17 for Android release builds

## First-time setup

This repository contains the Flutter app source and CI workflows. The Android platform scaffold is generated during CI rather than committed.

To generate the Android platform files locally (run once from the repository root):

```bash
flutter create --platforms=android --org com.fitai.pro --project-name fitai_pro .
flutter pub get
```

If you regenerate the platform scaffold, keep the Android app label as **FitAI Pro 3D** and ensure the Android manifest includes the INTERNET permission.

## Run and validate locally

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

## Build Android APK locally

After generating the Android platform scaffold:

```bash
flutter build apk --release
```

The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.

## GitHub Actions

- **Flutter CI** runs formatting, static analysis and tests on pushes and pull requests to `main`.
- **Build FitAI Pro Android APK** builds a release APK on pushes to `main` and on manual dispatch.
- Download the `FitAI_Pro_3D_APK` artifact from the successful APK workflow run. Artifacts are retained for 30 days.

## 3D exercise stage

The exercise stage renders its animated 3D scene with Three.js inside Flutter WebView. The current stage loads the Three.js library from a CDN, so an internet connection is required when the stage is opened.

## Current data behaviour

Workout profiles, workout logs, measurements and personal records currently use in-memory demo data. They reset when the app process is restarted; cloud sync and durable local persistence are not configured yet.
