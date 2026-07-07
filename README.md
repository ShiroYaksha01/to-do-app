# to_do_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


## How to run and export the app
  This is a Flutter project. Here is how you can run the app directly on your physical Android phone for development,
  and how to build/export the final APK.

  ### Phase 1: Prepare your Android Phone

  Before you can run or install the app:

  1. Enable Developer Options: Go to your phone's Settings -> About Phone -> Tap Build Number 7 times until you see a
  message saying "You are now a developer!".
  1. Enable USB Debugging: Go to Settings -> System -> Developer Options and turn on USB Debugging.

  ### Option A: Run directly on your phone (Recommended for development)

  This allows you to test code changes instantly with Flutter's Hot Reload.

  1. Connect your phone to your computer using a USB cable (allow USB debugging access on your phone screen if
  prompted).
  1. Open your terminal in the root directory:  C:\ITC_I4\Semester 2\Mobile_App_Dev\to_do_app .
  2. Check if your phone is recognized:
    flutter devices

  3. Run the app on your connected phone:
    flutter run


  ### Option B: Build and export the APK file

  To generate a standalone  .apk  file that you can share and install on any Android phone:

  1. Open your terminal in the root directory and run:
    flutter build apk --release
    Tip: To make the file size smaller for a specific device architecture, you can use  flutter build apk --split-
  per-abi  instead.
  1. Once the build finishes successfully, your APK will be generated at:
      • app-release.apk (inside the  build/app/outputs/flutter-apk/  directory).
  2. Install on Phone:
      • Transfer the  app-release.apk  file to your phone (via USB, email, Google Drive, etc.).
      • Locate the file on your phone using a file manager app and tap it to install.
      • Note: You may need to grant permission to "Install unknown apps" from your browser or file manager.