import 'package:material_ui/material_ui.dart';

import '../data/clinic_backend.dart';
import '../data/demo_data.dart';
import '../models/appointment.dart';
import '../models/dental_service.dart';
import '../models/patient.dart';
import '../utils/formatters.dart';

/// App state: the signed-in patient, their bookings and the slots on screen.
///
/// Data comes from a [ClinicBackend]: the local Java backend by default, or
/// the in-memory demo clinic in tests.
class ClinicStore extends ChangeNotifier {
  ClinicStore({
    required this.backend,
    this.services = dentalServices,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  static const int bookingWindowDays = 14;

  final ClinicBackend backend;

  /// The clinic's treatments; the first is used for "next available".
  final List<DentalService> services;

  // Injectable so tests can fix "today".
  final DateTime Function() clock;
  List<Appointment> _appointments = [];
  List<ClinicLocation> _locations = const [];
  Patient? _patient;
  DateTime? _nextAvailable;
  final Map<(String, String?, DateTime), List<SlotGroupView>> _slots = {};
  final Set<(String, String?)> _loadingSlots = {};

  Patient? get patient => _patient;

  List<Appointment> get appointments => List.unmodifiable(_appointments);

  List<ClinicLocation> get locations => List.unmodifiable(_locations);

  DateTime get today => dateOnly(clock());

  bool get requiresOtp => backend.requiresOtp;

  /// Confirmed bookings still ahead, soonest first.
  List<Appointment> get upcomingAppointments {
    final now = clock();
    return _appointments
        .where(
          (a) => a.status == BookingStatus.confirmed && a.dateTime.isAfter(now),
        )
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  /// Completed, cancelled or elapsed bookings, most recent first.
  List<Appointment> get pastAppointments {
    final now = clock();
    return [
      for (final a in _appointments)
        if (a.status != BookingStatus.confirmed)
          a
        // A confirmed visit whose time has passed counts as completed.
        else if (!a.dateTime.isAfter(now))
          a.copyWith(status: BookingStatus.completed),
    ]..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  Appointment? get nextAppointment {
    final upcoming = upcomingAppointments;
    return upcoming.isEmpty ? null : upcoming.first;
  }

  Appointment? appointmentById(String bookingId) {
    for (final a in [...upcomingAppointments, ...pastAppointments]) {
      if (a.bookingId == bookingId) {
        return a;
      }
    }
    return null;
  }

  /// Bookable window: the next [bookingWindowDays] days, starting tomorrow.
  List<DateTime> get bookingDays => [
        for (var i = 1; i <= bookingWindowDays; i++) addDays(today, i),
      ];

  /// The clinic is closed on Sundays.
  bool isOpen(DateTime day) => day.weekday != DateTime.sunday;

  Future<OtpChallenge> requestOtp(String phone) => backend.requestOtp(phone);

  Future<void> verifyOtp(String phone, String otp) =>
      backend.verifyOtp(phone, otp);

  /// Creates the patient's profile at this clinic and loads their bookings.
  Future<void> register(Patient patient) async {
    await backend.register(patient);
    _patient = patient;
    await _refresh();
  }

  /// Restores an existing account after OTP verification. Returns null (and
  /// leaves the store signed out) when [phone] has no profile at this clinic.
  Future<Patient?> signIn(String phone) async {
    final patient = await backend.signIn(phone);
    if (patient == null) {
      return null;
    }
    _patient = patient;
    await _refresh();
    return patient;
  }

  /// Signs the patient out and clears everything tied to their session.
  Future<void> logout() async {
    await backend.logout();
    _patient = null;
    _appointments = [];
    _slots.clear();
    _loadingSlots.clear();
    _nextAvailable = null;
    notifyListeners();
  }

  /// Loads clinic branch locations from the backend.
  Future<void> loadLocations() async {
    try {
      _locations = await backend.fetchLocations();
      notifyListeners();
    } on ClinicApiException {
      // Keep existing locations on error.
    }
  }

  /// Slots for [service] on [day], or null until [loadSlots] has fetched them.
  List<SlotGroupView>? slotsFor(
    DentalService service,
    DateTime day, {
    String? clinicId,
  }) =>
      _slots[(service.code, clinicId, dateOnly(day))];

  bool isLoadingSlots(DentalService service, {String? clinicId}) =>
      _loadingSlots.contains((service.code, clinicId));

  /// Fetches [service]'s slots for every day in the booking window.
  Future<void> loadSlots(DentalService service, {String? clinicId}) async {
    final key = (service.code, clinicId);
    if (!_loadingSlots.add(key)) {
      return;
    }
    notifyListeners();
    try {
      final days = bookingDays;
      final results = await Future.wait([
        for (final day in days) backend.slots(service, day, clinicId: clinicId),
      ]);
      for (var i = 0; i < days.length; i++) {
        _slots[(service.code, clinicId, days[i])] = results[i];
      }
    } finally {
      _loadingSlots.remove(key);
      notifyListeners();
    }
  }

  /// Whether [day] has a free slot for [service]; open days count as free
  /// until their slots are loaded.
  bool hasFreeSlot(DentalService service, DateTime day, {String? clinicId}) {
    final groups = slotsFor(service, day, clinicId: clinicId);
    if (groups == null) {
      return isOpen(day);
    }
    return groups.any((g) => g.slots.any((s) => !s.booked));
  }

  /// The earliest free consultation slot, shown on the home screen.
  DateTime? get nextAvailable => _nextAvailable;

  Future<void> _refreshNextAvailable() async {
    final consultation = services.first;
    _nextAvailable = null;
    for (final day in bookingDays) {
      if (!isOpen(day)) {
        continue;
      }
      final groups = await backend.slots(consultation, day);
      _slots[(consultation.code, null, day)] = groups;
      for (final group in groups) {
        for (final slot in group.slots) {
          if (!slot.booked) {
            _nextAvailable = slot.dateTime;
            return;
          }
        }
      }
    }
  }

  Future<Appointment> book({
    required DentalService service,
    required VisitType visitType,
    required SlotOption slot,
    String? concern,
    String? clinicId,
  }) async {
    try {
      return await backend.book(
        service: service,
        visitType: visitType,
        slot: slot,
        concern: concern,
        clinicId: clinicId,
      );
    } finally {
      await _refreshAfterChange();
    }
  }

  /// Moves [old] to [slot]. A changed service, visit type or concern is booked
  /// anew and the old booking cancelled.
  Future<Appointment> reschedule(
    Appointment old, {
    required DentalService service,
    required VisitType visitType,
    required SlotOption slot,
    String? concern,
    String? clinicId,
  }) async {
    try {
      if (service.code == old.service.code &&
          visitType == old.visitType &&
          (concern == null || concern == old.concern)) {
        return await backend.reschedule(old, slot, clinicId: clinicId);
      }
      final appointment = await backend.book(
        service: service,
        visitType: visitType,
        slot: slot,
        concern: concern,
        clinicId: clinicId,
      );
      try {
        await backend.cancel(old);
      } catch (_) {
        await backend.cancel(appointment);
        rethrow;
      }
      return appointment;
    } finally {
      await _refreshAfterChange();
    }
  }

  Future<void> cancel(String bookingId) async {
    final appointment = appointmentById(bookingId);
    if (appointment == null) {
      return;
    }
    try {
      await backend.cancel(appointment);
    } finally {
      await _refreshAfterChange();
    }
  }

  /// Deletes the signed-in patient's account on the backend and clears state.
  Future<void> deleteAccount() async {
    await backend.deleteAccount();
    _patient = null;
    _appointments = [];
    _slots.clear();
    _loadingSlots.clear();
    _nextAvailable = null;
    notifyListeners();
  }

  /// Reloads bookings from the backend (e.g. pull-to-refresh or app resume).
  Future<void> refreshBookings() async {
    try {
      _appointments = await backend.fetchAppointments();
      notifyListeners();
    } on ClinicApiException {
      // Keep the previously loaded list if a background refresh fails.
    }
  }

  /// A refresh failure must not turn an already-saved change into an error.
  Future<void> _refreshAfterChange() async {
    try {
      await _refresh();
    } on ClinicApiException {
      notifyListeners();
    }
  }

  /// Reloads bookings and slots after anything that changes them.
  Future<void> _refresh() async {
    _appointments = await backend.fetchAppointments();
    if (_locations.isEmpty) {
      try {
        _locations = await backend.fetchLocations();
      } on ClinicApiException {
        _locations = const [];
      }
    }
    _slots.clear();
    try {
      await _refreshNextAvailable();
    } on ClinicApiException {
      _nextAvailable = null;
    }
    notifyListeners();
  }
}

/// Makes the [ClinicStore] available to the widget tree.
class ClinicScope extends InheritedNotifier<ClinicStore> {
  const ClinicScope({
    super.key,
    required ClinicStore super.notifier,
    required super.child,
  });

  static ClinicStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ClinicScope>()!.notifier!;
}
