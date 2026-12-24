import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../models/appointment.dart';
import '../theme/app_theme.dart';
import '../widgets/booking_ticket.dart';
import '../widgets/fade_slide_route.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_center.dart';
import 'my_bookings_screen.dart';

// Screen 4: booking confirmation with a ticket-style summary.
class ConfirmationScreen extends StatefulWidget {
  const ConfirmationScreen({super.key, required this.appointment});

  final Appointment appointment;

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showDemoMessage(String action) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$action is not available in this demo.')),
      );
  }

  void _backToHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _viewMyBookings() {
    Navigator.of(context)
      ..popUntil((route) => route.isFirst)
      ..push(fadeSlideRoute(const MyBookingsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final content = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _backToHome();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ResponsiveCenter(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: _AnimatedCheck(animation: _controller)),
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: content,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.06),
                        end: Offset.zero,
                      ).animate(content),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Appointment Confirmed!',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.appointment.clinicName != null
                                ? 'Your visit with ${widget.appointment.doctor.name} '
                                    'at ${widget.appointment.clinicName} is booked. '
                                    'We will remind you a day before.'
                                : 'Your visit with ${widget.appointment.doctor.name} '
                                    'is booked. We will remind you a day before.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                'Booking ID  ${widget.appointment.bookingId}',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          BookingTicket(appointment: widget.appointment),
                          const SizedBox(height: AppSpacing.md),
                          const BeforeVisitTips(),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _showDemoMessage('Add to Calendar'),
                                  icon: const Icon(
                                    Icons.event_available_outlined,
                                    size: 18,
                                  ),
                                  label: const FittedBox(
                                    child: Text('Add to Calendar'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _showDemoMessage('Get Directions'),
                                  icon: const Icon(
                                    Icons.directions_outlined,
                                    size: 18,
                                  ),
                                  label: const FittedBox(
                                    child: Text('Get Directions'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Back to Home',
                            icon: Icons.home_rounded,
                            onPressed: _backToHome,
                          ),
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: _viewMyBookings,
                            icon: const Icon(Icons.event_note_rounded),
                            label: const Text('View My Bookings'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedCheck extends StatelessWidget {
  const _AnimatedCheck({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, 0.55, curve: Curves.elasticOut),
    );
    final stroke = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.25, 0.7, curve: Curves.easeOut),
    );
    return ScaleTransition(
      scale: scale,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.success.withValues(alpha: 0.12),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.success,
            boxShadow: [
              BoxShadow(
                color: AppColors.success.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: stroke,
            builder: (context, child) => CustomPaint(
              painter: _CheckPainter(progress: stroke.value),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.37);
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final PathMetric metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
