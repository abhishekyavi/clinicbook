import 'package:material_ui/material_ui.dart';

import '../config/branding_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/fade_slide_route.dart';
import '../widgets/initials_avatar.dart';
import '../widgets/responsive_center.dart';
import '../widgets/tooth_icon.dart';
import 'create_account_screen.dart';
import 'sign_in_screen.dart';

// Screen 1: branding and the entry point into the demo.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _start(BuildContext context) {
    Navigator.of(context).push(fadeSlideRoute(const CreateAccountScreen()));
  }

  void _signIn(BuildContext context) {
    Navigator.of(context).push(fadeSlideRoute(const SignInScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Container(
        decoration:
            BoxDecoration(gradient: BrandingScope.of(context).heroGradient),
        child: Stack(
          children: [
            const Positioned(top: -80, right: -60, child: _Bubble(size: 240)),
            const Positioned(bottom: 120, left: -90, child: _Bubble(size: 200)),
            SafeArea(
              child: ResponsiveCenter(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: AppSpacing.md),
                            const _Logo(),
                            const Spacer(),
                            const SizedBox(height: AppSpacing.lg),
                            const Center(child: _HeroIllustration()),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              'Your brightest smile\nstarts here.',
                              style: textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Pain-aware treatments, modern equipment and a '
                              'dentist who listens. Book your visit in under a minute.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _Feature(
                                  icon: Icons.spa_outlined,
                                  label: 'Painless care',
                                ),
                                _Feature(
                                  icon: Icons.biotech_outlined,
                                  label: 'Modern tech',
                                ),
                                _Feature(
                                  icon: Icons.event_available_outlined,
                                  label: 'Easy booking',
                                ),
                              ],
                            ),
                            const Spacer(),
                            const SizedBox(height: AppSpacing.lg),
                            ElevatedButton(
                              onPressed: () => _start(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor:
                                    Theme.of(context).colorScheme.primary,
                              ),
                              child: const Text('Book a Visit'),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: () => _signIn(context),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('I already have an account'),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    final branding = BrandingScope.of(context);
    if (branding.logoAsset case final logo?) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Image.asset(
            logo,
            height: 44,
            semanticLabel: '${branding.clinicName}, ${branding.tagline}',
          ),
        ),
      );
    }
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child:
              ToothIcon(size: 28, color: Theme.of(context).colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                branding.clinicName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                branding.tagline,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  @override
  Widget build(BuildContext context) {
    final dentist = BrandingScope.of(context).dentist;
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 260,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          Container(
            width: 140,
            height: 140,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 30,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: dentist.photoAsset == null
                ? ToothIcon(size: 72, color: colorScheme.primary)
                : DoctorAvatar(
                    doctor: dentist,
                    size: 140,
                    borderColor: Colors.white,
                  ),
          ),
          Positioned(
            top: 18,
            left: 0,
            child: _FloatingBadge(
              icon: dentist.rating == null
                  ? Icons.workspace_premium_outlined
                  : Icons.star_rounded,
              iconColor:
                  dentist.rating == null ? colorScheme.primary : AppColors.star,
              label: dentist.rating == null
                  ? '${dentist.experienceYears}+ yrs experience'
                  : '${dentist.rating} rating',
            ),
          ),
          if (dentist.patientsTreated case final treated?)
            Positioned(
              bottom: 18,
              right: 0,
              child: _FloatingBadge(
                icon: Icons.sentiment_very_satisfied_rounded,
                iconColor: colorScheme.primary,
                label: '$treated happy smiles',
              ),
            ),
        ],
      ),
    );
  }
}

class _FloatingBadge extends StatelessWidget {
  const _FloatingBadge({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.07),
      ),
    );
  }
}
