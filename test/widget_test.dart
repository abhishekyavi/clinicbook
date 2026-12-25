import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/config/brandings.dart';
import 'package:hello_world/config/dentist_branding.dart';
import 'package:hello_world/data/demo_clinic_backend.dart';
import 'package:hello_world/data/demo_data.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/models/dental_service.dart';
import 'package:hello_world/widgets/service_card.dart';
import 'package:hello_world/widgets/slot_chip.dart';
import 'package:material_ui/material_ui.dart';

// Saturday, so tomorrow (Sunday) is closed and the first bookable day is Monday.
final _now = DateTime(2026, 12, 12, 10);
final _monday = DateTime(2026, 12, 14);
const _phone = Size(390, 844);

Future<void> _pumpApp(
  WidgetTester tester, {
  Size size = _phone,
  DentistBranding branding = DentistBrandings.brightSmile,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ClinicApp(
      branding: branding,
      clock: () => _now,
      backend: DemoClinicBackend(
        dentist: branding.dentist,
        bookingIdPrefix: branding.bookingIdPrefix,
        services: branding.services,
        clock: () => _now,
      ),
    ),
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openCreateAccount(WidgetTester tester) =>
    _tap(tester, find.text('Book a Visit'));

Future<void> _createDemoAccount(WidgetTester tester) async {
  await _openCreateAccount(tester);
  await _tap(tester, find.text('Fill demo data'));
  await _tap(tester, find.text('Create Account'));
}

Finder _serviceCard(DentalService service) =>
    find.widgetWithText(ServiceCard, service.name);

/// Home → service detail → booking page for [service].
Future<void> _openBooking(WidgetTester tester, DentalService service) async {
  await _tap(tester, _serviceCard(service));
  await _tap(tester, find.text('Book this service'));
}

String _slotLabel(TimeOfDay slot) {
  final hour = slot.hourOfPeriod == 0 ? 12 : slot.hourOfPeriod;
  final minute = slot.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${slot.period == DayPeriod.am ? 'AM' : 'PM'}';
}

Iterable<TimeOfDay> get _allSlots => slotGroups.expand((group) => group.slots);

SlotChip _chip(WidgetTester tester, TimeOfDay slot) =>
    tester.widget(find.widgetWithText(SlotChip, _slotLabel(slot)));

ElevatedButton _confirmButton(WidgetTester tester) =>
    tester.widget(find.widgetWithText(ElevatedButton, 'Confirm Booking'));

DentalService _service(String name) =>
    dentalServices.firstWhere((service) => service.name == name);

/// Books [service] at [slot], on the date tile labelled [day] if given.
Future<void> _book(
  WidgetTester tester,
  DentalService service,
  TimeOfDay slot, {
  String? day,
}) async {
  await _openBooking(tester, service);
  if (day != null) {
    await _tap(tester, find.text(day));
  }
  await _tap(tester, find.text(_slotLabel(slot)));
  await _tap(tester, find.text('Confirm Booking'));
}

Future<void> _openMyBookings(WidgetTester tester) =>
    _tap(tester, find.byTooltip('My Bookings'));

void main() {
  final cleaning = _service('Teeth Cleaning');
  final fillings = _service('Fillings');
  final bookedSlot =
      _allSlots.firstWhere((slot) => isDemoSlotBooked(_monday, slot));
  final freeSlot =
      _allSlots.firstWhere((slot) => !isDemoSlotBooked(_monday, slot));

  group('Create account', () {
    testWidgets('shows errors when the form is empty', (tester) async {
      await _pumpApp(tester);
      await _openCreateAccount(tester);

      await _tap(tester, find.text('Create Account'));

      expect(find.text('Please enter your full name'), findsOneWidget);
      expect(find.text('Please enter your phone number'), findsOneWidget);
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please select your date of birth'), findsOneWidget);
      expect(find.text('Please select a gender'), findsOneWidget);
      expect(find.text('Please create a password'), findsOneWidget);

      await _tap(tester, find.text('Fill demo data'));
      expect(find.textContaining('Please '), findsNothing);
    });

    testWidgets('rejects invalid phone, email and password', (tester) async {
      await _pumpApp(tester);
      await _openCreateAccount(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'),
        '12ab',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'rohan@example..com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'short',
      );
      await _tap(tester, find.text('Create Account'));

      expect(find.text('Enter a valid phone number'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(
        find.text('Use at least 8 characters, including a number'),
        findsOneWidget,
      );
    });

    testWidgets('fill demo data, then create the account', (tester) async {
      await _pumpApp(tester);
      await _openCreateAccount(tester);

      await _tap(tester, find.text('Fill demo data'));

      expect(find.text(demoPatientName), findsOneWidget);
      expect(find.text(demoPatientPhone), findsOneWidget);
      expect(find.text(demoPatientEmail), findsOneWidget);
      expect(find.text('15 Jun 1990'), findsOneWidget);

      final button = find.text('Create Account');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Good morning,'), findsOneWidget);
      expect(find.text('Rohan'), findsOneWidget);
      expect(find.text('Meet your dentist'), findsOneWidget);
      expect(
          find.text(DentistBrandings.brightSmile.dentist.name), findsOneWidget);
    });

    testWidgets('log out returns to welcome and allows signing back in',
        (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      expect(find.text('Rohan'), findsOneWidget);

      await _tap(tester, find.byTooltip('Account'));
      expect(find.text(demoPatientPhone), findsOneWidget);
      await _tap(tester, find.text('Log out'));

      // Confirmation dialog: cancelling keeps the patient signed in.
      expect(find.text('Log out?'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(find.text('Rohan'), findsOneWidget);

      await _tap(tester, find.byTooltip('Account'));
      await _tap(tester, find.text('Log out'));
      await _tap(tester, find.widgetWithText(FilledButton, 'Log out'));

      expect(find.text('Book a Visit'), findsOneWidget);
      expect(find.text('I already have an account'), findsOneWidget);
      expect(find.text('Rohan'), findsNothing);

      // Returning patient: phone number only, no sign-up form.
      await _tap(tester, find.text('I already have an account'));
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Full name'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'),
        demoPatientPhone,
      );
      await _tap(tester, find.text('Sign in'));
      expect(find.text('Rohan'), findsOneWidget);
      expect(find.text('Meet your dentist'), findsOneWidget);
    });

    testWidgets('delete account confirms, removes profile and returns to welcome',
        (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      expect(find.text('Rohan'), findsOneWidget);

      await _tap(tester, find.byTooltip('Account'));
      await _tap(tester, find.text('Delete account'));
      expect(find.text('Delete account?'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(find.text('Rohan'), findsOneWidget);

      await _tap(tester, find.byTooltip('Account'));
      await _tap(tester, find.text('Delete account'));
      await _tap(tester, find.widgetWithText(FilledButton, 'Delete account'));

      expect(find.text('Book a Visit'), findsOneWidget);
      expect(find.text('Your account has been deleted.'), findsOneWidget);
      expect(find.text('Rohan'), findsNothing);
    });

    testWidgets('sign in with an unknown number goes to the sign-up form',
        (tester) async {
      await _pumpApp(tester);
      await _tap(tester, find.text('I already have an account'));

      await _tap(tester, find.text('Sign in'));
      expect(find.text('Please enter your phone number'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'),
        '+91 90000 00000',
      );
      await _tap(tester, find.text('Sign in'));

      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('+91 90000 00000'), findsOneWidget);
      expect(find.textContaining('No account found'), findsOneWidget);
    });
  });

  group('Home', () {
    testWidgets('filters services by category and search', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      expect(find.text('${dentalServices.length} found'), findsOneWidget);

      await _tap(tester, find.text('Cosmetic'));
      expect(find.text('2 found'), findsOneWidget);
      expect(_serviceCard(_service('Teeth Whitening')), findsOneWidget);
      expect(_serviceCard(_service('Crowns & Bridges')), findsOneWidget);
      expect(_serviceCard(cleaning), findsNothing);

      await _tap(tester, find.text('Kids'));
      expect(find.text('1 found'), findsOneWidget);
      expect(_serviceCard(_service("Kids' Dentistry")), findsOneWidget);

      await _tap(tester, find.text('All'));
      await tester.enterText(find.byType(TextField), 'root');
      await tester.pumpAndSettle();
      expect(find.text('1 found'), findsOneWidget);
      expect(_serviceCard(_service('Root Canal Treatment')), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No treatments found'), findsOneWidget);
    });

    testWidgets('dentist profile and emergency banner', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);

      await _tap(tester, find.text('Call'));
      expect(
        find.text('Calling is not available in this demo.'),
        findsOneWidget,
      );

      await _tap(tester, find.text('View profile'));
      expect(find.text(DentistBrandings.brightSmile.dentist.credentials),
          findsOneWidget);
      expect(find.text('Qualifications'), findsOneWidget);
      expect(
          find.text(DentistBrandings.brightSmile.dentist.qualifications.first),
          findsOneWidget);
      expect(find.text('Smile gallery'), findsOneWidget);
      expect(find.text('What patients say'), findsOneWidget);

      await _tap(tester, find.widgetWithText(ElevatedButton, 'Book a Visit'));
      expect(find.text('Book appointment'), findsOneWidget);
      expect(find.text(dentalServices.first.name), findsOneWidget);
    });
  });

  group('Service detail', () {
    testWidgets('shows details and books the service', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _tap(tester, _serviceCard(cleaning));

      expect(find.text(cleaning.name), findsOneWidget);
      expect(find.text(cleaning.durationLabel), findsOneWidget);
      expect(find.text(cleaning.priceRange), findsOneWidget);
      expect(find.text(cleaning.steps.first), findsOneWidget);

      final faq = cleaning.faqs.first;
      await _tap(tester, find.text(faq.question));
      expect(find.text(faq.answer), findsOneWidget);

      await _tap(tester, find.text('Book this service'));
      expect(find.text('Book appointment'), findsOneWidget);
      expect(find.text(cleaning.name), findsOneWidget);
    });
  });

  group('Booking', () {
    testWidgets('booked slots and closed days cannot be selected',
        (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _openBooking(tester, cleaning);

      expect(_chip(tester, bookedSlot).booked, isTrue);
      await _tap(tester, find.text(_slotLabel(bookedSlot)));
      expect(_chip(tester, bookedSlot).selected, isFalse);
      expect(_confirmButton(tester).onPressed, isNull);

      final semantics = tester.ensureSemantics();
      expect(
        tester
            .getSemantics(find.widgetWithText(SlotChip, _slotLabel(freeSlot))),
        matchesSemantics(
          label: _slotLabel(freeSlot),
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();

      await _tap(tester, find.text(_slotLabel(freeSlot)));
      expect(_chip(tester, freeSlot).selected, isTrue);
      expect(_confirmButton(tester).onPressed, isNotNull);

      // Sunday is closed: tapping it keeps Monday and the chosen slot.
      await _tap(tester, find.text('Closed'));
      expect(
        find.text('Mon, 14 Dec 2026 • ${_slotLabel(freeSlot)}'),
        findsOneWidget,
      );
    });

    testWidgets('change the service before booking', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _openBooking(tester, cleaning);

      await _tap(tester, find.text('Change'));
      expect(find.text('Choose a service'), findsOneWidget);
      await _tap(tester, find.widgetWithText(ListTile, fillings.name));

      expect(find.text('Choose a service'), findsNothing);
      expect(find.text(fillings.name), findsOneWidget);
      expect(find.text(cleaning.name), findsNothing);
    });

    testWidgets('book a service and see the confirmation', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _openBooking(tester, cleaning);

      await _tap(tester, find.text('Follow-up'));
      await _tap(tester, find.text(_slotLabel(freeSlot)));
      await tester.enterText(find.byType(TextField), 'Sensitivity on cold');
      await _tap(tester, find.text('Confirm Booking'));

      expect(find.text('Appointment Confirmed!'), findsOneWidget);
      expect(find.textContaining(RegExp(r'BS-\d{4}')), findsOneWidget);
      expect(find.text(cleaning.name), findsOneWidget);
      expect(
          find.text(DentistBrandings.brightSmile.dentist.name), findsOneWidget);
      expect(find.text(DentistBrandings.brightSmile.dentist.credentials),
          findsOneWidget);
      expect(find.text('Mon, 14 Dec 2026'), findsOneWidget);
      expect(find.text(_slotLabel(freeSlot)), findsOneWidget);
      expect(find.text('45 min'), findsOneWidget);
      expect(find.text('₹1,200'), findsOneWidget);
      expect(find.text(demoPatientName), findsOneWidget);
      expect(find.text('Follow-up'), findsOneWidget);
      expect(find.text(DentistBrandings.brightSmile.address), findsOneWidget);
      expect(find.text('Sensitivity on cold'), findsOneWidget);
      expect(find.text('Before your visit'), findsOneWidget);
      expect(find.text(beforeVisitTips.first), findsOneWidget);

      await _tap(tester, find.text('Add to Calendar'));
      expect(
        find.text('Add to Calendar is not available in this demo.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Back to Home'));
      expect(find.text('Upcoming appointment'), findsOneWidget);

      // The single dentist's slot is now taken, whichever service is chosen.
      await _openBooking(tester, fillings);
      expect(_chip(tester, freeSlot).booked, isTrue);
    });
  });

  group('My Bookings', () {
    final tuesday = DateTime(2026, 12, 15);
    final tuesdaySlot =
        _allSlots.firstWhere((slot) => !isDemoSlotBooked(tuesday, slot));

    testWidgets('empty upcoming list and seeded past visits', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _openMyBookings(tester);

      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('Upcoming (0)'), findsOneWidget);
      expect(find.text('No upcoming visits'), findsOneWidget);

      await _tap(tester, find.text('Past (2)'));
      expect(find.text('BS-1187'), findsOneWidget);
      expect(find.text('BS-1042'), findsOneWidget);
      expect(find.text('Completed'), findsNWidgets(2));
      // Most recent first.
      expect(
        tester.getTopLeft(find.text('BS-1187')).dy,
        lessThan(tester.getTopLeft(find.text('BS-1042')).dy),
      );

      await _tap(tester, find.text('BS-1042'));
      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('Routine check-up'), findsOneWidget);
      expect(find.textContaining('Visit completed'), findsOneWidget);
      expect(find.text('Cancel booking'), findsNothing);
    });

    testWidgets('lists bookings soonest first with a badge count',
        (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);

      await _book(tester, fillings, tuesdaySlot, day: '15');
      await _tap(tester, find.text('Back to Home'));
      await _book(tester, cleaning, freeSlot);
      await _tap(tester, find.text('Back to Home'));

      expect(
        find.descendant(
          of: find.byTooltip('My Bookings'),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );

      await _openMyBookings(tester);
      expect(find.text('Upcoming (2)'), findsOneWidget);
      expect(find.text('Past (2)'), findsOneWidget);
      expect(find.text('Next visit • In 2 days'), findsOneWidget);
      expect(find.text('Mon, 14 Dec 2026'), findsOneWidget);
      expect(find.text('Tue, 15 Dec 2026'), findsOneWidget);
      expect(find.text(_slotLabel(freeSlot)), findsWidgets);
      expect(
        tester.getTopLeft(find.text(cleaning.name)).dy,
        lessThan(tester.getTopLeft(find.text(fillings.name)).dy),
      );
    });

    testWidgets('booking detail, then cancel frees the slot', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _book(tester, cleaning, freeSlot);
      await _tap(tester, find.text('View My Bookings'));
      expect(find.text('My Bookings'), findsOneWidget);

      await _tap(tester, find.text(cleaning.name));
      expect(find.text('Booking details'), findsOneWidget);
      expect(
          find.text(DentistBrandings.brightSmile.dentist.name), findsOneWidget);
      expect(find.text('Mon, 14 Dec 2026'), findsOneWidget);
      expect(find.text(_slotLabel(freeSlot)), findsOneWidget);
      expect(find.text('₹1,200'), findsOneWidget);
      expect(find.text('Booking ID'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^BS-\d{4}$')), findsOneWidget);
      expect(find.text('Before your visit'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);

      await _tap(tester, find.text('Cancel booking'));
      expect(find.text('Cancel this booking?'), findsOneWidget);
      await _tap(tester, find.text('Yes, cancel'));
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Cancel booking'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Upcoming (0)'), findsOneWidget);
      expect(find.text('Past (3)'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Upcoming appointment'), findsNothing);

      await _openBooking(tester, fillings);
      expect(_chip(tester, freeSlot).booked, isFalse);
    });

    testWidgets('reschedule moves the booking to a new slot', (tester) async {
      await _pumpApp(tester);
      await _createDemoAccount(tester);
      await _book(tester, cleaning, freeSlot);
      await _tap(tester, find.text('View My Bookings'));
      await _tap(tester, find.text(cleaning.name));

      await _tap(tester, find.text('Reschedule'));
      expect(find.text('Reschedule'), findsOneWidget);
      await _tap(tester, find.text('15'));
      await _tap(tester, find.text(_slotLabel(tuesdaySlot)));
      await _tap(tester, find.text('Confirm Booking'));
      expect(find.text('Appointment Confirmed!'), findsOneWidget);

      await _tap(tester, find.text('View My Bookings'));
      expect(find.text('Upcoming (1)'), findsOneWidget);
      expect(find.text('Tue, 15 Dec 2026'), findsOneWidget);
      expect(find.text('Past (3)'), findsOneWidget);
    });
  });

  group('Branding', () {
    for (final branding in DentistBrandings.all) {
      testWidgets('${branding.tenantId} flows through the whole app',
          (tester) async {
        await _pumpApp(tester, branding: branding);

        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.title, branding.clinicName);
        final scheme = app.theme!.colorScheme;
        expect(scheme.primary, branding.primaryColor);
        expect(scheme.secondary, branding.accentColor);
        expect(scheme.primaryContainer, branding.mintColor);

        if (branding.logoAsset case final logo?) {
          expect(find.image(AssetImage(logo)), findsOneWidget);
        } else {
          expect(find.text(branding.clinicName), findsOneWidget);
          expect(find.text(branding.tagline), findsOneWidget);
        }

        await _createDemoAccount(tester);
        expect(find.text(branding.dentist.name), findsOneWidget);

        await _tap(tester, find.text('View profile'));
        expect(find.text(branding.dentist.name), findsOneWidget);
        expect(find.text(branding.dentist.credentials), findsOneWidget);
        if (branding.testimonials.isEmpty) {
          expect(find.text('What patients say'), findsNothing);
        } else {
          expect(find.text(branding.testimonials.first.text), findsOneWidget);
        }
        await tester.pageBack();
        await tester.pumpAndSettle();

        await _book(tester, branding.services[1], freeSlot);
        expect(find.text('Appointment Confirmed!'), findsOneWidget);
        expect(find.text(branding.address), findsOneWidget);
        expect(
          find.textContaining(RegExp('${branding.bookingIdPrefix}-\\d{4}')),
          findsOneWidget,
        );

        await _tap(tester, find.text('View My Bookings'));
        await _tap(tester, find.text('Past (2)'));
        expect(find.text('${branding.bookingIdPrefix}-1042'), findsOneWidget);
      });
    }

    for (final branding in DentistBrandings.all) {
      for (final other in DentistBrandings.all) {
        if (identical(branding, other)) continue;
        test('${branding.tenantId} differs from ${other.tenantId}', () {
          expect(branding.tenantId, isNot(other.tenantId));
          expect(branding.clinicName, isNot(other.clinicName));
          expect(branding.dentist.name, isNot(other.dentist.name));
          expect(branding.bookingIdPrefix, isNot(other.bookingIdPrefix));
          expect(branding.primaryColor, isNot(other.primaryColor));
        });
      }
    }
  });

  group('FacioMax', () {
    const faciomax = DentistBrandings.faciomax;

    testWidgets('lists only its procedures, each as a ₹500 consultation',
        (tester) async {
      await _pumpApp(tester, branding: faciomax);
      await _createDemoAccount(tester);

      for (final service in faciomax.services) {
        await tester.ensureVisible(_serviceCard(service));
        expect(_serviceCard(service), findsOneWidget);
      }
      expect(find.text('Consultation ₹500'), findsNWidgets(9));
      expect(find.textContaining('From ₹'), findsNothing);
      expect(find.text('Teeth Cleaning'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Kids'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Facial'), findsOneWidget);

      final implants = faciomax.services.first;
      await _tap(tester, _serviceCard(implants));
      expect(find.text(implants.description), findsOneWidget);
      expect(find.text('Consultation fee ₹500'), findsOneWidget);
      expect(
        find.text('Treatment cost is discussed at your consultation.'),
        findsOneWidget,
      );

      await _tap(tester, find.text('Book this service'));
      expect(find.text('30 min • consultation ₹500'), findsOneWidget);
      await _tap(tester, find.text('Change'));
      for (final service in faciomax.services) {
        expect(find.widgetWithText(ListTile, service.name), findsOneWidget);
      }
      expect(find.widgetWithText(ListTile, 'Teeth Cleaning'), findsNothing);
      await _tap(tester, find.widgetWithText(ListTile, 'Rhinoplasty'));
      await _tap(tester, find.text(_slotLabel(freeSlot)));
      await _tap(tester, find.text('Confirm Booking'));
      expect(find.text('Appointment Confirmed!'), findsOneWidget);
      expect(find.text('Rhinoplasty'), findsWidgets);
      expect(find.text('Fee'), findsOneWidget);
      expect(find.text('₹500'), findsOneWidget);
    });

    testWidgets('shows Dr. Sunil\'s photo and no made-up ratings',
        (tester) async {
      await _pumpApp(tester, branding: faciomax);
      final photo = AssetImage(faciomax.dentist.photoAsset!);
      expect(find.text('${faciomax.dentist.experienceYears}+ yrs experience'),
          findsOneWidget);
      expect(find.textContaining('rating'), findsNothing);

      await _createDemoAccount(tester);
      await _tap(tester, find.text('View profile'));
      expect(
        find.byWidgetPredicate((w) =>
            w is Container &&
            (w.decoration as BoxDecoration?)?.image?.image == photo),
        findsWidgets,
      );
      expect(find.textContaining('reviews'), findsNothing);
      for (final line in faciomax.dentist.qualifications) {
        expect(find.text(line), findsOneWidget);
      }
    });
  });

  group('Layout', () {
    for (final size in const [Size(360, 800), _phone, Size(1280, 800)]) {
      testWidgets('full flow has no overflow at ${size.width}x${size.height}',
          (tester) async {
        await _pumpApp(tester, size: size);
        await _openCreateAccount(tester);
        await _tap(tester, find.text('Create Account'));
        await _tap(tester, find.text('Fill demo data'));
        await _tap(tester, find.text('Create Account'));
        await _tap(tester, find.text('View profile'));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await _openBooking(tester, _service('Root Canal Treatment'));
        await _tap(tester, find.text(_slotLabel(freeSlot)));
        await _tap(tester, find.text('Confirm Booking'));
        expect(find.text('Appointment Confirmed!'), findsOneWidget);
        await _tap(tester, find.text('View My Bookings'));
        await _tap(tester, find.text('Root Canal Treatment'));
        expect(find.text('Booking details'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Past (2)'));
        expect(find.text('BS-1042'), findsOneWidget);
      });
    }

    testWidgets('create account form fits with the keyboard open',
        (tester) async {
      await _pumpApp(tester, size: const Size(360, 800));
      await _openCreateAccount(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.tap(find.widgetWithText(TextFormField, 'Full name'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Create Account'));
      expect(find.text('Please create a password'), findsOneWidget);
    });
  });
}
