import 'dental_service.dart';
import 'doctor.dart';
import 'patient.dart';

enum VisitType {
  firstVisit('First visit'),
  followUp('Follow-up');

  const VisitType(this.label);

  final String label;
}

enum BookingStatus {
  confirmed('Confirmed'),
  completed('Completed'),
  missed('Missed'),
  cancelled('Cancelled');

  const BookingStatus(this.label);

  final String label;
}

class Appointment {
  const Appointment({
    required this.bookingId,
    this.remoteId,
    required this.patient,
    required this.doctor,
    required this.service,
    required this.visitType,
    required this.dateTime,
    this.concern,
    this.status = BookingStatus.confirmed,
    this.clinicId,
    this.clinicName,
    this.clinicAddress,
  });

  final String bookingId;

  /// The backend's appointment id; null for in-memory demo bookings.
  final String? remoteId;
  final Patient patient;
  final Doctor doctor;
  final DentalService service;
  final VisitType visitType;
  final DateTime dateTime;
  final String? concern;
  final BookingStatus status;
  final String? clinicId;
  final String? clinicName;
  final String? clinicAddress;

  Appointment copyWith({BookingStatus? status}) => Appointment(
        bookingId: bookingId,
        remoteId: remoteId,
        patient: patient,
        doctor: doctor,
        service: service,
        visitType: visitType,
        dateTime: dateTime,
        concern: concern,
        status: status ?? this.status,
        clinicId: clinicId,
        clinicName: clinicName,
        clinicAddress: clinicAddress,
      );
}
