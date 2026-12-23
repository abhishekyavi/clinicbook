# Run the BrightSmile Dental Care demo app (`dentist-demo` branch)

## Start the  app

From the project directory, run:

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 34381
```

### Run a dentist flavor

Add `-t` with the flavor's entrypoint (default is BrightSmile, `lib/main.dart`):

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 34381 -t lib/main_drsharma.dart   # Sharma Dental Care
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 34381 -t lib/main_drpatel.dart    # Patel Smile Studio
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 34381 -t lib/main_drsunil.dart    # FacioMax Dental Clinic (Dr. Sunil Dutt)
flutter run -d chrome -t lib/main_drsharma.dart
```

On Android, also pass the flavor: `flutter run --flavor drsunil -t lib/main_drsunil.dart`
(flavors: `brightsmile`, `drsharma`, `drpatel`, `drsunil`). See `docs/FLAVORS.md`.

### Backend

The app calls the deployed dev backend
(`https://brightsmile-backend-dev-674105999007.asia-south1.run.app`) by default,
so nothing needs to run locally. Sign-up OTP is `123456`.
To use a local backend (`./gradlew bootRun` in `brightsmile-backend`), add
`--dart-define=API_BASE_URL=http://localhost:8080`.
To run without any backend, add `--dart-define=USE_DEMO_DATA=true`.
See "Connect to the backend" in `README.md`.

## Open in the browser

After Flutter reports that the app is ready, open:

http://localhost:34381

## Flutter terminal commands

- `r` — hot reload
- `R` — hot restart
- `q` — stop the application

## Handling new code pushes

**You don't need to close the codespace.** When new code is pushed, follow these steps:

### If code was pushed from outside the codespace:
1. **Pull the changes:**
   ```bash
   git pull
   ```

2. **Restart based on what changed:**
   - **No build/dependency changes?** → Just restart the app (hot reload or rerun)
   - **Dependencies/pubspec.yaml changed?** → Run `flutter pub get` then restart
   - **Native code changed?** → Clean and rebuild:
     ```bash
     flutter clean && flutter pub get && flutter run -d web-server --web-hostname 0.0.0.0 --web-port 34381
     ```

### If code is pushed from inside the codespace:
Just push your code and keep developing. No restart needed unless you modified something that requires recompilation.

### Restart strategies:

| Change Type | Action |
|---|---|
| Dart code only | Hot reload (`r` in terminal) or hot restart (`R`) |
| Assets/dependencies | `flutter pub get` then restart app |
| Native code | `flutter clean && flutter pub get && flutter run` |
