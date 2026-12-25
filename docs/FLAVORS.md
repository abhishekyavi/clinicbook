# Per-dentist flavors

One codebase builds a separately branded patient app for each dentist. Each
flavor has:

- a `DentistBranding` entry in `lib/config/brandings.dart`: tenant ID, clinic
  name and short name, tagline, address, opening hours, booking ID prefix,
  the dentist's profile (`Doctor`), patient testimonials and brand colors,
- a Dart entrypoint in `lib/` that passes that branding to `ClinicApp`,
- (Android) a Gradle product flavor with its own `applicationId`, app name
  and launcher icon.

Dental services, time slots, the smile gallery, visit tips, FAQs, past
visits and the demo patient are shared by every flavor
(`lib/data/demo_data.dart`).

| Flavor     | Entrypoint               | Branding                       | Booking IDs | Android `applicationId`   |
| ---------- | ------------------------ | ------------------------------ | ----------- | ------------------------- |
| `brightsmile` | `lib/main.dart`        | `DentistBrandings.brightSmile` | `BS-1234`   | `com.clinicbook.brightsmile` |
| `drsharma` | `lib/main_drsharma.dart` | `DentistBrandings.drSharma`    | `SD-1234`   | `com.clinicbook.drsharma` |
| `drpatel`  | `lib/main_drpatel.dart`  | `DentistBrandings.drPatel`     | `PS-1234`   | `com.clinicbook.drpatel`  |
| `drsunil`  | `lib/main_drsunil.dart`  | `DentistBrandings.faciomax`    | `FM-1234`   | `com.clinicbook.drsunil`  |

Optional per-flavor fields:

- `services`: the flavor's own treatment list (defaults to the shared
  `dentalServices`). Codes must match the clinic's services on the backend.
  FacioMax uses `faciomaxServices` (`lib/data/faciomax_services.dart`).
- `DentalService.consultationOnly`: the price is a consultation fee, so cards
  show "Consultation ₹500" instead of "From ₹…" and no treatment price.
- `logoAsset`: a wide logo shown on the welcome screen instead of the tooth
  mark and clinic name.
- `Doctor.photoAsset`: the dentist's photo instead of initials.
- `Doctor.rating`, `reviewCount`, `patientsTreated`: leave null for a real
  clinic until you have real numbers; they are then hidden. Empty
  `testimonials` hides "What patients say".

Assets live under `assets/brands/<flavor>/` and are listed in `pubspec.yaml`.

## How branding reaches the UI

- `ClinicApp(branding: ...)` builds the theme with
  `AppTheme.fromBranding(branding)`, uses `branding.clinicName` as the app
  title, and creates `ClinicStore` with `branding.dentist` and
  `branding.bookingIdPrefix`.
- `BrandingScope` (`lib/config/branding_scope.dart`) exposes the branding to
  the widget tree. Screens read the clinic name, tagline, address, hours,
  dentist, testimonials and `heroGradient` from `BrandingScope.of(context)`.
  Outside a scope it falls back to `DentistBrandings.brightSmile`.
- Brand colors in widgets come from `Theme.of(context).colorScheme`:
  `primary` = `primaryColor`, `secondary` = `accentColor`,
  `primaryContainer` = `mintColor`. Neutral colors (text, border,
  background, surface, success, star, disabled, aqua) stay in `AppColors`.
- `web/index.html`'s `<title>` is static ("BrightSmile Dental Care"); the
  title shown at runtime comes from `MaterialApp.title`.

## Run a flavor (Dart only — works today, including on web)

`-t` selects the branding. The standard web command runs Dr. Sharma on port
`8082` against the deployed dev backend (see `RUN.md` for the local-backend
variant):

```bash
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8082 \
  -t lib/main_drsharma.dart \
  --dart-define=API_BASE_URL=https://brightsmile-backend-dev-674105999007.asia-south1.run.app
```

| Entrypoint | Clinic |
|---|---|
| `lib/main_drsharma.dart` | Sharma Dental Care |
| `lib/main.dart` | BrightSmile Dental Care (default) |
| `lib/main_drpatel.dart` | Patel Smile Studio |
| `lib/main_drsunil.dart` | FacioMax Dental Clinic |

`flutter build web -t <entrypoint>` builds the same flavor for deployment.
On Android, also pass the matching `--flavor` (below).

## Android product flavors

`android/` has one Gradle product flavor per dentist
(`android/app/build.gradle.kts`, dimension `"dentist"`):

