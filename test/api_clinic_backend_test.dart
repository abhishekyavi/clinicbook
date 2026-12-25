import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/config/brandings.dart';
import 'package:hello_world/data/api_clinic_backend.dart';
import 'package:hello_world/data/clinic_backend.dart';
import 'package:hello_world/data/demo_data.dart';
import 'package:hello_world/models/appointment.dart';
import 'package:hello_world/models/patient.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _serviceId = 'aaaaaaaa-0000-0000-0000-000000000001';
const _patientId = 'bbbbbbbb-0000-0000-0000-000000000001';
const _appointmentId = 'cccccccc-0000-0000-0000-000000000001';

final _patient = Patient(
  name: 'Rohan Verma',
  phone: '+91 98765 43210',
  email: 'rohan.v@example.com',
  dateOfBirth: DateTime(1990, 6, 15),
  gender: 'Male',
);

Map<String, Object?> _appointmentJson({String status = 'scheduled'}) => {
      'id': _appointmentId,
      'bookingCode': 'SD-1001',
      'status': status,
      'startsAt': '2026-12-17T09:00:00+05:30',
      'visitType': 'first_visit',
      'concern': 'Sensitivity',
      'service': {'id': _serviceId, 'name': 'Consultation & Check-up'},
    };

void main() {
  late List<http.Request> requests;

  ApiClinicBackend backend(
    Object? Function(http.Request request) respond, {
    int Function(http.Request request)? status,
  }) {
    requests = [];
    return ApiClinicBackend(
      baseUrl: 'http://localhost:8080',
      slug: DentistBrandings.drSharma.tenantId,
      dentist: DentistBrandings.drSharma.dentist,
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(respond(request)),
          status?.call(request) ?? 200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  }

  Object? happyPath(http.Request r) => switch ((r.method, r.url.path)) {
        ('POST', '/api/auth/otp/request') => {
            'phone': '+919876543210',
            'message': 'OTP sent',
            'expiresInSeconds': 300,
            'devMode': true,
          },
        ('POST', '/api/auth/otp/verify') => {'token': 'jwt-token'},
        ('GET', '/api/clinics/dr-sharma/me/patients') => <Object>[],
        ('POST', '/api/clinics/dr-sharma/me/patients') => {'id': _patientId},
        ('GET', '/api/clinics/dr-sharma/services') => [
            {'id': _serviceId, 'code': 'consultation'},
          ],
        ('GET', '/api/clinics/dr-sharma/slots') => {
            'groups': [
              {
                'name': 'Morning',
                'slots': [
                  {'startsAt': '2026-12-17T09:00:00+05:30'},
                ],
              },
            ],
          },
        ('GET', '/api/clinics/dr-sharma/me/appointments') =>
          r.url.queryParameters['scope'] == 'upcoming'
              ? [_appointmentJson()]
              : [_appointmentJson(status: 'cancelled')],
        ('POST', '/api/clinics/dr-sharma/me/appointments') =>
          _appointmentJson(),
        _ => {},
      };

  test('signs in with OTP, registers and books against the flavor clinic',
      () async {
    final api = backend(happyPath);

    final challenge = await api.requestOtp(_patient.phone);
    expect(challenge.devCode, '123456');
    await api.verifyOtp(_patient.phone, '123456');
    await api.register(_patient);

    final created = requests.last;
    expect(created.headers['Authorization'], 'Bearer jwt-token');
    expect(jsonDecode(created.body), {
      'fullName': 'Rohan Verma',
      'dateOfBirth': '1990-06-15',
      'gender': 'male',
      'email': 'rohan.v@example.com',
    });

    final consultation = dentalServices.first;
    final groups = await api.slots(consultation, DateTime(2026, 12, 17));
    expect(requests.last.url.queryParameters,
        {'serviceId': _serviceId, 'date': '2026-12-17'});
    final slot = groups.single.slots.single;
    expect(slot.dateTime, DateTime(2026, 12, 17, 9));

    final booked = await api.book(
      service: consultation,
      visitType: VisitType.firstVisit,
      slot: slot,
      concern: 'Sensitivity',
    );
    expect(jsonDecode(requests.last.body), {
      'patientId': _patientId,
      'serviceId': _serviceId,
      'startsAt': '2026-12-17T09:00:00+05:30',
      'visitType': 'first_visit',
      'concern': 'Sensitivity',
    });
    expect(booked.bookingId, 'SD-1001');
    expect(booked.remoteId, _appointmentId);
    expect(booked.service.code, 'consultation');
    expect(booked.doctor.name, DentistBrandings.drSharma.dentist.name);

    final all = await api.fetchAppointments();
    expect(all.map((a) => a.status),
        [BookingStatus.confirmed, BookingStatus.cancelled]);
  });

  test('reuses an existing patient profile at the clinic', () async {
    final api = backend((r) => r.url.path.endsWith('/me/patients')
        ? [
            {'id': _patientId},
          ]
        : happyPath(r));
    await api.verifyOtp(_patient.phone, '123456');
    await api.register(_patient);
    expect(
        requests.where(
            (r) => r.method == 'POST' && r.url.path.endsWith('/me/patients')),
        isEmpty);
  });

  test('signIn restores the profile registered for the phone', () async {
    final api = backend((r) => r.url.path.endsWith('/me/patients')
        ? [
            {
              'id': _patientId,
              'patientCode': 'SD-P-0001',
              'fullName': 'Rohan Verma',
              'phone': '+919876543210',
              'email': 'rohan.v@example.com',
              'dateOfBirth': '1990-06-15',
              'gender': 'male',
            },
          ]
        : happyPath(r));
    await api.verifyOtp(_patient.phone, '123456');

    final patient = await api.signIn(_patient.phone);

    expect(patient, isNotNull);
    expect(patient!.name, 'Rohan Verma');
    expect(patient.phone, '+919876543210');
    expect(patient.email, 'rohan.v@example.com');
    expect(patient.dateOfBirth, DateTime(1990, 6, 15));
    expect(patient.gender, 'Male');
    final me = requests.singleWhere((r) => r.url.path.endsWith('/me/patients'));
    expect(me.headers['Authorization'], 'Bearer jwt-token');
  });

  test('signIn returns null when the phone has no account at the clinic',
      () async {
    final api = backend(happyPath);
    await api.verifyOtp(_patient.phone, '123456');
    expect(await api.signIn(_patient.phone), isNull);
  });

  test('surfaces the backend problem detail as the error message', () async {
    final api = backend(
      (r) => {'title': 'Conflict', 'detail': 'That slot was just booked.'},
      status: (r) => 409,
    );
    expect(
      () => api.requestOtp('+91 98765 43210'),
      throwsA(isA<ClinicApiException>()
          .having((e) => e.message, 'message', 'That slot was just booked.')
          .having((e) => e.statusCode, 'statusCode', 409)),
    );
  });

  test('explains when the local backend is not running', () async {
    final api = ApiClinicBackend(
      baseUrl: 'http://localhost:8080',
      slug: 'brightsmile',
      dentist: DentistBrandings.brightSmile.dentist,
      client: MockClient((_) => throw http.ClientException('refused')),
    );
    expect(
      () => api.requestOtp('+91 98765 43210'),
      throwsA(isA<ClinicApiException>().having(
          (e) => e.message, 'message', contains('http://localhost:8080'))),
    );
  });

  test('wallClock keeps the clinic time regardless of offset', () {
    expect(wallClock('2026-12-16T10:00:00+05:30'), DateTime(2026, 12, 16, 10));
    expect(wallClock('2026-12-16T10:30:00.123Z'),
        DateTime(2026, 12, 16, 10, 30, 0, 123));
  });

  test('reads locations, filters slots by clinicId and sends clinicId on book',
      () async {
    const branch1 = '11111111-0000-0000-0000-000000000001';
    const branch2 = '22222222-0000-0000-0000-000000000002';
    final api = backend((r) => switch ((r.method, r.url.path)) {
          ('GET', '/api/clinics/dr-sharma') => {
              'slug': 'dr-sharma',
              'name': 'Dr. Sharma Dental',
              'locations': [
                {
                  'id': branch1,
                  'name': 'Indiranagar Branch',
                  'addressLine': '100 Feet Road',
                  'city': 'Bengaluru',
                },
                {
                  'id': branch2,
                  'name': 'Koramangala Branch',
                  'addressLine': '80 Feet Road',
                  'city': 'Bengaluru',
                },
              ],
            },
          ('GET', '/api/clinics/dr-sharma/slots') => {
              'groups': [
                {
                  'name': 'Morning',
                  'slots': [
                    {
                      'startsAt': '2026-12-17T09:00:00+05:30',
                      'clinicId': branch2,
                      'clinicName': 'Koramangala Branch',
                    },
                  ],
                },
              ],
            },
          ('POST', '/api/clinics/dr-sharma/me/appointments') => {
              ..._appointmentJson(),
              'clinic': {
                'id': branch2,
                'name': 'Koramangala Branch',
                'addressLine': '80 Feet Road',
                'city': 'Bengaluru',
              },
            },
          _ => happyPath(r),
        });

    await api.verifyOtp(_patient.phone, '123456');
    await api.register(_patient);

    final locations = await api.fetchLocations();
    expect(locations.map((l) => l.name),
        ['Indiranagar Branch', 'Koramangala Branch']);

    final consultation = dentalServices.first;
    final groups = await api.slots(
      consultation,
      DateTime(2026, 12, 17),
      clinicId: branch2,
    );
    expect(requests.last.url.queryParameters['clinicId'], branch2);
    final slot = groups.single.slots.single;
    expect(slot.clinicId, branch2);
    expect(slot.clinicName, 'Koramangala Branch');

    final booked = await api.book(
      service: consultation,
      visitType: VisitType.firstVisit,
      slot: slot,
      clinicId: branch2,
    );
    expect(jsonDecode(requests.last.body)['clinicId'], branch2);
    expect(booked.clinicId, branch2);
    expect(booked.clinicName, 'Koramangala Branch');
    expect(booked.clinicAddress, '80 Feet Road, Bengaluru');
  });

  test('deleteAccount sends DELETE /me/account with bearer token', () async {
    final api = backend(
      happyPath,
      status: (r) => r.method == 'DELETE' ? 204 : 200,
    );

    await api.verifyOtp(_patient.phone, '123456');
    await api.deleteAccount();

    expect(requests.last.method, 'DELETE');
    expect(requests.last.url.path, '/api/clinics/dr-sharma/me/account');
    expect(requests.last.headers['Authorization'], 'Bearer jwt-token');
  });
}
