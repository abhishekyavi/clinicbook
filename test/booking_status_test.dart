import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/config/branding_scope.dart';
import 'package:hello_world/config/brandings.dart';
import 'package:hello_world/data/api_clinic_backend.dart';
import 'package:hello_world/data/clinic_backend.dart';
import 'package:hello_world/data/demo_data.dart';
import 'package:hello_world/models/appointment.dart';
import 'package:hello_world/models/dental_service.dart';
import 'package:hello_world/models/patient.dart';
import 'package:hello_world/screens/my_bookings_screen.dart';
import 'package:hello_world/state/clinic_store.dart';
import 'package:material_ui/material_ui.dart';

class _RefreshCountingBackend implements ClinicBackend {
  _RefreshCountingBackend(this._appointments);

  List<Appointment> _appointments;
  int fetchCount = 0;

  @override
  bool get requiresOtp => false;

  @override
  Future<OtpChallenge> requestOtp(String phone) async =>
      const OtpChallenge(message: 'ok');

  @override
  Future<void> verifyOtp(String phone, String otp) async {}

  @override
  Future<void> register(Patient patient) async {}

  @override
  Future<Patient?> signIn(String phone) async => null;

  @override
  Future<void> logout() async {}

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<List<ClinicLocation>> fetchLocations() async => const [];

  @override
  Future<List<SlotGroupView>> slots(
    DentalService service,
    DateTime day, {
    String? clinicId,
  }) async =>
      const [];

  @override
  Future<List<Appointment>> fetchAppointments() async {
    fetchCount++;
    return List.of(_appointments);
  }

  @override
  Future<Appointment> book({
    required DentalService service,
    required VisitType visitType,
    required SlotOption slot,
    String? concern,
    String? clinicId,
  }) =>
      throw UnimplementedError();

  @override
  Future<Appointment> reschedule(
    Appointment old,
    SlotOption slot, {
    String? clinicId,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> cancel(Appointment appointment) async {}
}

void main() {
  group('bookingStatusFromApi', () {
    test('maps backend statuses to patient BookingStatus', () {
      expect(bookingStatusFromApi('no_show'), BookingStatus.missed);
      expect(bookingStatusFromApi('no_show').label, 'Missed');
      expect(bookingStatusFromApi('cancelled'), BookingStatus.cancelled);
      expect(bookingStatusFromApi('completed'), BookingStatus.completed);
      expect(bookingStatusFromApi('checked_in'), BookingStatus.confirmed);
      expect(bookingStatusFromApi('in_chair'), BookingStatus.confirmed);
      expect(bookingStatusFromApi('scheduled'), BookingStatus.confirmed);
      expect(bookingStatusFromApi('unknown'), BookingStatus.confirmed);
      expect(bookingStatusFromApi(null), BookingStatus.confirmed);
    });
  });

  group('MyBookingsScreen refresh', () {
    testWidgets('refreshes bookings on app resume and pull-to-refresh', (
      tester,
    ) async {
      final patient = Patient(
        name: 'Aarav Mehta',
        phone: '+91 98765 43210',
        email: 'aarav@example.com',
        dateOfBirth: DateTime(1994, 5, 12),
        gender: 'Male',
      );
      final initial = Appointment(
        bookingId: 'FM-1001',
        remoteId: 'r1',
        patient: patient,
        doctor: DentistBrandings.brightSmile.dentist,
        service: dentalServices.first,
        visitType: VisitType.firstVisit,
        dateTime: DateTime(2026, 12, 20, 10, 0),
        status: BookingStatus.confirmed,
      );
      final backend = _RefreshCountingBackend([initial]);
      final store = ClinicStore(
        backend: backend,
        clock: () => DateTime(2026, 12, 16, 10, 0),
      );
      await store.register(patient);
      expect(backend.fetchCount, 1);

      await tester.pumpWidget(
        BrandingScope(
          branding: DentistBrandings.brightSmile,
          child: ClinicScope(
            notifier: store,
            child: const MaterialApp(home: MyBookingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Upcoming (1)'), findsOneWidget);

      // Backend transitions appointment to no_show -> missed; app resumes.
      backend._appointments = [initial.copyWith(status: BookingStatus.missed)];
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(backend.fetchCount, 2);
      expect(find.text('Upcoming (0)'), findsOneWidget);
      expect(find.text('Past (1)'), findsOneWidget);

      // Switch to Past tab and verify Missed chip renders, then pull to refresh.
      await tester.tap(find.text('Past (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Missed'), findsOneWidget);

      await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(backend.fetchCount, 3);
    });
  });
}