| Flavor        | `applicationId`              | App name on the phone |
| ------------- | ---------------------------- | --------------------- |
| `brightsmile` | `com.clinicbook.brightsmile` | BrightSmile Dental    |
| `drsharma`    | `com.clinicbook.drsharma`    | Sharma Dental Care    |
| `drpatel`     | `com.clinicbook.drpatel`     | Patel Smile Studio    |
| `drsunil`     | `com.clinicbook.drsunil`     | FacioMax              |

Each flavor sets `resValue("string", "app_name", ...)`, which
`android/app/src/main/AndroidManifest.xml` uses as `android:label`. Each has
its own launcher icon in `android/app/src/<flavor>/res/mipmap-*/ic_launcher.png`
(Gradle merges `src/<flavor>/res` over `src/main/res`). Because the
applicationIds differ, all four apps install side by side on one phone.

The main manifest declares the `INTERNET` permission so release APKs can
reach the backend (debug builds get it from `src/debug` anyway).

### Run and build Android flavors

Always pass both `--flavor` and the matching `-t` entrypoint. The app
defaults to the deployed dev backend
(`https://brightsmile-backend-dev-674105999007.asia-south1.run.app`); add
`--dart-define=API_BASE_URL=...` to target another one:

```bash
# Debug run on a USB phone against the deployed dev backend
flutter run --flavor drsunil -t lib/main_drsunil.dart

# Debug run on a USB phone against the backend on your laptop
adb reverse tcp:8080 tcp:8080
flutter run --flavor drsunil -t lib/main_drsunil.dart --dart-define=API_BASE_URL=http://localhost:8080

# APKs against the deployed dev backend
flutter build apk --flavor brightsmile -t lib/main.dart
flutter build apk --flavor drsharma    -t lib/main_drsharma.dart
flutter build apk --flavor drpatel     -t lib/main_drpatel.dart
flutter build apk --flavor drsunil     -t lib/main_drsunil.dart
# -> build/app/outputs/flutter-apk/app-<flavor>-release.apk

# Play Store
flutter build appbundle --flavor drsunil -t lib/main_drsunil.dart
```

- Android builds need `--flavor`; plain `flutter run` on Android fails
  ("specify a flavor"). Web (`-d chrome`) needs no flavor.
- A wrong `--flavor`/`-t` pair builds one dentist's branding under another's
  app name and ID, so keep them matched.
- Without `API_BASE_URL` the app calls the deployed dev backend. To use a
  local backend, pass `--dart-define=API_BASE_URL=http://localhost:8080`; on a
  phone that only works with `adb reverse` over USB. The Android emulator uses
  `--dart-define=API_BASE_URL=http://10.0.2.2:8080`.
- Release builds are signed with the debug key (fine for sideloading test
  APKs). Add your own keystore in `android/key.properties` before uploading
  to the Play Store; keystores are git-ignored.

## Checklist: add a new dentist

Example: Dr. Rao (dentist), tenant ID `dr-rao`, flavor `drrao`.

1. **Branding** — add a `DentistBranding` to `lib/config/brandings.dart`
   (`tenantId`, `clinicName`, `clinicShortName`, `tagline`, `address`,
   `clinicHours`, a unique `bookingIdPrefix`, the `dentist` profile,
   `testimonials` that name that dentist, and `primaryColor`,
   `primaryDarkColor`, `primaryLightColor`, `accentColor`, `mintColor`)
   and add it to `DentistBrandings.all`. If the dentist offers their own
   treatments, set `services` (see FacioMax), and add `logoAsset` /
   `Doctor.photoAsset` with the files under `assets/brands/<flavor>/`.
2. **Entrypoint** — create `lib/main_drrao.dart`:

   ```dart
   import 'package:material_ui/material_ui.dart';

   import 'config/brandings.dart';
   import 'main.dart';

   void main() {
     runApp(const ClinicApp(branding: DentistBrandings.drRao));
   }
   ```

3. **Gradle flavor** — add a `create("drrao")` entry under `productFlavors`
   in `android/app/build.gradle.kts` with
   `applicationId = "com.clinicbook.drrao"` and
   `resValue("string", "app_name", "<Clinic name>")`.
4. **Icons** — add launcher icons under
   `android/app/src/drrao/res/mipmap-*/ic_launcher.png`.
5. **Check** — `flutter run -t lib/main_drrao.dart`, then
   `flutter analyze` and `flutter test`. The `Branding` group in
   `test/widget_test.dart` runs for every entry in `DentistBrandings.all`,
   so the new dentist is tested automatically.
