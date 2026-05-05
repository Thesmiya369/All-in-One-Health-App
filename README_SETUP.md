# Flutter Setup (All-in-One Health App)

Flutter is not installed in this environment, so the platform folders (android/ios) were not generated here.

## Quick Start (after installing Flutter)
1. Open a terminal and go to `flutter_app/`.
2. Run:
   flutter create .
3. Reapply the Flutter code from this folder (the `lib/` and `pubspec.yaml` already exist here). If Flutter asks to overwrite, choose **Yes**.
4. Fetch dependencies:
   flutter pub get
5. Run on a device or emulator:
   flutter run

## Notes
- This project uses Riverpod + GoRouter + Hive + Health + Flutter Blue Plus.
- For iOS HealthKit and Android Health Connect/Google Fit, you will need to add native permissions in the generated platform folders.
- Notifications are wired with `flutter_local_notifications`.
