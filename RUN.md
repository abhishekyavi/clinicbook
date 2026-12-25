# Run the Sharma Dental Care app (`dentist-demo` branch)

## Start the app

From the project directory, run one of the two commands below. Both run the
Dr. Sharma flavor (`-t lib/main_drsharma.dart`) on port `8082`; they differ
only in which backend the app talks to.

### Run in dev mode (deployed dev backend)

Uses the dev backend on Cloud Run, so nothing needs to run locally.
Sign-up OTP is `123456`.

```bash
git pull
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8082 \
  -t lib/main_drsharma.dart \
  --dart-define=API_BASE_URL=https://brightsmile-backend-dev-674105999007.asia-south1.run.app
```

### Run without dev mode (local backend)

Start the backend first (`./gradlew bootRun` in `brightsmile-backend`), then:

```bash
git pull
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8082 \
  -t lib/main_drsharma.dart \
  --dart-define=API_BASE_URL=http://localhost:8080
```

To run with no backend at all, replace the `API_BASE_URL` line with
`--dart-define=USE_DEMO_DATA=true`. See "Connect to the backend" in `README.md`.

### Other dentist flavors

Swap the `-t` entrypoint in either command above:

| Entrypoint | Clinic |
|---|---|
| `lib/main_drsharma.dart` | Sharma Dental Care (default in this guide) |
| `lib/main.dart` | BrightSmile Dental Care |
| `lib/main_drpatel.dart` | Patel Smile Studio |
| `lib/main_drsunil.dart` | FacioMax Dental Clinic (Dr. Sunil Dutt) |

Android needs a matching `--flavor` as well; see `docs/FLAVORS.md`.

## Open in the browser

After Flutter reports that the app is ready, open:

http://localhost:8082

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
   - **Native code changed?** → Clean and rebuild, then start the app again
     with the command from "Start the app":
     ```bash
     flutter clean && flutter pub get
     ```

### If code is pushed from inside the codespace:
Just push your code and keep developing. No restart needed unless you modified something that requires recompilation.

### Restart strategies:

| Change Type | Action |
|---|---|
| Dart code only | Hot reload (`r` in terminal) or hot restart (`R`) |
| Assets/dependencies | `flutter pub get` then restart app |
| Native code | `flutter clean && flutter pub get`, then the "Start the app" command |
