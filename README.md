# BrightSmile Dental Care (dentist demo)

> **This is the `dentist-demo` branch.** It is a separate, long-lived version
> of the app for a single dentist's practice and is **never merged into
> `main`**. The multi-doctor CareWell Clinic version lives on `main`.

A polished Flutter demo a dentist can show patients: learn about the
practice, create an account, pick a dental service, book a visit and get a
confirmation. **Demo only:** the dentist, practice, patients, prices,
address and bookings are all fictional, nothing is sent to a server, and all
data is lost when the app restarts.

## Screens

| Welcome | Create account | Home | Services |
| --- | --- | --- | --- |
| ![Welcome](docs/screenshots/1_welcome.png) | ![Create account](docs/screenshots/2_create_account.png) | ![Home](docs/screenshots/3_home.png) | ![Services](docs/screenshots/3b_home_services.png) |

| Dentist profile | Service detail | Book appointment | Confirmation |
| --- | --- | --- | --- |
| ![Dentist profile](docs/screenshots/4_dentist_profile.png) | ![Service detail](docs/screenshots/5_service_detail.png) | ![Booking](docs/screenshots/6_booking.png) | ![Confirmation](docs/screenshots/7_confirmation.png) |

| My Bookings: upcoming | My Bookings: past | My Bookings: empty | Booking details |
| --- | --- | --- | --- |
| ![Upcoming](docs/screenshots/9_my_bookings_upcoming.png) | ![Past](docs/screenshots/10_my_bookings_past.png) | ![Empty](docs/screenshots/8_my_bookings_empty.png) | ![Booking details](docs/screenshots/11_booking_detail.png) |

1. **Welcome** — BrightSmile branding with a tooth logo, "Gentle, modern
   dental care", *Book a Visit* (opens Create Account) and *I already have
   an account* (opens Sign In).
2. **Create Account** — name, phone, email, date of birth, gender and
   password, with inline validation, a simulated 1-second sign-up and a
   **Fill demo data** shortcut. **Sign In** asks only for the phone number:
   after the OTP, the profile already registered at this clinic is restored
   and the app goes straight to Home. A number with no account here is sent
   to Create Account with the phone pre-filled (no second OTP).
3. **Home** — greeting, a *Meet your dentist* card with the next free slot,
   an upcoming appointment card after booking, a demo-only emergency banner,
   and 10 dental services with search and category chips (General,
   Cosmetic, Orthodontics, Surgery, Kids). Tapping the avatar in the header
   opens the account menu with **Log out**, which returns to Welcome; sign
   back in with the same phone number and a fresh OTP.
4. **Dentist profile** — Dr. Ananya Kulkarni's experience, rating,
   qualifications, languages, clinic hours, smile gallery and patient
   testimonials.
5. **Service detail** — what the treatment involves, duration, indicative
   price range, "what to expect" steps, FAQs and *Book this service*.
6. **Book appointment** — chosen service (with *Change*), first visit or
   follow-up, a 14-day date strip (Sundays closed), Morning / Afternoon /
   Evening slots (some already booked), an optional "Describe your concern"
   field and a sticky *Confirm Booking* bar showing service, date and time.
7. **Confirmation** — animated check, booking ID (e.g. `BS-2481`), a ticket
   with service, dentist, date, time, duration, price, patient and address,
   a *Before your visit* tips card, and demo-only *Add to Calendar* /
   *Get Directions*, plus *View My Bookings*.
