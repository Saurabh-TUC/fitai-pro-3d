# FitAI Pro 3D — Android APK Builder Package

Includes the complete Flutter source code, Realistic 3D Human Athlete stage, and 4 switchable demo profiles (Aarav Verma, Priya Nair, Rohan Deshmukh, Meera Kulkarni).

## Option 1: Build `.apk` in the Cloud via GitHub Actions (No PC / Android Studio Needed)
1. Create a new repository on GitHub (e.g., `fitai-pro-3d`).
2. Extract this ZIP and upload all files (including the `.github/workflows/build-apk.yml` folder) to the repository.
3. Open the **Actions** tab on GitHub -> click **Build FitAI Pro Android APK** (or wait ~3 minutes for the automatic run on push).
4. Scroll to **Artifacts** and download **`FitAI_Pro_3D_v2_APK`** directly onto your Android phone.
5. Unzip and tap `FitAI_Pro_3D_v2.apk` to install (enable *Install unknown apps* when prompted).

## Option 2: Build `.apk` Locally on a Computer
```bash
flutter create --platforms=android --org com.fitai.pro --project-name fitai_pro .
flutter pub get
flutter build apk --release
```
The compiled APK will be saved at `build/app/outputs/flutter-apk/app-release.apk`.
