import 'package:material_ui/material_ui.dart';

import '../config/branding_scope.dart';
import '../data/clinic_backend.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fade_slide_route.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_center.dart';
import 'create_account_screen.dart';
import 'home_screen.dart';
import 'otp_screen.dart';

// Returning patients: phone number → one-time code → home. A phone with no
// account at this clinic is sent to the sign-up form with the number filled in.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String? _validatePhone(String? value) {
    final phone = value?.replaceAll(RegExp(r'[\s-]'), '') ?? '';
    if (phone.isEmpty) {
      return 'Please enter your phone number';
    }
    return RegExp(r'^\+?\d{10,15}$').hasMatch(phone)
        ? null
        : 'Enter a valid phone number';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSubmitting = true);
    final store = ClinicScope.of(context);
    final phone = _phoneController.text.trim();
    try {
      if (store.requiresOtp) {
        final challenge = await store.requestOtp(phone);
        if (!mounted) {
          return;
        }
        final verified = await Navigator.of(context).push<bool>(
          fadeSlideRoute(OtpScreen(phone: phone, challenge: challenge)),
        );
        if (verified != true) {
          if (mounted) {
            setState(() => _isSubmitting = false);
          }
          return;
        }
      }
      final patient = await store.signIn(phone);
      if (!mounted) {
        return;
      }
      if (patient == null) {
        setState(() => _isSubmitting = false);
        _showMessage(
          'No account found for $phone at this clinic. '
          'Create one to get started.',
        );
        Navigator.of(context).pushReplacement(
          fadeSlideRoute(CreateAccountScreen(verifiedPhone: phone)),
        );
        return;
      }
    } on ClinicApiException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showMessage(e.message);
      }
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      fadeSlideRoute(const HomeScreen()),
      (route) => false,
    );
  }

  void _createAccount() {
    Navigator.of(context).pushReplacement(
      fadeSlideRoute(const CreateAccountScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final store = ClinicScope.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Welcome back', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    store.requiresOtp
                        ? 'Enter the phone number you registered with '
                            '${BrandingScope.of(context).clinicShortName}. '
                            "We'll text you a one-time code."
                        : 'Enter the phone number you registered with '
                            '${BrandingScope.of(context).clinicShortName}.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: AppShadows.soft,
                    ),
                    child: TextFormField(
                      controller: _phoneController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Phone number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: _validatePhone,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: store.requiresOtp ? 'Send code' : 'Sign in',
                    icon: store.requiresOtp
                        ? Icons.sms_outlined
                        : Icons.login_rounded,
                    isLoading: _isSubmitting,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: _isSubmitting ? null : _createAccount,
                    child: const Text('New here? Create an account'),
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