8. **My Bookings** — opened from the calendar button in the Home header (it
   shows a badge with the number of upcoming visits), *View all* on the
   upcoming card, or the confirmation screen. **Upcoming** and **Past** tabs
   list each booking's service, date, time, duration, price, booking ID,
   visit type and status. The next visit is highlighted ("Next visit • In 2
   days"). Two fictional completed visits are added at sign-up so the Past
   tab isn't empty.
9. **Booking details** — the full ticket with booking ID. Upcoming visits
   can be cancelled (the slot is freed) or rescheduled (the old booking is
   cancelled only after the new one is confirmed).

## Dentist flavors

One codebase builds a separately branded patient app for each dentist. Each
flavor has its own clinic name, tagline, address, hours, dentist profile,
testimonials, booking ID prefix and colors. Services are shared unless a
flavor lists its own (FacioMax shows only Dr. Sunil's procedures, each booked
as a ₹500 consultation with no treatment prices). Slots are shared.
See [docs/FLAVORS.md](docs/FLAVORS.md) for the Android Gradle setup and the
"add a new dentist" checklist.

Run the Dr. Sharma flavor in the browser (see [RUN.md](RUN.md) for dev mode
vs. local backend):

```bash
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8082 \
  -t lib/main_drsharma.dart \
  --dart-define=API_BASE_URL=https://brightsmile-backend-dev-674105999007.asia-south1.run.app
```

Other flavors: swap `-t` for `lib/main.dart` (BrightSmile),
`lib/main_drpatel.dart` (Patel Smile Studio) or `lib/main_drsunil.dart`
(FacioMax Dental Clinic, Dr. Sunil Dutt).

| Flavor | Welcome | Home | Dentist profile | Confirmation |
| --- | --- | --- | --- | --- |
| BrightSmile Dental Care<br>`lib/main.dart` | ![Welcome](docs/screenshots/flavor_brightsmile_welcome.png) | ![Home](docs/screenshots/flavor_brightsmile_home.png) | ![Dentist profile](docs/screenshots/flavor_brightsmile_profile.png) | ![Confirmation](docs/screenshots/flavor_brightsmile_confirmation.png) |
| Sharma Dental Care<br>`lib/main_drsharma.dart` | ![Welcome](docs/screenshots/flavor_dr_sharma_welcome.png) | ![Home](docs/screenshots/flavor_dr_sharma_home.png) | ![Dentist profile](docs/screenshots/flavor_dr_sharma_profile.png) | ![Confirmation](docs/screenshots/flavor_dr_sharma_confirmation.png) |
| Patel Smile Studio<br>`lib/main_drpatel.dart` | ![Welcome](docs/screenshots/flavor_dr_patel_welcome.png) | ![Home](docs/screenshots/flavor_dr_patel_home.png) | ![Dentist profile](docs/screenshots/flavor_dr_patel_profile.png) | ![Confirmation](docs/screenshots/flavor_dr_patel_confirmation.png) |
| FacioMax Dental Clinic<br>`lib/main_drsunil.dart` | ![Welcome](docs/screenshots/flavor_faciomax_welcome.png) | ![Home](docs/screenshots/flavor_faciomax_home.png) | ![Dentist profile](docs/screenshots/flavor_faciomax_profile.png) | ![Confirmation](docs/screenshots/flavor_faciomax_confirmation.png) |

## 1-minute demo script

1. Tap **Book a Visit**.
2. Tap **Fill demo data**, then **Create Account**.
3. Tap **View profile** on the dentist card to show credentials and
   reviews, then go back.
4. Tap the **Cosmetic** chip, then **Teeth Whitening** to show the details.
5. Tap **Book this service**, then pick a date and a free time slot.
6. Tap **Confirm Booking** to show the ticket and visit tips.
7. Tap **View My Bookings** to see all your visits, including past ones.
   Open a booking to show its details, cancel or reschedule.

## What differs from the CareWell version on `main`

- One fictional dentist instead of eight doctors; `Doctor` now holds
  credentials, qualifications and languages instead of a specialty and fee.
- New `DentalService` model and service catalogue; `Appointment` now stores
  the service, visit type and concern.
- New screens: dentist profile, service detail, My Bookings and booking
  details. The doctor detail page became a booking page.
- Bookings have a status (Confirmed, Completed, Cancelled) and can be
  cancelled or rescheduled.
- Booking IDs use `BS-####`; the price comes from the chosen service.
- Calm blue dental palette, a custom-drawn tooth logo, emergency banner,
  smile gallery, testimonials and pre-visit tips.
- Reused unchanged: account form, `ClinicStore` slot rules, DST-safe date
  logic, injectable clock, slot chips, transitions and the test approach.

## Project structure

- `lib/main.dart` — app entry point; owns the in-memory `ClinicStore`
- `lib/screens/` — `WelcomeScreen`, `CreateAccountScreen`, `HomeScreen`,
  `DentistProfileScreen`, `ServiceDetailScreen`, `BookingScreen`,
  `ConfirmationScreen`, `MyBookingsScreen`, `BookingDetailScreen`
- `lib/models/` — `Patient`, `Doctor`, `DentalService` and `Appointment`
- `lib/data/demo_data.dart` — the fictional dentist, practice, services,
  slots, tips, seeded past visits and demo values
- `lib/state/clinic_store.dart` — registered patient, bookings and slot rules
- `lib/theme/app_theme.dart` — colors, spacing and the Material 3 theme
- `lib/widgets/` — service card, booking card, booking ticket, tooth icon,
  slot chip, date tile, buttons
- `assets/fonts/` — Poppins (SIL Open Font License, see `OFL.txt`)
- `test/widget_test.dart` — widget tests for the full flow and layouts

Requires Flutter 3.47 or newer: the app uses the `material_ui` package,
which replaces the deprecated `package:flutter/material.dart` import.

## Connect to the backend

The app reads and writes real data through the Java backend
([`abhishekyavi/brightsmile-backend`](https://github.com/abhishekyavi/brightsmile-backend)).
By default it calls the deployed dev backend on Cloud Run:
`https://brightsmile-backend-dev-674105999007.asia-south1.run.app`.

1. Run the app (see "Run in the browser" below).
2. **Book a Visit** → **Fill demo data** → **Create Account**, then enter OTP `123456`
   (the dev backend accepts it; no SMS is sent).

To use a backend running on your machine instead, start it (`./gradlew bootRun` in the
backend repo) and run the app with `--dart-define=API_BASE_URL=http://localhost:8080`
(see "Run without dev mode" below).

Each flavor's `tenantId` is its clinic slug on the backend, so it only sees its own clinic:

| Entrypoint | Slug | Booking codes |
|---|---|---|
| `lib/main.dart` | `brightsmile` | `BS-####` |
| `lib/main_drsharma.dart` | `dr-sharma` | `SD-####` |
| `lib/main_drpatel.dart` | `dr-patel` | `PS-####` |
| `lib/main_drsunil.dart` | `faciomax` | `FM-####` |

Build-time options (`lib/config/api_config.dart`):

| Flag | Default | Use |
|---|---|---|
| `--dart-define=API_BASE_URL=...` | `https://brightsmile-backend-dev-674105999007.asia-south1.run.app` | Another backend address |
| `--dart-define=USE_DEMO_DATA=true` | off | No backend: in-memory demo data, no OTP |

When pointing `API_BASE_URL` at a local backend, `localhost` means "this device". Chrome on
your computer reaches the backend directly. On a real Android phone over USB, run
`adb reverse tcp:8080 tcp:8080` once so the phone's `localhost:8080` reaches your computer.
The Android emulator cannot use `localhost` for your computer; run it with
`--dart-define=API_BASE_URL=http://10.0.2.2:8080`. Debug builds allow plain `http://`
(`android/app/src/debug/AndroidManifest.xml`); release builds must use an `https://` backend
(the default already is).

The profile, dentist photo, testimonials and gallery still come from the flavor's branding;
bookings, slots and patient details come from the backend.

## Check and test

```bash
flutter analyze
flutter test
flutter build web
```

## Run in the browser

Both commands run the Dr. Sharma flavor on port `8082`; open
http://localhost:8082 once Flutter reports the app is being served.

### Run in dev mode (deployed dev backend)

```bash
git checkout dentist-demo
git pull
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8082 \
  -t lib/main_drsharma.dart \
  --dart-define=API_BASE_URL=https://brightsmile-backend-dev-674105999007.asia-south1.run.app
```

### Run without dev mode (local backend)

Start the backend first (`./gradlew bootRun` in `brightsmile-backend`), then:

```bash
git checkout dentist-demo
git pull
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8082 \
  -t lib/main_drsharma.dart \
  --dart-define=API_BASE_URL=http://localhost:8080
```

For the best demo, open Chrome DevTools' device toolbar and choose a phone
size such as 390×844. On wider screens the content stays centered at phone
width.

## Run on Android

`android/` has one product flavor per dentist, so pass the flavor and its entrypoint.
With a phone on USB (uses the deployed dev backend by default):

```bash
flutter run --flavor drsunil -t lib/main_drsunil.dart
```

APK per dentist (all four install side by side; pass `--dart-define=API_BASE_URL=...` to
target a different backend):

```bash
flutter build apk --flavor brightsmile -t lib/main.dart
flutter build apk --flavor drsharma    -t lib/main_drsharma.dart
flutter build apk --flavor drpatel     -t lib/main_drpatel.dart
flutter build apk --flavor drsunil     -t lib/main_drsunil.dart
```

The APKs are in `build/app/outputs/flutter-apk/app-<flavor>-release.apk`. See
[docs/FLAVORS.md](docs/FLAVORS.md) for app IDs, icons and signing.
