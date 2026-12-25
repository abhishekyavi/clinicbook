import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/appointment.dart';
import '../models/dental_service.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import '../utils/formatters.dart';
import 'clinic_backend.dart';
import 'demo_data.dart';

/// In-memory clinic used by tests and `--dart-define=USE_DEMO_DATA=true`.
class DemoClinicBackend implements ClinicBackend {
  DemoClinicBackend({
    required this.dentist,
    required this.bookingIdPrefix,
    this.services = dentalServices,
    this.locations = const [],
    DateTime Function()? clock,
    Random? random,
  })  : clock = clock ?? DateTime.now,
        _random = random ?? Random();

  final Doctor dentist;

  /// Booking IDs look like `<prefix>-1234`.
  final String bookingIdPrefix;

  /// The clinic's treatments; demo past visits fall back to the first one.
  final List<DentalService> services;

  /// Optional list of demo clinic branches (empty = single-branch UI).
  final List<ClinicLocation> locations;
  final DateTime Function() clock;
  final Random _random;
  final List<Appointment> _appointments = [];

  /// Profiles registered on this device, by phone; survives [logout] so
  /// "I already have an account" works in demo mode.
  final Map<String, Patient> _profiles = {};
  Patient? _patient;

  DateTime get _today => dateOnly(clock());

  static String _normalizePhone(String phone) =>
      phone.replaceAll(RegExp(r'[\s-]'), '');

  @override
  bool get requiresOtp => false;

  @override
  Future<OtpChallenge> requestOtp(String phone) async =>
      const OtpChallenge(message: 'Demo mode: no OTP needed.');

  @override
  Future<void> verifyOtp(String phone, String otp) async {}

  /// Also adds the fictional past visits from demo data.
  @override
  Future<void> register(Patient patient) async {
    _patient = patient;
    _profiles[_normalizePhone(patient.phone)] = patient;
    _appointments
      ..clear()
      ..addAll([
        for (final visit in pastVisits)
          Appointment(
            bookingId: '$bookingIdPrefix-${visit.bookingNumber}',
            patient: patient,
            doctor: dentist,
            service: services.firstWhere(
              (s) => s.id == visit.serviceId,
              orElse: () => services.first,
            ),
            visitType: visit.visitType,
            dateTime: atTime(addDays(_today, -visit.daysAgo), visit.time),
            concern: visit.concern,
            status: BookingStatus.completed,
          ),
      ]);
  }

  @override
  Future<Patient?> signIn(String phone) async {
    final patient = _profiles[_normalizePhone(phone)];
    if (patient != null) {
      _patient = patient;
    }
    return patient;
  }

  /// Bookings are kept so they reappear when the same patient signs back in.
  @override
  Future<void> logout() async {
    _patient = null;
  }

  @override
  Future<List<ClinicLocation>> fetchLocations() async => List.of(locations);

  @override
  Future<List<Appointment>> fetchAppointments() async => [
        for (final a in _appointments)
          if (_patient != null &&
              _normalizePhone(a.patient.phone) ==
                  _normalizePhone(_patient!.phone))
            a,
      ];

  /// The practice has one dentist, so any booking blocks the slot.
  bool _isTaken(DateTime dateTime) =>
      isDemoSlotBooked(dateOnly(dateTime), TimeOfDay.fromDateTime(dateTime)) ||
      _appointments.any(
        (a) => a.status != BookingStatus.cancelled && a.dateTime == dateTime,
      );

  @override
  Future<List<SlotGroupView>> slots(
    DentalService service,
    DateTime day, {
    String? clinicId,
  }) async {
    if (day.weekday == DateTime.sunday) {
      return const [];
    }
    final loc = clinicId == null
        ? null
        : locations.where((l) => l.id == clinicId).firstOrNull;
    return [
      for (final group in slotGroups)
        SlotGroupView(group.label, group.icon, [
          for (final time in group.slots)
            SlotOption(
              dateTime: atTime(day, time),
              booked: _isTaken(atTime(day, time)),
              clinicId: loc?.id,
              clinicName: loc?.name,
            ),
        ]),
    ];
  }

  @override
  Future<Appointment> book({
    required DentalService service,
    required VisitType visitType,
    required SlotOption slot,
    String? concern,
    String? clinicId,
  }) async {
    if (slot.dateTime.weekday == DateTime.sunday || _isTaken(slot.dateTime)) {
      throw const ClinicApiException('This slot is no longer available.');
    }
    final effectiveClinicId = clinicId ?? slot.clinicId;
    final loc = effectiveClinicId == null
        ? null
        : locations.where((l) => l.id == effectiveClinicId).firstOrNull;
    final appointment = Appointment(
      bookingId: _newBookingId(),
      patient: _patient!,
      doctor: dentist,
      service: service,
      visitType: visitType,
      dateTime: slot.dateTime,
      concern: concern,
      clinicId: loc?.id ?? effectiveClinicId,
      clinicName: loc?.name ?? slot.clinicName,
      clinicAddress: loc == null
          ? null
          : [
              if (loc.addressLine != null) loc.addressLine!,
              if (loc.city != null) loc.city!,
            ].join(', '),
    );
    _appointments.add(appointment);
    return appointment;
  }

  @override
  Future<void> cancel(Appointment appointment) async {
    final index =
        _appointments.indexWhere((a) => a.bookingId == appointment.bookingId);
    if (index != -1) {
      _appointments[index] =
          _appointments[index].copyWith(status: BookingStatus.cancelled);
    }
  }

  @override
  Future<Appointment> reschedule(
    Appointment appointment,
    SlotOption slot, {
    String? clinicId,
  }) async {
    final moved = await book(
      service: appointment.service,
      visitType: appointment.visitType,
      slot: slot,
      concern: appointment.concern,
      clinicId: clinicId,
    );
    await cancel(appointment);
    return moved;
  }

  @override
  Future<void> deleteAccount() async {
    final current = _patient;
    if (current != null) {
      final phone = _normalizePhone(current.phone);
      _profiles.remove(phone);
      _appointments.removeWhere((a) => _normalizePhone(a.patient.phone) == phone);
    }
    _patient = null;
  }

  String _newBookingId() {
    while (true) {
      final id = '$bookingIdPrefix-${1000 + _random.nextInt(9000)}';
      if (_appointments.every((a) => a.bookingId != id)) {
        return id;
      }
    }
  }
}
