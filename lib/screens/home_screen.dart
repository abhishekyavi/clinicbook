import 'package:material_ui/material_ui.dart';

import '../config/branding_scope.dart';
import '../data/clinic_backend.dart';
import '../models/appointment.dart';
import '../models/dental_service.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/fade_slide_route.dart';
import '../widgets/initials_avatar.dart';
import '../widgets/rating_stars.dart';
import '../widgets/responsive_center.dart';
import '../widgets/section_header.dart';
import '../widgets/service_card.dart';
import 'dentist_profile_screen.dart';
import 'my_bookings_screen.dart';
import 'service_detail_screen.dart';
import 'welcome_screen.dart';

// Home: meet the dentist, see an upcoming visit and browse dental services.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  ServiceCategory? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DentalService> get _filteredServices {
    final query = _searchController.text.trim().toLowerCase();
    return BrandingScope.of(context).services.where((service) {
      final matchesCategory =
          _category == null || service.category == _category;
      final matchesQuery = query.isEmpty ||
          service.name.toLowerCase().contains(query) ||
          service.summary.toLowerCase().contains(query) ||
          service.category.label.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  String _greeting(DateTime now) {
    if (now.hour < 12) {
      return 'Good morning';
    }
    if (now.hour < 17) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  void _openMyBookings() {
    Navigator.of(context).push(fadeSlideRoute(const MyBookingsScreen()));
  }

  void _showDemoMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You can sign back in any time with your phone number and the '
          'one-time code we send you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    await ClinicScope.of(context).logout();
    navigator.pushAndRemoveUntil(
      fadeSlideRoute(const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final clinicName = BrandingScope.of(context).clinicName;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Delete account?'),
          content: Text(
            'This will cancel any upcoming appointments and permanently remove '
            'your account and profile details from $clinicName. This action '
            'cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete account'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ClinicScope.of(context).deleteAccount();
      navigator.pushAndRemoveUntil(
        fadeSlideRoute(const WelcomeScreen()),
        (route) => false,
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Your account has been deleted.')),
        );
    } on ClinicApiException catch (e) {
      if (!mounted) {
        return;
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final store = ClinicScope.of(context);
    final patient = store.patient;
    // Briefly null while the home screen animates out after logging out.
    if (patient == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final textTheme = Theme.of(context).textTheme;
    final services = _filteredServices;
    final upcoming = store.nextAppointment;
    final upcomingCount = store.upcomingAppointments.length;

    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_greeting(store.clock())},',
                            style: textTheme.bodyMedium,
                          ),
                          Text(
                            patient.firstName,
                            style: textTheme.headlineSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.soft,
                      ),
                      child: IconButton(
                        tooltip: 'My Bookings',
                        onPressed: _openMyBookings,
                        icon: Badge.count(
                          count: upcomingCount,
                          isLabelVisible: upcomingCount > 0,
                          backgroundColor: colorScheme.secondary,
                          child: const Icon(Icons.event_note_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.soft,
                      ),
                      child: IconButton(
                        tooltip: 'Notifications',
                        onPressed: () {},
                        icon: Badge(
                          smallSize: 8,
                          backgroundColor: colorScheme.secondary,
                          child: Icon(Icons.notifications_none_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    PopupMenuButton<_AccountAction>(
                      tooltip: 'Account',
                      offset: const Offset(0, 52),
                      onSelected: (action) {
                        switch (action) {
                          case _AccountAction.logout:
                            _logout();
                          case _AccountAction.deleteAccount:
                            _deleteAccount();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem<_AccountAction>(
                          enabled: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                patient.name,
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(patient.phone, style: textTheme.bodySmall),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem<_AccountAction>(
                          value: _AccountAction.logout,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: Icon(Icons.logout_rounded),
                            title: Text('Log out'),
                          ),
                        ),
                        PopupMenuItem<_AccountAction>(
                          value: _AccountAction.deleteAccount,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: Icon(
                              Icons.delete_outline_rounded,
                              color: colorScheme.error,
                            ),
                            title: Text(
                              'Delete account',
                              style: TextStyle(color: colorScheme.error),
                            ),
                          ),
                        ),
                      ],
                      child: InitialsAvatar(
                        initials: patient.initials,
                        color: colorScheme.secondary,
                        size: 46,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (upcoming != null) ...[
                  _UpcomingAppointmentCard(
                    appointment: upcoming,
                    onViewAll: _openMyBookings,
                  ),
                  const SizedBox(height: 16),
                ],
                _DentistCard(
                  nextAvailable: store.nextAvailable,
                  today: store.today,
                  onTap: () => Navigator.of(context).push(
                    fadeSlideRoute(const DentistProfileScreen()),
                  ),
                ),
                const SizedBox(height: 16),
                _EmergencyBanner(
                  onCall: () => _showDemoMessage(
                    'Calling is not available in this demo.',
                  ),
                ),
                const SizedBox(height: 20),
                Text('Our dental services', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search treatments',
                    prefixIcon: const Icon(Icons.search_rounded),
                    fillColor: Colors.white,
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(_searchController.clear),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CategoryChip(
                        label: 'All',
                        selected: _category == null,
                        onSelected: () => setState(() => _category = null),
                      ),
                      for (final category in ServiceCategory.values.where(
                        (c) => BrandingScope.of(context)
                            .services
                            .any((s) => s.category == c),
                      ))
                        _CategoryChip(
                          label: category.label,
                          selected: _category == category,
                          onSelected: () =>
                              setState(() => _category = category),
                        ),
                    ],
                  ),
                ),
                SectionHeader(
                  title: 'Treatments',
                  trailing: '${services.length} found',
                ),
                if (services.isEmpty)
                  const _EmptyState()
                else
                  for (final service in services)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ServiceCard(
                        service: service,
                        onTap: () => Navigator.of(context).push(
                          fadeSlideRoute(
                            ServiceDetailScreen(service: service),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DentistCard extends StatelessWidget {
  const _DentistCard({
    required this.nextAvailable,
    required this.today,
    required this.onTap,
  });

  final DateTime? nextAvailable;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dentist = BrandingScope.of(context).dentist;
    final next = nextAvailable;
    final nextLabel = next == null
        ? 'Fully booked'
        : 'Next: ${isSameDay(next, addDays(today, 1)) ? 'Tomorrow' : weekdayShort(next)}, '
            '${formatTime(context, next)}';
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: BrandingScope.of(context).heroGradient,
        boxShadow: [
          BoxShadow(
            color:
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Meet your dentist',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    DoctorAvatar(
                      doctor: dentist,
                      size: 60,
                      hero: true,
                      borderColor: Colors.white,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dentist.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            dentist.credentials,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (dentist.rating case final rating?) ...[
                                RatingStars(rating: rating),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: Text(
                                  [
                                    if (dentist.rating case final rating?)
                                      '$rating',
                                    '${dentist.experienceYears} yrs',
                                  ].join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.event_available_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                nextLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'View profile',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmergencyBanner extends StatelessWidget {
  const _EmergencyBanner({required this.onCall});

  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: colorScheme.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .secondary
                .withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.emergency_outlined, color: colorScheme.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dental emergency?', style: textTheme.titleSmall),
                Text(
                  'Severe pain or a broken tooth? Call us now.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onCall,
            style: TextButton.styleFrom(foregroundColor: colorScheme.secondary),
            icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
            label: const Text('Call'),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        selected: selected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

enum _AccountAction { logout, deleteAccount }

class _UpcomingAppointmentCard extends StatelessWidget {
  const _UpcomingAppointmentCard({
    required this.appointment,
    required this.onViewAll,
  });

  final Appointment appointment;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Upcoming appointment',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(appointment.service.name, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                color: colorScheme.primary,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  formatDate(appointment.dateTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.access_time_rounded,
                color: colorScheme.primary,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                formatTime(context, appointment.dateTime),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 40,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text('No treatments found', style: textTheme.titleMedium),
          Text(
            'Try another name or category.',
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
