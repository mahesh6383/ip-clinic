# IP Clinic

IP Clinic is a local-first Flutter app for helping early-stage innovators prepare structured IP research reports. The Android app keeps idea data on the device; its optional local model is downloaded by the app to the user's phone after the user confirms the download size.

## Develop in GitHub Codespaces

The repository includes a Codespaces development container with Flutter, Java 17, and Android command-line tools. This keeps the Flutter and Android SDKs, Gradle downloads, and build output off your Mac.

1. On GitHub, open this repository and choose **Code → Codespaces → Create codespace on the branch** you want to work on.
2. Wait for the container to finish its first setup. The first start downloads the development toolchain and Android SDK packages, so it needs a reliable connection and several gigabytes of cloud workspace storage.
3. In the Codespaces terminal, run:

   ```sh
   flutter doctor -v
   flutter pub get
   flutter analyze
   flutter test
   ```

4. Commit and push your branch as usual. GitHub Actions runs the EgressGate boundary check, analysis, tests, and Android arm64 release build on pushes to `main` and pull requests targeting `main`.
5. For a phone check, open the successful Actions run and download its `ip-clinic-android-apk` artifact. Install that APK on the Nothing Phone. Codespaces does not provide USB access to the phone or a hardware accelerated Android emulator, so model loading and other device behavior still need this physical-device check.

The Codespace is a development machine, not an IP Clinic backend. Do not put user ideas, API keys, signing keys, or model files in the Codespace. The app's local-first privacy behavior and on-device model download remain unchanged.

### Keep Codespaces usage under control

On GitHub Free personal accounts, the current included allowance is 120 core-hours and 15 GB-month of Codespaces storage. A two-core machine uses two core-hours per running hour. Stop a Codespace when you pause work; delete it when you no longer need its saved workspace. Stopping it saves compute, but the saved workspace continues to count toward storage.

## Local development

Local Flutter development remains available when disk space allows. Follow the [official Flutter installation guide](https://docs.flutter.dev/get-started/install) and use Java 17 for Android builds. The CI workflow is the source for the current automated checks and release APK build.

## Project guidance

Read `AGENTS.md` for product scope, privacy rules, development phases, and release requirements. Read `PROGRESS.md` for current work and open issues.
