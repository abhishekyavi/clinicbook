import 'package:material_ui/material_ui.dart';

import '../config/branding_scope.dart';
import '../data/clinic_backend.dart';
import '../data/demo_data.dart';
import '../models/patient.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/fade_slide_route.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_center.dart';
import 'home_screen.dart';
import 'otp_screen.dart';
import 'sign_in_screen.dart';

// Screen 2: the patient creates an account.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key, this.verifiedPhone});

  /// A phone number that already passed OTP on the sign-in screen but has no
  /// account here yet. It is pre-filled and not re-verified on submit.
  final String? verifiedPhone;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  static const _genders = ['Male', 'Female', 'Other'];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final _phoneController =
      TextEditingController(text: widget.verifiedPhone);
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _passwordController = TextEditingController();
  DateTime? _dateOfBirth;
  String? _gender;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillDemoData() {
    setState(() {
      _nameController.text = demoPatientName;
      _phoneController.text = demoPatientPhone;
      _emailController.text = demoPatientEmail;
      _setDateOfBirth(demoPatientDateOfBirth);
      _gender = demoPatientGender;
      _passwordController.text = demoPatientPassword;
    });
  }

  void _setDateOfBirth(DateTime date) {
    _dateOfBirth = date;
    _dobController.text = '${date.day} ${monthShort(date)} ${date.year}';
  }

  Future<void> _pickDateOfBirth() async {
    final today = ClinicScope.of(context).today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(1995, 1, 1),
      firstDate: DateTime(1920),
      lastDate: today,
      helpText: 'Select date of birth',
    );
    if (picked != null) {
      setState(() => _setDateOfBirth(picked));
    }
  }

  String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  String? _validateName(String? value) {
    final error = _required(value, 'Please enter your full name');
    if (error != null) {
      return error;
    }
    return value!.trim().length < 2 ? 'Name looks too short' : null;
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

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Please enter your email';
    }
    return RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$').hasMatch(email)
        ? null
        : 'Enter a valid email address';
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Please create a password';
    }
    if (password.length < 8 || !RegExp(r'\d').hasMatch(password)) {
      return 'Use at least 8 characters, including a number';
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      // Once errors are shown, keep them in sync with what the user enters.
      setState(() => _autovalidateMode = AutovalidateMode.always);
      return;
    }
    setState(() => _isSubmitting = true);
    final store = ClinicScope.of(context);
    final phone = _phoneController.text.trim();
    try {
      if (store.requiresOtp && phone != widget.verifiedPhone) {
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
      await store.register(
        Patient(
          name: _nameController.text.trim(),
          phone: phone,
          email: _emailController.text.trim(),
          dateOfBirth: _dateOfBirth!,
          gender: _gender!,
        ),
      );
    } on ClinicApiException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      fadeSlideRoute(const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final errorColor = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: _isSubmitting ? null : _fillDemoData,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Fill demo data'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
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
              autovalidateMode: _autovalidateMode,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Create your account', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Join ${BrandingScope.of(context).clinicShortName} to book dental visits in seconds.',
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: _validateName,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: _validatePhone,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _dobController,
                          readOnly: true,
                          onTap: _pickDateOfBirth,
                          decoration: const InputDecoration(
                            labelText: 'Date of birth',
                            prefixIcon: Icon(Icons.cake_outlined),
                            suffixIcon: Icon(Icons.calendar_month_outlined),
                          ),
                          validator: (value) => _required(
                            value,
                            'Please select your date of birth',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FormField<String>(
                          validator: (_) =>
                              _gender == null ? 'Please select a gender' : null,
                          builder: (field) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Gender', style: textTheme.labelLarge),
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<String>(
                                  segments: [
                                    for (final gender in _genders)
                                      ButtonSegment(
                                        value: gender,
                                        label: Text(gender),
                                      ),
                                  ],
                                  selected: _gender == null
                                      ? const <String>{}
                                      : {_gender!},
                                  emptySelectionAllowed: true,
                                  showSelectedIcon: false,
                                  onSelectionChanged: (selection) {
                                    setState(() {
                                      _gender = selection.isEmpty
                                          ? null
                                          : selection.first;
                                    });
                                    field.didChange(_gender);
                                  },
                                ),
                              ),
                              if (field.hasError)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 6,
                                    left: 12,
                                  ),
                                  child: Text(
                                    field.errorText!,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: errorColor,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          textInputAction: TextInputAction.done,
                          validator: _validatePassword,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Create Account',
                    isLoading: _isSubmitting,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pushReplacement(
                              fadeSlideRoute(const SignInScreen()),
                            ),
                    child: const Text('Already have an account? Sign in'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'By continuing you agree to our Terms of Service and '
                    'Privacy Policy.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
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
