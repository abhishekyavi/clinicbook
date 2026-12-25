import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/config/branding_scope.dart';
import 'package:hello_world/config/brandings.dart';
import 'package:hello_world/data/clinic_backend.dart';
import 'package:hello_world/data/demo_clinic_backend.dart';
import 'package:hello_world/data/demo_data.dart';
import 'package:hello_world/models/patient.dart';
import 'package:hello_world/screens/booking_screen.dart';
import 'package:hello_world/state/clinic_store.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 16, 9);
  final patient = Patient(
    name: 'Aarav Mehta',
    phone: '+91 9876543210',
    email: 'aarav@example.com',
    dateOfBirth: DateTime(1992, 5, 10),
    gender: 'Male',
  );

  Widget wrapBookingScreen(ClinicStore store) {
    final branding = DentistBrandings.brightSmile;
    return BrandingScope(
      branding: branding,
      child: ClinicScope(
        notifier: store,
        child: MaterialApp(
          home: BookingScreen(service: dentalServices.first),
        ),
      ),
    );
  }

  testWidgets('hides branch dropdown for single-location clinic',
      (tester) async {
    final backend = DemoClinicBackend(
      dentist: DentistBrandings.brightSmile.dentist,
      bookingIdPrefix: 'BS',
      locations: const [
        ClinicLocation(id: 'c1', name: 'Indiranagar Branch', city: 'Bengaluru'),
      ],
      clock: () => fixedNow,
    );
    final store = ClinicStore(backend: backend, clock: () => fixedNow);
    await store.register(patient);

    await tester.pumpWidget(wrapBookingScreen(store));
    await tester.pumpAndSettle();

    expect(find.text('Select branch'), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
  });

  testWidgets('shows branch dropdown and chosen branch on confirmation/ticket',
      (tester) async {
    final backend = DemoClinicBackend(
      dentist: DentistBrandings.brightSmile.dentist,
      bookingIdPrefix: 'BS',
      locations: const [
        ClinicLocation(
          id: 'c1',
          name: 'Indiranagar Branch',
          addressLine: '100 Feet Road',
          city: 'Bengaluru',
        ),
        ClinicLocation(
          id: 'c2',
          name: 'Koramangala Branch',
          addressLine: '80 Feet Road',
          city: 'Bengaluru',
        ),
      ],
      clock: () => fixedNow,
    );
    final store = ClinicStore(backend: backend, clock: () => fixedNow);
    await store.register(patient);

    await tester.pumpWidget(wrapBookingScreen(store));
    await tester.pumpAndSettle();

    expect(find.text('Select branch'), findsOneWidget);
    expect(find.text('Indiranagar Branch'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koramangala Branch (Bengaluru)').last);
    await tester.pumpAndSettle();

    // Chosen branch shown on slot list header
    expect(find.text('Koramangala Branch'), findsOneWidget);

    // Pick a free slot and confirm booking
    final slotButton = find.text('10:00 AM');
    await tester.ensureVisible(slotButton);
    await tester.tap(slotButton);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirm Booking'));
    await tester.pumpAndSettle();

    // Chosen branch shown on confirmation screen and booking ticket
    expect(find.textContaining('at Koramangala Branch is booked'), findsOneWidget);
    expect(find.text('Koramangala Branch'), findsOneWidget);
    expect(find.text('80 Feet Road, Bengaluru'), findsOneWidget);
  });
}
