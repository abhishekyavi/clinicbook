import 'package:material_ui/material_ui.dart';

import '../config/branding_scope.dart';
import '../data/demo_data.dart';
import '../models/appointment.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'initials_avatar.dart';

/// Ticket-style summary of an appointment, shared by confirmation and details.
class BookingTicket extends StatelessWidget {
  const BookingTicket({
    super.key,
    required this.appointment,
    this.showBookingId = false,
  });

  final Appointment appointment;
  final bool showBookingId;

  @override
  Widget build(BuildContext context) {
    final branding = BrandingScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final doctor = appointment.doctor;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                DoctorAvatar(doctor: doctor, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doctor.name, style: textTheme.titleMedium),
                      Text(
                        doctor.credentials,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusChip(status: appointment.status),
              ],
            ),
          ),
          const _TicketDivider(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.medical_services_outlined,
                  label: 'Service',
                  value: appointment.service.name,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _InfoTile(
                        icon: Icons.calendar_today_rounded,
                        label: 'Date',
                        value: formatDate(appointment.dateTime),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: _InfoTile(
                        icon: Icons.access_time_rounded,
                        label: 'Time',
                        value: formatTime(context, appointment.dateTime),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _InfoTile(
                        icon: Icons.schedule_rounded,
                        label: 'Duration',
                        value: appointment.service.durationLabel,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: _InfoTile(
                        icon: Icons.payments_outlined,
                        label: appointment.service.consultationOnly
                            ? 'Fee'
                            : 'Price from',
                        value: formatFee(appointment.service.price),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _InfoTile(
                        icon: Icons.person_outline_rounded,
                        label: 'Patient',
                        value: appointment.patient.name,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: _InfoTile(
                        icon: Icons.how_to_reg_outlined,
                        label: 'Visit',
                        value: appointment.visitType.label,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: appointment.clinicName ?? branding.clinicName,
                  value: appointment.clinicAddress ?? branding.address,
                ),
                if (showBookingId) ...[
                  const SizedBox(height: AppSpacing.md),
                  _InfoTile(
                    icon: Icons.confirmation_number_outlined,
                    label: 'Booking ID',
                    value: appointment.bookingId,
                  ),
                ],
                if (appointment.concern != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _InfoTile(
                    icon: Icons.notes_rounded,
                    label: 'Your concern',
                    value: appointment.concern!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BeforeVisitTips extends StatelessWidget {
  const BeforeVisitTips({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tips_and_updates_outlined,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text('Before your visit', style: textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 8),
          for (final tip in beforeVisitTips)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.aqua,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.bodySmall),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dashed line with half-circle notches, like a tear-off ticket.
class _TicketDivider extends StatelessWidget {
  const _TicketDivider();

  @override
  Widget build(BuildContext context) {
    const notch = 12.0;
    final background = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      height: notch * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: notch + 8,
            right: notch + 8,
            child: CustomPaint(painter: _DashPainter()),
          ),
          Positioned(
            left: -notch,
            top: 0,
            child: _Notch(color: background, radius: notch),
          ),
          Positioned(
            right: -notch,
            top: 0,
            child: _Notch(color: background, radius: notch),
          ),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dash = 6.0;
    const gap = 5.0;
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.5;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}

/// Confirmed / Completed / Missed / Cancelled pill.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      BookingStatus.confirmed => AppColors.success,
      BookingStatus.completed => colorScheme.primary,
      BookingStatus.missed => colorScheme.error,
      BookingStatus.cancelled => colorScheme.secondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
