import 'package:material_ui/material_ui.dart';

import '../models/appointment.dart';
import '../models/dental_service.dart';
import '../models/patient.dart';

/// A clinic branch / location returned by `GET /api/clinics/{slug}`.
class ClinicLocation {
  const ClinicLocation({
    required this.id,
    required this.name,
    this.addressLine,
    this.city,
  });

  final String id;
  final String name;
  final String? addressLine;
  final String? city;
}

/// A bookable (or already taken) time on one day.
class SlotOption {
  const SlotOption({
    required this.dateTime,
    required this.booked,
    this.startsAt,
    this.clinicId,
    this.clinicName,
  });

  /// Clinic wall-clock time of the slot.
  final DateTime dateTime;
  final bool booked;

  /// The backend's ISO-8601 start time, sent back unchanged when booking.
  final String? startsAt;

  /// The clinic branch this slot belongs to (null in single-branch demo mode).
  final String? clinicId;
  final String? clinicName;

  TimeOfDay get time => TimeOfDay.fromDateTime(dateTime);
}

/// Morning / Afternoon / Evening slots for one day.
class SlotGroupView {
  const SlotGroupView(this.label, this.icon, this.slots);

  final String label;
  final IconData icon;
  final List<SlotOption> slots;
}

class OtpChallenge {
  const OtpChallenge({required this.message, this.devCode});

  final String message;

  /// Shown on the OTP screen when the backend runs in development mode.
  final String? devCode;
}

/// A failure the patient should see, e.g. "That slot was just taken".
class ClinicApiException implements Exception {
  const ClinicApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Data source for one clinic (the active flavor's tenant).
abstract class ClinicBackend {
  /// Whether sign-up needs a one-time password sent to the phone.
  bool get requiresOtp;

  Future<OtpChallenge> requestOtp(String phone);

  Future<void> verifyOtp(String phone, String otp);

  /// Creates (or reuses) the patient's profile at this clinic.
  Future<void> register(Patient patient);

  /// After [verifyOtp], loads the profile already registered for [phone] at
  /// this clinic, or returns null when the phone has no account here yet.
  Future<Patient?> signIn(String phone);

  /// Forgets the signed-in patient and their credentials. Signing in again
  /// needs a fresh phone + OTP round.
  Future<void> logout();

  Future<List<ClinicLocation>> fetchLocations();

  Future<List<Appointment>> fetchAppointments();

  /// Slots for [service] on [day]; empty when the clinic is closed.
  Future<List<SlotGroupView>> slots(
    DentalService service,
    DateTime day, {
    String? clinicId,
  });

  Future<Appointment> book({
    required DentalService service,
    required VisitType visitType,
    required SlotOption slot,
    String? concern,
    String? clinicId,
  });

  Future<void> cancel(Appointment appointment);

  /// Moves [appointment] to [slot], keeping its service and visit type.
  Future<Appointment> reschedule(
    Appointment appointment,
    SlotOption slot, {
    String? clinicId,
  });

  /// Permanently deletes the signed-in patient's account and clinic profile.
  Future<void> deleteAccount();
}

const slotGroupIcons = {
  'Morning': Icons.wb_twilight_rounded,
  'Afternoon': Icons.wb_sunny_outlined,
  'Evening': Icons.nights_stay_outlined,
};
