import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/appointment.dart';
import '../models/dental_service.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import 'clinic_backend.dart';
import 'demo_data.dart';

/// Talks to the clinic backend's patient API (`/api/auth`, `/api/clinics/{slug}`).
///
/// [slug] is the flavor's `tenantId`, so each flavor sees only its own clinic.
class ApiClinicBackend implements ClinicBackend {
  ApiClinicBackend({
    required this.baseUrl,
    required this.slug,
    required this.dentist,
    this.services = dentalServices,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String slug;

  /// Shown on bookings; the branding has the full profile (photo, rating).
  final Doctor dentist;

  /// The flavor's treatments, matched to the backend's by code.
  final List<DentalService> services;
  final http.Client _client;

  String? _token;
  String? _patientId;
  Patient? _patient;

  /// Backend service UUID by service code (`CONSULT`, `CLEAN`, ...).
  Map<String, String>? _serviceIds;
  List<ClinicLocation>? _locations;

  @override
  bool get requiresOtp => true;

  @override
  Future<List<ClinicLocation>> fetchLocations() async {
    if (_locations != null) {
      return _locations!;
    }
    final body = await _send('GET', '/api/clinics/$slug') as Map<String, dynamic>;
    final raw = body['locations'] as List<dynamic>? ?? const [];
    _locations = [
      for (final item in raw)
        if (item is Map<String, dynamic>)
          ClinicLocation(
            id: item['id'] as String,
            name: item['name'] as String,
            addressLine: item['addressLine'] as String?,
            city: item['city'] as String?,
          ),
    ];
    return _locations!;
  }

  @override
  Future<OtpChallenge> requestOtp(String phone) async {
    final body = await _send('POST', '/api/auth/otp/request', body: {
      'phone': phone,
    }) as Map<String, dynamic>;
    final devMode = body['devMode'] == true;
    return OtpChallenge(
      message: body['message'] as String? ?? 'OTP sent.',
      devCode: devMode ? '123456' : null,
    );
  }

  @override
  Future<void> verifyOtp(String phone, String otp) async {
    final body = await _send('POST', '/api/auth/otp/verify', body: {
      'phone': phone,
      'otp': otp,
    }) as Map<String, dynamic>;
    _token = body['token'] as String;
  }

  @override
  Future<void> register(Patient patient) async {
    final existing =
        await _send('GET', '/api/clinics/$slug/me/patients', auth: true)
            as List<dynamic>;
    if (existing.isNotEmpty) {
      _patientId = (existing.first as Map<String, dynamic>)['id'] as String;
    } else {
      final created = await _send(
        'POST',
        '/api/clinics/$slug/me/patients',
        auth: true,
        body: {
          'fullName': patient.name,
          'dateOfBirth': _isoDate(patient.dateOfBirth),
          'gender': patient.gender.toLowerCase(),
          if (patient.email.isNotEmpty) 'email': patient.email,
        },
      ) as Map<String, dynamic>;
      _patientId = created['id'] as String;
    }
    _patient = patient;
  }

  @override
  Future<Patient?> signIn(String phone) async {
    final existing =
        await _send('GET', '/api/clinics/$slug/me/patients', auth: true)
            as List<dynamic>;
    if (existing.isEmpty) {
      return null;
    }
    final json = existing.first as Map<String, dynamic>;
    _patientId = json['id'] as String;
    _patient = _patientFromJson(json, fallbackPhone: phone);
    return _patient;
  }

  static Patient _patientFromJson(
    Map<String, dynamic> json, {
    required String fallbackPhone,
  }) {
    final gender = json['gender'] as String?;
    final dob = json['dateOfBirth'] as String?;
    return Patient(
      name: json['fullName'] as String? ?? 'Patient',
      phone: json['phone'] as String? ?? fallbackPhone,
      email: json['email'] as String? ?? '',
      // The backend allows a missing date of birth; the app never shows it.
      dateOfBirth: dob == null ? DateTime(1970) : DateTime.parse(dob),
      gender: gender == null || gender.isEmpty
          ? 'Other'
          : '${gender[0].toUpperCase()}${gender.substring(1).toLowerCase()}',
    );
  }

  /// The backend issues stateless bearer tokens, so dropping the token is
  /// enough; clinic-wide caches (services, locations) are kept.
  @override
  Future<void> logout() async {
    _token = null;
    _patientId = null;
    _patient = null;
  }

  @override
  Future<List<Appointment>> fetchAppointments() async {
    await _loadServices();
    final lists = await Future.wait([
      for (final scope in ['upcoming', 'past'])
        _send('GET', '/api/clinics/$slug/me/appointments',
            auth: true, query: {'scope': scope}),
    ]);
    return [
      for (final list in lists)
        for (final json in list as List<dynamic>)
          _appointment(json as Map<String, dynamic>),
    ];
  }

  @override
  Future<List<SlotGroupView>> slots(
    DentalService service,
    DateTime day, {
    String? clinicId,
  }) async {
    final body = await _send('GET', '/api/clinics/$slug/slots', query: {
      'serviceId': await _serviceId(service),
      'date': _isoDate(day),
      if (clinicId != null) 'clinicId': clinicId,
    }) as Map<String, dynamic>;
    return [
      for (final group in body['groups'] as List<dynamic>)
        SlotGroupView(
          group['name'] as String,
          slotGroupIcons[group['name']] ?? slotGroupIcons['Morning']!,
          [
            for (final slot in group['slots'] as List<dynamic>)
              SlotOption(
                dateTime: wallClock(slot['startsAt'] as String),
                startsAt: slot['startsAt'] as String,
                clinicId: slot['clinicId'] as String?,
                clinicName: slot['clinicName'] as String?,
                booked: false,
              ),
          ],
        ),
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
    final effectiveClinicId = clinicId ?? slot.clinicId;
    final body = await _send(
      'POST',
      '/api/clinics/$slug/me/appointments',
      auth: true,
      body: {
        'patientId': _patientId,
        'serviceId': await _serviceId(service),
        if (effectiveClinicId != null) 'clinicId': effectiveClinicId,
        'startsAt': slot.startsAt,
        'visitType':
            visitType == VisitType.firstVisit ? 'first_visit' : 'follow_up',
        if (concern != null) 'concern': concern,
      },
    );
    return _appointment(body as Map<String, dynamic>);
  }

  @override
  Future<void> cancel(Appointment appointment) async {
    await _send(
      'POST',
      '/api/clinics/$slug/me/appointments/${appointment.remoteId}/cancel',
      auth: true,
      body: const {},
    );
  }

  @override
  Future<Appointment> reschedule(
    Appointment appointment,
    SlotOption slot, {
    String? clinicId,
  }) async {
    final effectiveClinicId = clinicId ?? slot.clinicId;
    final body = await _send(
      'POST',
      '/api/clinics/$slug/me/appointments/${appointment.remoteId}/reschedule',
      auth: true,
      body: {
        'startsAt': slot.startsAt,
        if (effectiveClinicId != null) 'clinicId': effectiveClinicId,
      },
    );
    return _appointment(body as Map<String, dynamic>);
  }

  @override
  Future<void> deleteAccount() async {
    await _send('DELETE', '/api/clinics/$slug/me/account', auth: true);
    await logout();
  }

  Future<void> _loadServices() async {
    _serviceIds ??= {
      for (final json
          in await _send('GET', '/api/clinics/$slug/services') as List<dynamic>)
        (json as Map<String, dynamic>)['code'] as String: json['id'] as String,
    };
  }

  Future<String> _serviceId(DentalService service) async {
    await _loadServices();
    final id = _serviceIds![service.code];
    if (id == null) {
      throw ClinicApiException(
        '${service.name} is not offered by this clinic yet.',
      );
    }
    return id;
  }

  Appointment _appointment(Map<String, dynamic> json) {
    final serviceId = (json['service'] as Map<String, dynamic>)['id'];
    final serviceCode = _serviceIds?.entries
        .where((e) => e.value == serviceId)
        .firstOrNull
        ?.key;
    final clinicJson = json['clinic'] as Map<String, dynamic>?;
    final clinicAddressParts = [
      if (clinicJson?['addressLine'] is String &&
          (clinicJson!['addressLine'] as String).isNotEmpty)
        clinicJson['addressLine'] as String,
      if (clinicJson?['city'] is String &&
          (clinicJson!['city'] as String).isNotEmpty)
        clinicJson['city'] as String,
    ];
    return Appointment(
      bookingId: json['bookingCode'] as String,
      remoteId: json['id'] as String,
      patient: _patient!,
      doctor: dentist,
      service: services.firstWhere(
        (s) => s.code == serviceCode,
        orElse: () => services.first,
      ),
      visitType: json['visitType'] == 'follow_up'
          ? VisitType.followUp
          : VisitType.firstVisit,
      dateTime: wallClock(json['startsAt'] as String),
      concern: json['concern'] as String?,
      status: bookingStatusFromApi(json['status'] as String?),
      clinicId: clinicJson?['id'] as String?,
      clinicName: clinicJson?['name'] as String?,
      clinicAddress:
          clinicAddressParts.isEmpty ? null : clinicAddressParts.join(', '),
    );
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    bool auth = false,
    Map<String, String>? query,
  }) async {
    final request = http.Request(
      method,
      Uri.parse(baseUrl).replace(path: path, queryParameters: query),
    );
    request.headers['Accept'] = 'application/json';
    if (auth && _token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } on http.ClientException {
      throw ClinicApiException(
        "Can't reach the clinic server at $baseUrl. Is the backend running?",
      );
    }
    final decoded = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400) {
      throw ClinicApiException(
        _errorMessage(decoded) ??
            'Something went wrong (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  /// Backend errors are RFC 7807 problem details, optionally with field errors.
  static String? _errorMessage(Object? body) {
    if (body is! Map<String, dynamic>) {
      return null;
    }
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      return errors.values.first.toString();
    }
    return body['detail'] as String? ?? body['title'] as String?;
  }

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}'
      '-${d.day.toString().padLeft(2, '0')}';
}

/// Maps a backend appointment status string to the patient-facing [BookingStatus].
BookingStatus bookingStatusFromApi(String? status) => switch (status) {
      'completed' => BookingStatus.completed,
      'cancelled' => BookingStatus.cancelled,
      'no_show' => BookingStatus.missed,
      'checked_in' || 'in_chair' || _ => BookingStatus.confirmed,
    };

/// The clinic's local time from `2026-12-16T10:00:00+05:30`, ignoring the
/// offset, so times show as the clinic sees them on any device.
DateTime wallClock(String iso) {
  final match = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?')
      .firstMatch(iso);
  return DateTime.parse(match?.group(0) ?? iso);
}
