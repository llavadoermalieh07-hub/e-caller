import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:telnyx_webrtc/telnyx_webrtc.dart';
import 'package:telnyx_webrtc/utils/logging/log_level.dart';

const Color kEcallerPink = Color(0xFFEC4899);
const Color kEcallerPurple = Color(0xFF8B5CF6);
const Color kEcallerPlum = Color(0xFF5B355F);
const Color kEcallerPlumLight = Color(0xFF71466F);
const Color kEcallerBg = Color(0xFFF7F3FA);
const Color kEcallerBorder = Color(0xFFeadff0);
/// Deep link Supabase returns to after Google sign-in on Android/iOS.
/// Must also be added in Supabase Dashboard → Authentication → URL
/// Configuration → Redirect URLs, and as an intent-filter in
/// android/app/src/main/AndroidManifest.xml (see android test plan).
const String kMobileAuthRedirect = 'com.ecaller.app://login-callback';
const String kSupportEmail = 'ermaliehva.2026@gmail.com';
const String kSupportNumber = '+639659015578';
const String kSupabaseUrl = 'https://zgylucxrtlibehptxrzi.supabase.co';
const String kSupabasePublishableKey =
    'sb_publishable_Hx1pZx-0zofzWwwQL50QQQ_T_Tgvchj';

SupabaseClient get supabase => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: kSupabaseUrl,
    publishableKey: kSupabasePublishableKey,
  );
  runApp(const EcallerApp());
}

/// Where a signed-in user should land: straight home when a saved profile
/// exists, otherwise onboarding to create one.
Future<Widget> destinationForUser(User user) async {
  final profile = await supabase
      .from('profiles')
      .select()
      .eq('id', user.id)
      .maybeSingle();
  final metadata = user.userMetadata ?? const <String, dynamic>{};
  final metaName = (metadata['full_name'] ?? metadata['name'] ?? '')
      .toString()
      .trim();
  final photoUrl = (metadata['avatar_url'] ?? metadata['picture'] ?? '')
      .toString()
      .trim();
  final fallbackName = metaName.isNotEmpty
      ? metaName
      : (user.email ?? 'User').split('@').first;
  final accountType = (profile?['account_type'] ?? '').toString().trim();
  if (profile != null && accountType.isNotEmpty) {
    final savedName = (profile['display_name'] ?? '').toString().trim();
    return EcallerHome(
      userName: (savedName.isNotEmpty && savedName != 'Business' && savedName != 'Personal') ? savedName : fallbackName,
      accountType: accountType,
      photoUrl: photoUrl,
    );
  }
  return OnboardingPage(
    initialName: fallbackName,
    photoUrl: photoUrl,
    email: user.email ?? '',
  );
}

/// Checks for a saved session on app start (session persistence).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<Widget> _destination = _checkSession();

  Future<Widget> _checkSession() async {
    final user = supabase.auth.currentUser;
    if (user == null) return const LoginPage();
    try {
      return await destinationForUser(user);
    } catch (_) {
      return const LoginPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _destination,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EcallerLogo(size: 96),
                  SizedBox(height: 20),
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Loading E-Caller...'),
                ],
              ),
            ),
          );
        }
        return snapshot.data ?? const LoginPage();
      },
    );
  }
}

class EcallerApp extends StatelessWidget {
  const EcallerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'E-Caller',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kEcallerBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kEcallerPurple,
          primary: kEcallerPurple,
          secondary: kEcallerPink,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kEcallerBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kEcallerBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kEcallerPurple, width: 1.6),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kEcallerPurple,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class EcallerLogo extends StatelessWidget {
  const EcallerLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/e-caller-logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [kEcallerPink, kEcallerPurple]),
            ),
            child: Icon(
              Icons.headset_mic,
              color: Colors.white,
              size: size * 0.52,
            ),
          );
        },
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _continueGuest() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const OnboardingPage(initialName: 'Guest'),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _goToDestination(User user) async {
    final destination = await destinationForUser(user);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  Future<void> _googleLogin() async {
    setState(() => _loading = true);
    try {
      await supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : kMobileAuthRedirect,
      );
      // On web the browser redirects to Google and back; AuthGate picks up
      // the session when the app reloads.
    } on AuthException catch (error) {
      if (mounted) {
        _showMessage(
          'Google sign-in is not ready yet (${error.message}). '
          'Use email and password for now.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Google sign-in is not ready yet. Use email and password for now.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!email.contains('@')) {
      _showMessage('Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      _showMessage('Password must be at least 6 characters.');
      return;
    }
    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        final response = await supabase.auth.signUp(
          email: email,
          password: password,
        );
        if (response.session == null) {
          if (mounted) {
            _showMessage(
              'Account created. Check your email to confirm, then log in.',
            );
            setState(() => _isSignUp = false);
          }
          return;
        }
        if (response.user != null) await _goToDestination(response.user!);
      } else {
        final response = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (response.user != null) await _goToDestination(response.user!);
      }
    } on AuthException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage('Could not connect. Check your internet and try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF7FB), Color(0xFFF3EAFF)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const EcallerLogo(size: 112),
                      const SizedBox(height: 16),
                      const Text(
                        'E-Caller',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Your cloud phone system for calls, SMS, recordings and AI summaries.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _googleLogin,
                          icon: const Icon(Icons.g_mobiledata, size: 28),
                          label: const Text('Continue with Google'),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('or'),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                      ),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'you@example.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          hintText: 'Enter your password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(_isSignUp ? 'Create account' : 'Login'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(
                          _isSignUp
                              ? 'Already have an account? Login'
                              : 'New to E-Caller? Create account',
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _loading ? null : _continueGuest,
                          child: const Text('Continue as Guest (preview)'),
                        ),
                      ),
                      const Text(
                        'Use your Google account or email to continue.',
                        style: TextStyle(color: Colors.black45, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.initialName,
    this.photoUrl = '',
    this.email = '',
    this.switchToBusiness = false,
  });

  final String initialName;
  final String photoUrl;
  final String email;
  final bool switchToBusiness;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final TextEditingController _nameController;
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _idNumberController = TextEditingController();
  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _companyNumberController = TextEditingController();
  final TextEditingController _licenseController = TextEditingController();
  String _country = 'Philippines';
  bool _licenseUploaded = false;
  late String _accountType = widget.switchToBusiness ? 'Business' : 'Personal';
  String _idType = 'National ID';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _idNumberController.dispose();
    _companyNameController.dispose();
    _companyNumberController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  bool _saving = false;

  Future<void> _finish({bool skipVerification = false}) async {
    if (!skipVerification && _accountType == 'Business' &&
        (_companyNameController.text.trim().isEmpty ||
            _companyNumberController.text.trim().isEmpty ||
            _licenseController.text.trim().isEmpty ||
            !_licenseUploaded)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Complete Business Verification first: company name, company number, license number, and uploaded license.',
          ),
        ),
      );
      return;
    }
    final name = _accountType == 'Business'
        ? (_companyNameController.text.trim().isEmpty ? 'Business' : _companyNameController.text.trim())
        : (_nameController.text.trim().isEmpty ? 'Guest' : _nameController.text.trim());
    final user = supabase.auth.currentUser;
    if (user != null) {
      setState(() => _saving = true);
      try {
        await supabase.from('profiles').upsert({
          'id': user.id,
          'email': widget.email.isNotEmpty ? widget.email : user.email,
          'display_name': name,
          'account_type': _accountType,
          'company_name': _companyNameController.text.trim(),
          'company_number': _companyNumberController.text.trim(),
          'country': _country,
        });
      } catch (_) {
        if (mounted) {
          setState(() => _saving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not save your profile. Make sure the database '
                'tables are set up, then try again.',
              ),
            ),
          );
        }
        return;
      }
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => EcallerHome(userName: name, accountType: _accountType, photoUrl: widget.photoUrl),
      ),
      (_) => false,
    );
  }

  Widget _choiceCard(String title, String subtitle, IconData icon) {
    final selected = _accountType == title;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _accountType = title),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFAF5FF) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? kEcallerPurple : kEcallerBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: kEcallerPurple),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: EcallerLogo(size: 78)),
                    const SizedBox(height: 16),
                    Text(
                      widget.switchToBusiness ? 'Switch to Business' : 'Set up your E-Caller account',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.switchToBusiness
                        ? 'Complete Business Verification to unlock Team & Agents. You can switch back to Personal anytime in Settings.'
                        : 'Choose how you will use E-Caller. Picked the wrong one? You can switch anytime later in Settings.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 22),
                    if (!widget.switchToBusiness)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _choiceCard(
                          'Personal',
                          'Just for you: one user, your own virtual number, calls and SMS. No team.',
                          Icons.person_outline,
                        ),
                        const SizedBox(width: 14),
                        _choiceCard(
                          'Business',
                          'For a company: team & agents, shared numbers and IVR routing. Business verification required.',
                          Icons.business_outlined,
                        ),
                      ],
                    ),
                    if (_accountType == 'Personal') ...[
                    const SizedBox(height: 18),
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number',
                        hintText: '+63 9XX XXX XXXX',
                        prefixIcon: Icon(Icons.phone_android_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _idType,
                      decoration: const InputDecoration(
                        labelText: 'Government ID type',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'National ID',
                          child: Text('National ID'),
                        ),
                        DropdownMenuItem(
                          value: 'Passport',
                          child: Text('Passport'),
                        ),
                        DropdownMenuItem(
                          value: "Driver's License",
                          child: Text("Driver's License"),
                        ),
                        DropdownMenuItem(value: 'UMID', child: Text('UMID')),
                        DropdownMenuItem(value: 'Other', child: Text('Other')),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _idType = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _idNumberController,
                      decoration: const InputDecoration(
                        labelText: 'Government ID number',
                        hintText: 'Enter only when required',
                      ),
                    ),
                    ],
                    if (_accountType == 'Business') ...[
                      const SizedBox(height: 18),
                      const Text('Business verification', style: TextStyle(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 12),
                      TextField(controller: _companyNameController, decoration: const InputDecoration(labelText: 'Company name', prefixIcon: Icon(Icons.business_outlined))),
                      const SizedBox(height: 14),
                      TextField(controller: _companyNumberController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Company number', prefixIcon: Icon(Icons.phone_outlined))),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _country,
                        decoration: const InputDecoration(labelText: 'Country'),
                        items: const ['Philippines','United States','Canada','United Kingdom','Australia','Other'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) { if (v != null) setState(() => _country = v); },
                      ),
                      const SizedBox(height: 14),
                      TextField(controller: _licenseController, decoration: InputDecoration(labelText: _country == 'United States' ? 'EIN / Business license number' : 'Business license / registration number', prefixIcon: const Icon(Icons.verified_outlined))),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _licenseUploaded = true),
                        icon: Icon(_licenseUploaded ? Icons.check_circle_outline : Icons.upload_file_outlined),
                        label: Text(_licenseUploaded ? 'Business license attached' : 'Upload business license'),
                      ),
                    ],
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _saving ? null : () => _finish(),
                      child: Text(widget.switchToBusiness ? 'Switch to Business' : 'Continue to Dashboard'),
                    ),
                    if (_accountType == 'Business')
                      TextButton(
                        onPressed: _saving ? null : () => _finish(skipVerification: true),
                        child: const Text('Skip verification for now'),
                      ),
                    if (widget.switchToBusiness)
                      TextButton(
                        onPressed: _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Business accounts must provide a valid business license for verification.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black45, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Phase 3: real calling (Telnyx WebRTC) and SMS readiness.
///
/// Secrets rule: the Telnyx API key NEVER goes in this app or in git.
/// - Voice: the app logs in to Telnyx with a SIP credential or a short-lived
///   JWT token. For local testing these can be passed at build/run time with
///   --dart-define (see PHASE3.md). In production a Supabase Edge Function
///   will mint the JWT server-side so no long-lived secret ships in the app.
/// - SMS: sending goes through a Supabase Edge Function named `send-sms`
///   that holds the Telnyx API key server-side (see
///   supabase/functions/send-sms and PHASE3.md). If the function is not
///   deployed yet the call fails and SMS is saved as "not_sent" honestly.
/// ---------------------------------------------------------------------------
const String kTelnyxSipUser = String.fromEnvironment('TELNYX_SIP_USER');
const String kTelnyxSipPassword =
    String.fromEnvironment('TELNYX_SIP_PASSWORD');
const String kTelnyxToken = String.fromEnvironment('TELNYX_TOKEN');
const String kTelnyxCallerNumber =
    String.fromEnvironment('TELNYX_CALLER_NUMBER');
// The send-sms Edge Function is the SMS backend; no dart-define needed.
// Override with --dart-define=TELNYX_SMS_BACKEND_READY=false to disable.
const bool kTelnyxSmsBackendReady =
    bool.fromEnvironment('TELNYX_SMS_BACKEND_READY', defaultValue: true);

const String kTelnyxNotConfiguredMessage =
    'Calling is not set up yet. Buy a US number in Telnyx, create a SIP '
    'connection, then add the credential as explained in PHASE3.md. '
    'No call was made and no balance was charged.';

const String kSmsNotConfiguredMessage =
    'SMS is not set up yet, so this message was saved but NOT sent. '
    'It will send once the Telnyx number and SMS backend are ready '
    '(see PHASE3.md).';

enum CallPhase {
  idle,
  connecting,
  ringing,
  inCall,
  incoming,
  ended,
  notConfigured,
  error,
}

class CallEvent {
  const CallEvent(this.phase, {this.number = '', this.message = ''});

  final CallPhase phase;
  final String number;
  final String message;
}

/// Voice calling abstraction so the UI never talks to the SDK directly.
abstract class CallingService {
  bool get isConfigured;
  String get callerNumber;
  String get sipUser;
  Stream<CallEvent> get events;

  /// Non-secret settings (caller number, SIP username) may also come from
  /// the user's Supabase `telnyx_settings` row.
  void updateConfig({String? callerNumber, String? sipUser, String? sipPassword});

  Future<void> connect();
  Future<void> call(
    String destination, {
    required String callerName,
    required String callerNumber,
  });
  Future<void> answer({required String callerName});
  Future<void> decline();
  Future<void> hangUp();
  void setMuted(bool muted);
  void setHold(bool hold);
  void setSpeaker(bool speaker);
  void dispose();
}

/// Real Telnyx WebRTC implementation (Android / iOS / Web).
class TelnyxCallingService implements CallingService {
  TelnyxCallingService()
    : _sipUser = kTelnyxSipUser,
      _sipPassword = kTelnyxSipPassword,
      _callerNumber = kTelnyxCallerNumber;

  final TelnyxClient _client = TelnyxClient();
  final StreamController<CallEvent> _events =
      StreamController<CallEvent>.broadcast();
  Call? _call;
  IncomingInviteParams? _invite;
  String _sipUser;
  String _sipPassword;
  String _callerNumber;
  bool _connectStarted = false;
  Completer<void>? _ready;

  @override
  String get callerNumber => _callerNumber;

  @override
  String get sipUser => _sipUser;

  @override
  bool get isConfigured =>
      _callerNumber.trim().isNotEmpty &&
      (kTelnyxToken.isNotEmpty ||
          (_sipUser.trim().isNotEmpty && _sipPassword.isNotEmpty));

  @override
  Stream<CallEvent> get events => _events.stream;

  @override
  void updateConfig({String? callerNumber, String? sipUser, String? sipPassword}) {
    if (callerNumber != null && callerNumber.trim().isNotEmpty) {
      _callerNumber = callerNumber.trim();
    }
    if (sipUser != null && sipUser.trim().isNotEmpty) {
      _sipUser = sipUser.trim();
    }
    if (sipPassword != null && sipPassword.isNotEmpty) {
      _sipPassword = sipPassword;
    }
    // New settings must reconnect from scratch; a stuck or failed login
    // attempt must never block the next try.
    _connectStarted = false;
    _ready = null;
    try {
      _client.disconnect();
    } catch (_) {}
  }

  void _emit(CallPhase phase, {String number = '', String message = ''}) {
    if (!_events.isClosed) {
      _events.add(CallEvent(phase, number: number, message: message));
    }
  }

  void _attachCallState(Call call) {
    // The SDK ships a placeholder callback; overriding it is the
    // documented way to observe call state.
    call.callHandler.onCallStateChanged = (state) {
      switch (state) {
        case CallState.connecting:
        case CallState.newCall:
          _emit(CallPhase.connecting);
        case CallState.ringing:
          _emit(CallPhase.ringing);
        case CallState.active:
          _emit(CallPhase.inCall);
        case CallState.held:
          _emit(CallPhase.inCall, message: 'On hold');
        case CallState.done:
        case CallState.dropped:
          _emit(CallPhase.ended);
        case CallState.error:
          _emit(CallPhase.error, message: 'The call could not be completed.');
        case CallState.reconnecting:
        case CallState.renegotiation:
          _emit(CallPhase.connecting, message: 'Reconnecting...');
      }
    };
  }

  @override
  Future<void> connect() async {
    if (!isConfigured) {
      _emit(CallPhase.notConfigured, message: kTelnyxNotConfiguredMessage);
      return;
    }
    if (_connectStarted) return;
    _connectStarted = true;
    _ready = Completer<void>();
    _client.onSocketErrorReceived = (TelnyxSocketError error) {
      _connectStarted = false;
      _emit(
        CallPhase.error,
        message:
            'Telnyx error ${error.errorCode}: ${error.errorMessage}',
      );
    };
    _client.onSocketMessageReceived = (TelnyxMessage message) {
      switch (message.socketMethod) {
        case SocketMethod.clientReady:
        case SocketMethod.login:
          if (!(_ready?.isCompleted ?? true)) _ready?.complete();
          _emit(CallPhase.idle, message: 'Connected to Telnyx.');
        case SocketMethod.invite:
          _invite = message.message.inviteParams;
          _emit(
            CallPhase.incoming,
            number: _invite?.callerIdNumber ?? 'Unknown number',
          );
        case SocketMethod.ringing:
          _emit(CallPhase.ringing);
        case SocketMethod.answer:
          _emit(CallPhase.inCall);
        case SocketMethod.bye:
          _emit(CallPhase.ended);
      }
    };
    try {
      if (kTelnyxToken.isNotEmpty) {
        _client.connectWithToken(
          TokenConfig(
            sipToken: kTelnyxToken,
            sipCallerIDName: 'E-Caller',
            sipCallerIDNumber: _callerNumber,
            logLevel: LogLevel.all,
            debug: true,
          ),
        );
      } else {
        _client.connectWithCredential(
          CredentialConfig(
            sipUser: _sipUser,
            sipPassword: _sipPassword,
            sipCallerIDName: 'E-Caller',
            sipCallerIDNumber: _callerNumber,
            logLevel: LogLevel.all,
            debug: true,
          ),
        );
      }
    } catch (_) {
      _connectStarted = false;
      _emit(
        CallPhase.error,
        message: 'Could not connect to Telnyx. Check the SIP credential.',
      );
    }
  }

  @override
  Future<void> call(
    String destination, {
    required String callerName,
    required String callerNumber,
  }) async {
    if (!isConfigured) {
      _emit(CallPhase.notConfigured, message: kTelnyxNotConfiguredMessage);
      return;
    }
    _emit(CallPhase.connecting, number: destination);
    await connect();
    try {
      await _ready?.future.timeout(const Duration(seconds: 15));
    } catch (_) {
      // Reset so pressing Call again (or saving Telnyx Setup again) makes a
      // fresh login attempt instead of waiting on the dead one forever.
      _connectStarted = false;
      _ready = null;
      try {
        _client.disconnect();
      } catch (_) {}
      _emit(
        CallPhase.error,
        message: 'Telnyx did not become ready. Open Telnyx Setup, check the '
            'SIP username and password, then try again.',
      );
      return;
    }
    _call = _client.newInvite(
      callerName,
      callerNumber.isNotEmpty ? callerNumber : _callerNumber,
      destination,
      'ecaller',
    );
    _attachCallState(_call!);
  }

  @override
  Future<void> answer({required String callerName}) async {
    final invite = _invite;
    if (invite == null) return;
    _emit(CallPhase.connecting, number: invite.callerIdNumber ?? '');
    _call = _client.acceptCall(
      invite,
      callerName,
      _callerNumber,
      'ecaller',
    );
    _attachCallState(_call!);
    _invite = null;
  }

  @override
  Future<void> decline() async {
    final invite = _invite;
    _invite = null;
    if (invite?.callID != null) {
      _client.getCallOrNull(invite!.callID!)?.endCall();
    } else {
      _call?.endCall();
    }
    _emit(CallPhase.ended);
  }

  @override
  Future<void> hangUp() async {
    _call?.endCall();
    _call = null;
  }

  @override
  void setMuted(bool muted) => _call?.setMuteState(muted);

  @override
  void setHold(bool hold) {
    final call = _call;
    if (call != null && call.onHold != hold) call.onHoldUnholdPressed();
  }

  @override
  void setSpeaker(bool speaker) => _call?.enableSpeakerPhone(speaker);

  @override
  void dispose() {
    _client.disconnect();
    _events.close();
  }
}

/// SMS abstraction. Real sending must go through a backend that holds the
/// Telnyx API key; the app itself never sends SMS directly.
abstract class MessagingService {
  bool get isConfigured;
  Future<bool> sendSms({
    required String to,
    required String from,
    required String text,
  });
}

class SupabaseMessagingService implements MessagingService {
  String lastError = '';
  @override
  bool get isConfigured => kTelnyxSmsBackendReady;

  @override
  Future<bool> sendSms({
    required String to,
    required String from,
    required String text,
  }) async {
    if (!isConfigured) return false;
    try {
      final res = await supabase.functions.invoke(
        'send-sms',
        body: {'to': to, 'from': from, 'text': text},
      );
      final data = res.data;
      if (data is Map && data['ok'] == true) return true;
      lastError = 'SMS error: ${data is Map ? data['error'] : data}';
      return false;
    } on FunctionException catch (e) {
      final details = e.details;
      lastError =
          'SMS error ${e.status}: ${details is Map ? details['error'] : details}';
      return false;
    } catch (e) {
      lastError = 'SMS error: $e';
      return false;
    }
  }
}

class NavItem {
  const NavItem(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;
}

class Plan {
  const Plan({
    required this.name,
    required this.price,
    required this.unit,
    required this.features,
    this.popular = false,
  });

  final String name;
  final double price;
  final String unit;
  final List<String> features;
  final bool popular;
}

class BillingItem {
  const BillingItem({
    required this.description,
    required this.amount,
    required this.method,
    required this.reference,
    required this.date,
  });

  final String description;
  final double amount;
  final String method;
  final String reference;
  final String date;
}

class CallItem {
  const CallItem({
    required this.name,
    required this.number,
    required this.type,
    required this.time,
    required this.duration,
    required this.recorded,
    this.id = '',
    this.createdAt,
  });

  final String id;
  final DateTime? createdAt;
  final String name;
  final String number;
  final String type;
  final String time;
  final String duration;
  final bool recorded;
}

class EcallerHome extends StatefulWidget {
  const EcallerHome({
    super.key,
    required this.userName,
    required this.accountType,
    this.photoUrl = '',
  });

  final String userName;
  final String accountType;
  final String photoUrl;

  @override
  State<EcallerHome> createState() => _EcallerHomeState();
}

class _EcallerHomeState extends State<EcallerHome> {
  bool _showSipPassword = false;

  static const List<NavItem> _navItems = [
    NavItem('Dashboard', 'Welcome to E-Caller', Icons.dashboard_outlined),
    NavItem('Callbox', 'Calls, SMS and voicemail', Icons.inbox_outlined),
    NavItem('Dialer', 'Make a call', Icons.dialpad_outlined),
    NavItem('My Numbers', 'Your virtual phone numbers', Icons.tag_outlined),
    NavItem('Contacts', 'People you call and message', Icons.contacts_outlined),
    NavItem(
      'Recordings',
      'Audio, transcripts and AI summaries',
      Icons.mic_outlined,
    ),
    NavItem(
      'Call History',
      'Your recent call activity',
      Icons.history_outlined,
    ),
    NavItem(
      'Plans & Billing',
      'GCash and Visa/Mastercard only',
      Icons.receipt_long_outlined,
    ),
    NavItem(
      'Team & Agents',
      'People who can answer calls',
      Icons.groups_outlined,
    ),
    NavItem(
      'IVR & Routing',
      'Route callers to the right team',
      Icons.account_tree_outlined,
    ),
    NavItem(
      'Analytics',
      'Call and message performance',
      Icons.bar_chart_outlined,
    ),
    NavItem(
      'Settings',
      'Notifications, recording and AI',
      Icons.settings_outlined,
    ),
    NavItem('Support & FAQ', 'Get help with E-Caller', Icons.help_outline),
  ];

  final TextEditingController _quickDialController = TextEditingController();
  final TextEditingController _dialController = TextEditingController();
  final TextEditingController _contactSearchController =
      TextEditingController();
  final TextEditingController _transcriptSearchController =
      TextEditingController();
  final TextEditingController _callboxSearchController =
      TextEditingController();
  String _historyFilter = 'All';
  final List<Map<String, String>> _chatMessages = [];
  final TextEditingController _replyController = TextEditingController();
  final TextEditingController _smsNumberController = TextEditingController();
  // Number whose SMS conversation is open in Callbox; null = message list.
  String? _openConversationNumber;
  final TextEditingController _conversationReplyController =
      TextEditingController();
  // New-inbound-SMS notifications: ids already seen, and unread id -> sender.
  // The first successful load is the baseline, so old messages never notify.
  Timer? _smsPollTimer;
  bool _smsBaselineLoaded = false;
  final Set<String> _seenIncomingIds = {};
  final Map<String, String> _unreadIncoming = {};
  int get _unreadSmsCount => _unreadIncoming.length;
  final CallingService _calling = TelnyxCallingService();
  final MessagingService _messaging = SupabaseMessagingService();
  StreamSubscription<CallEvent>? _callSub;
  CallPhase _callPhase = CallPhase.idle;
  String _callDirection = 'Outgoing';
  String _incomingNumber = '';
  bool _callConnected = false;
  bool _callLogged = true;
  bool _freeSupportCall = false;
  // Real voicemail: Telnyx native voicemail -> voicemail-webhook Edge
  // Function -> public.voicemails + private Storage bucket "voicemails".
  final List<Map<String, String>> _voicemails = [];
  bool _voicemailBaselineLoaded = false;
  final Set<String> _seenVoicemailIds = {};
  int get _unreadVoicemailCount =>
      _voicemails.where((v) => v['heard'] != 'true').length;
  // Missed calls from today that she has not seen yet. Opening Call
  // History moves the watermark to now, so those missed calls stop
  // counting; a missed call after that counts again. The watermark
  // (not call ids) is used so a locally logged missed call replaced
  // by its database row on reload is never counted twice.
  static DateTime _startOfToday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _missedCallsSeenAt = _startOfToday();
  int get _unseenMissedCallCount => _calls
      .where(
        (c) =>
            c.type == 'Missed' &&
            c.createdAt != null &&
            c.createdAt!.isAfter(_missedCallsSeenAt),
      )
      .length;
  int get _unreadCount =>
      _unreadSmsCount + _unreadVoicemailCount + _unseenMissedCallCount;
  final AudioPlayer _voicemailPlayer = AudioPlayer();
  String? _playingVoicemailId;
  String? _loadingVoicemailId;
  bool _voicemailIsPlaying = false;
  Duration _voicemailPosition = Duration.zero;
  Duration? _voicemailDuration;
  StreamSubscription<PlayerState>? _voicemailStateSub;
  StreamSubscription<Duration>? _voicemailPositionSub;
  StreamSubscription<Duration?>? _voicemailDurationSub;
  // Real call recordings: Telnyx native recording -> recordings-sync
  // Edge Function -> public.recordings + private bucket "recordings",
  // transcript from Telnyx Speech-to-Text.
  final List<Map<String, String>> _recordings = [];
  bool _syncingRecordings = false;
  final Set<String> _summarizingIds = {};
  final AudioPlayer _recordingPlayer = AudioPlayer();
  String? _playingRecordingId;
  String? _loadingRecordingId;
  bool _recordingIsPlaying = false;
  Duration _recordingPosition = Duration.zero;
  Duration? _recordingDuration;
  StreamSubscription<PlayerState>? _recordingStateSub;
  StreamSubscription<Duration>? _recordingPositionSub;
  StreamSubscription<Duration?>? _recordingDurationSub;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  final List<int> _pageHistory = [];
  List<int> get _visibleNavIndexes => [
    for (var i = 0; i < _navItems.length; i++)
      if (widget.accountType == 'Business' || _navItems[i].title != 'Team & Agents') i,
  ];
  List<String> get _assignmentOptions => widget.accountType == 'Business'
      ? const ['Main line', 'Support', 'Sales', 'Unassigned']
      : const ['Main line', 'Unassigned'];
  String _effectiveAssignment(Map<String, String> number) =>
      _assignmentOptions.contains(number['assigned'])
          ? number['assigned']!
          : 'Main line';
  double _balance = 0;
  String _planCountry = 'international';
  bool _autoRecord = true;
  bool _autoTranscribe = true;
  bool _aiSummaries = true;
  bool _notifications = true;
  bool _sound = true;
  bool _muted = false;
  bool _onHold = false;
  bool _speaker = false;
  bool _recordingCall = false;
  String _language = 'English';
  String _callFrom = '';
  final Map<String, String> _ivrRouting = {
    'Press 1': 'Sales Team',
    'Press 2': 'Support Team',
    'Press 3': 'Billing',
    'After hours': 'Voicemail',
  };
  final List<Map<String, String>> _invitedAgents = [];

  String _activeCallNumber = '';
  int _callSeconds = 0;
  Timer? _callTimer;

  final List<BillingItem> _billing = [];
  final List<CallItem> _calls = [];

  final List<Map<String, String>> _numbers = [];

  final List<Map<String, String>> _contacts = [];

  static const Map<String, List<Plan>> _plans = {
    'international': [
      Plan(
        name: 'Pay As You Go',
        price: 0.99,
        unit: '/min',
        features: [
          'No monthly fee',
          'Pay only when calling',
          'Call recording included',
          'Best for testing',
        ],
      ),
      Plan(
        name: 'Starter',
        price: 11.99,
        unit: '/month',
        popular: true,
        features: [
          '1 free US/CA/UK number',
          '200 outbound + 200 inbound minutes',
          '100 SMS',
          r'$1 testing credit',
          'Call recording',
        ],
      ),
      Plan(
        name: 'Advance',
        price: 29.99,
        unit: '/month',
        features: [
          '1 free US/CA/UK number',
          '1,000 outbound + 1,000 inbound minutes',
          '500 SMS',
          'Auto call recording',
          'Advanced features',
        ],
      ),
      Plan(
        name: 'Max',
        price: 44.99,
        unit: '/month',
        features: [
          '1 free US/CA/UK number',
          'Unlimited calling, fair use 3,000 minutes',
          '1,000 SMS',
          'Auto recording + unlimited storage',
          'All features',
        ],
      ),
    ],
    'philippines': [
      Plan(
        name: 'Pay As You Go',
        price: 1.49,
        unit: '/min',
        features: [
          'No monthly fee',
          'Pay only when calling',
          'Best for testing',
        ],
      ),
      Plan(
        name: 'Monthly',
        price: 14.99,
        unit: '/month',
        popular: true,
        features: ['1 PH number', '200 minutes', 'Call recording'],
      ),
      Plan(
        name: 'Yearly',
        price: 149.99,
        unit: '/year',
        features: [
          '1 PH number',
          '200 minutes/month',
          'Call recording',
          'Free 2 months',
        ],
      ),
    ],
  };

  @override
  void initState() {
    super.initState();
    _callSub = _calling.events.listen(_onCallEvent);
    _loadPhase3Data();
    // While the app is open, check for new inbound SMS every 30 seconds.
    _smsPollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _pollNewSms();
      _pollVoicemails();
      _pollMissedCalls();
    });
    _voicemailStateSub = _voicemailPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _voicemailIsPlaying = state.playing;
        if (state.processingState == ProcessingState.completed) {
          _playingVoicemailId = null;
          _voicemailPosition = Duration.zero;
        }
      });
    });
    _voicemailPositionSub = _voicemailPlayer.positionStream.listen((pos) {
      if (mounted) setState(() => _voicemailPosition = pos);
    });
    _voicemailDurationSub = _voicemailPlayer.durationStream.listen((dur) {
      if (mounted) setState(() => _voicemailDuration = dur);
    });
    _recordingStateSub = _recordingPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _recordingIsPlaying = state.playing;
        if (state.processingState == ProcessingState.completed) {
          _playingRecordingId = null;
          _recordingPosition = Duration.zero;
        }
      });
    });
    _recordingPositionSub = _recordingPlayer.positionStream.listen((pos) {
      if (mounted) setState(() => _recordingPosition = pos);
    });
    _recordingDurationSub = _recordingPlayer.durationStream.listen((dur) {
      if (mounted) setState(() => _recordingDuration = dur);
    });
  }

  User? get _user => supabase.auth.currentUser;

  // Replaces the message list from database rows and notifies about any
  // incoming SMS not seen before (toast + unread badge), except on the
  // first load, which only sets the baseline.
  void _applyMessages(List<dynamic> rows) {
    final loaded = <Map<String, String>>[
      for (final row in rows)
        {
          'id': '${row['id'] ?? ''}',
          'body': '${row['body'] ?? ''}',
          'to': '${row['to_number'] ?? ''}',
          'from': '${row['from_number'] ?? ''}',
          'direction': '${row['direction'] ?? 'outgoing'}',
          'status': '${row['status'] ?? 'sent'}',
        },
    ];
    // Keep a just-sent local entry until its database row shows up.
    final localOnly = _chatMessages.where(
      (message) =>
          (message['id'] ?? '').isEmpty &&
          !loaded.any(
            (row) =>
                row['direction'] == message['direction'] &&
                row['to'] == message['to'] &&
                row['body'] == message['body'],
          ),
    );
    final newIncoming = <Map<String, String>>[];
    for (final message in loaded) {
      if (message['direction'] != 'incoming') continue;
      final id = message['id'] ?? '';
      if (id.isEmpty || _seenIncomingIds.contains(id)) continue;
      _seenIncomingIds.add(id);
      if (!_smsBaselineLoaded) continue;
      // Already looking at this conversation: it is read, no badge/toast.
      if (_selectedIndex == 1 &&
          _openConversationNumber == (message['from'] ?? '').trim()) {
        continue;
      }
      _unreadIncoming[id] = (message['from'] ?? '').trim();
      newIncoming.add(message);
    }
    _smsBaselineLoaded = true;
    if (!mounted) return;
    setState(() {
      _chatMessages
        ..clear()
        ..addAll([...localOnly, ...loaded]);
    });
    if (newIncoming.isNotEmpty && _notifications) {
      final latest = newIncoming.first['from'];
      _toast(
        newIncoming.length == 1
            ? 'New SMS from $latest'
            : '${newIncoming.length} new SMS, latest from $latest',
      );
    }
  }

  Future<void> _pollNewSms() async {
    final user = _user;
    if (user == null) return; // Guest preview has no real SMS.
    try {
      final messages = await supabase
          .from('messages')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      if (mounted) _applyMessages(messages);
    } catch (_) {
      // Offline or schema not ready; next poll tries again.
    }
  }

  // Replaces the voicemail list from database rows and notifies about
  // any voicemail not seen before (toast; the badge counts unheard
  // voicemails), except on the first load, which only sets the baseline.
  void _applyVoicemails(List<dynamic> rows) {
    final loaded = <Map<String, String>>[
      for (final row in rows)
        {
          'id': '${row['id'] ?? ''}',
          'from': '${row['from_number'] ?? ''}',
          'to': '${row['to_number'] ?? ''}',
          'recording_path': '${row['recording_path'] ?? ''}',
          'recording_url': '${row['recording_url'] ?? ''}',
          'duration': '${row['duration_seconds'] ?? ''}',
          'heard': '${row['heard'] ?? false}',
          'status': '${row['status'] ?? ''}',
          'created_at': '${row['created_at'] ?? ''}',
        },
    ];
    final newOnes = <Map<String, String>>[];
    for (final vm in loaded) {
      final id = vm['id'] ?? '';
      if (id.isEmpty || _seenVoicemailIds.contains(id)) continue;
      _seenVoicemailIds.add(id);
      if (!_voicemailBaselineLoaded) continue;
      newOnes.add(vm);
    }
    _voicemailBaselineLoaded = true;
    if (!mounted) return;
    setState(() {
      _voicemails
        ..clear()
        ..addAll(loaded);
    });
    if (newOnes.isNotEmpty && _notifications) {
      final latest = newOnes.first['from'];
      _toast(
        newOnes.length == 1
            ? 'New voicemail from $latest'
            : '${newOnes.length} new voicemails, latest from $latest',
      );
    }
  }

  Future<void> _pollVoicemails() async {
    final user = _user;
    if (user == null) return; // Guest preview has no real voicemail.
    try {
      final rows = await supabase
          .from('voicemails')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      if (mounted) _applyVoicemails(rows);
    } catch (_) {
      // Voicemails table not created yet (schema.sql not re-run) or
      // offline; Callbox simply shows no voicemail. Next poll retries.
    }
  }

  Future<void> _markVoicemailHeard(Map<String, String> vm) async {
    if (vm['heard'] == 'true') return;
    setState(() => vm['heard'] = 'true');
    final id = vm['id'] ?? '';
    if (id.isEmpty) return;
    try {
      await supabase.from('voicemails').update({'heard': true}).eq('id', id);
    } catch (_) {
      // Heard state stays correct on this device; database catches up
      // on the next successful update.
    }
  }

  Future<void> _playVoicemail(Map<String, String> vm) async {
    final id = vm['id'] ?? '';
    if (_playingVoicemailId == id && id.isNotEmpty) {
      if (_voicemailIsPlaying) {
        await _voicemailPlayer.pause();
      } else {
        await _voicemailPlayer.play();
      }
      return;
    }
    setState(() => _loadingVoicemailId = id);
    try {
      var url = '';
      final path = vm['recording_path'] ?? '';
      if (path.isNotEmpty) {
        url = await supabase.storage
            .from('voicemails')
            .createSignedUrl(path, 3600);
      } else {
        // Honest fallback: only the Telnyx link was stored; it may expire.
        url = vm['recording_url'] ?? '';
      }
      if (url.isEmpty) {
        _toast('No recording saved for this voicemail.');
        return;
      }
      await _voicemailPlayer.setUrl(url);
      if (!mounted) return;
      setState(() {
        _playingVoicemailId = id;
        _voicemailPosition = Duration.zero;
      });
      await _markVoicemailHeard(vm);
      await _voicemailPlayer.play();
    } catch (e) {
      _toast('Could not play this voicemail: $e');
    } finally {
      if (mounted) setState(() => _loadingVoicemailId = null);
    }
  }

  Future<void> _deleteVoicemail(Map<String, String> vm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete voicemail?'),
        content: Text(
          'Delete the voicemail from ${vm['from']}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final id = vm['id'] ?? '';
    if (_playingVoicemailId == id) {
      await _voicemailPlayer.stop();
      if (mounted) setState(() => _playingVoicemailId = null);
    }
    setState(() => _voicemails.removeWhere((v) => v['id'] == id));
    try {
      final path = vm['recording_path'] ?? '';
      if (path.isNotEmpty) {
        await supabase.storage.from('voicemails').remove([path]);
      }
      if (id.isNotEmpty) {
        await supabase.from('voicemails').delete().eq('id', id);
      }
      _toast('Voicemail deleted.');
    } catch (e) {
      _toast('Voicemail removed here, but delete failed: $e');
      _pollVoicemails();
    }
  }


  // --- Real call recordings ---
  Future<void> _pollRecordings() async {
    final user = _user;
    if (user == null) return;
    try {
      final rows = await supabase
          .from('recordings')
          .select()
          .eq('user_id', user.id)
          .order('recorded_at', ascending: false)
          .limit(100);
      if (!mounted) return;
      setState(() {
        _recordings
          ..clear()
          ..addAll([
            for (final row in rows)
              {
                'id': '${row['id'] ?? ''}',
                'direction': '${row['direction'] ?? ''}',
                'from': '${row['from_number'] ?? ''}',
                'to': '${row['to_number'] ?? ''}',
                'recording_path': '${row['recording_path'] ?? ''}',
                'duration': '${row['duration_seconds'] ?? ''}',
                'transcript': '${row['transcript'] ?? ''}',
                'transcript_status': '${row['transcript_status'] ?? ''}',
                'ai_summary': '${row['ai_summary'] ?? ''}',
                'summary_status': '${row['summary_status'] ?? 'none'}',
                'status': '${row['status'] ?? ''}',
                'recorded_at': '${row['recorded_at'] ?? row['created_at'] ?? ''}',
              },
          ]);
      });
    } catch (_) {
      // Recordings table not created yet (schema.sql not re-run) or
      // offline; Recordings page shows its empty state honestly.
    }
  }

  // Asks the recordings-sync Edge Function to import new Telnyx
  // recordings and transcribe them. Honest toast on failure (for
  // example when the function is not deployed yet).
  Future<void> _syncRecordings({bool quiet = false}) async {
    if (_user == null || _syncingRecordings) return;
    _syncingRecordings = true;
    if (mounted) setState(() {});
    try {
      final res = await supabase.functions.invoke(
        'recordings-sync',
        body: {'action': 'sync', 'transcribe': _autoTranscribe},
      );
      final data = res.data;
      await _pollRecordings();
      if (!quiet && mounted) {
        if (data is Map && data['ok'] == true) {
          final imported = data['imported'] ?? 0;
          _toast(
            imported == 0
                ? 'No new recordings in Telnyx yet.'
                : '$imported new recording(s) saved.',
          );
        } else {
          _toast(
            'Recording sync failed: ${data is Map ? data['error'] : data}',
          );
        }
      }
    } on FunctionException catch (e) {
      if (!quiet && mounted) {
        final details = e.details;
        _toast(
          'Recording sync failed: '
          '${details is Map ? details['error'] : details ?? 'Error ${e.status}'}',
        );
      }
    } catch (e) {
      if (!quiet && mounted) _toast('Recording sync failed: $e');
    } finally {
      _syncingRecordings = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _transcribeRecording(Map<String, String> rec) async {
    final id = rec['id'] ?? '';
    if (id.isEmpty || _syncingRecordings) return;
    _syncingRecordings = true;
    if (mounted) setState(() => rec['transcript_status'] = 'pending');
    try {
      final res = await supabase.functions.invoke(
        'recordings-sync',
        body: {'action': 'transcribe', 'recording_id': id},
      );
      final data = res.data;
      await _pollRecordings();
      if (mounted) {
        _toast(
          data is Map && data['transcript_status'] == 'done'
              ? 'Transcript ready.'
              : 'Transcription failed. Try again.',
        );
      }
    } catch (e) {
      if (mounted) _toast('Transcription failed: $e');
      await _pollRecordings();
    } finally {
      _syncingRecordings = false;
      if (mounted) setState(() {});
    }
  }

  // Asks the summarize-recording Edge Function (Gemini) to summarize
  // this recording's transcript. Honest toast when the function or
  // its GEMINI_API_KEY secret is not set up yet.
  Future<void> _summarizeRecording(Map<String, String> rec) async {
    final id = rec['id'] ?? '';
    if (id.isEmpty || _summarizingIds.contains(id)) return;
    _summarizingIds.add(id);
    if (mounted) setState(() => rec['summary_status'] = 'pending');
    try {
      final res = await supabase.functions.invoke(
        'summarize-recording',
        body: {'recording_id': id},
      );
      final data = res.data;
      await _pollRecordings();
      if (mounted) {
        if (data is Map && data['summary_status'] == 'done') {
          _toast('AI summary ready.');
        } else {
          _toast(
            'AI summary failed: '
            '${data is Map ? data['error'] ?? 'try again' : 'try again'}',
          );
        }
      }
    } on FunctionException catch (e) {
      if (mounted) {
        final details = e.details;
        _toast(
          'AI summary failed: '
          '${details is Map ? details['error'] : details ?? 'Error ${e.status}'}',
        );
      }
      await _pollRecordings();
    } catch (e) {
      if (mounted) _toast('AI summary failed: $e');
      await _pollRecordings();
    } finally {
      _summarizingIds.remove(id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _playRecording(Map<String, String> rec) async {
    final id = rec['id'] ?? '';
    if (_playingRecordingId == id && id.isNotEmpty) {
      if (_recordingIsPlaying) {
        await _recordingPlayer.pause();
      } else {
        await _recordingPlayer.play();
      }
      return;
    }
    setState(() => _loadingRecordingId = id);
    try {
      final path = rec['recording_path'] ?? '';
      if (path.isEmpty) {
        _toast('No audio saved for this recording yet.');
        return;
      }
      final url = await supabase.storage
          .from('recordings')
          .createSignedUrl(path, 3600);
      await _recordingPlayer.setUrl(url);
      if (!mounted) return;
      setState(() {
        _playingRecordingId = id;
        _recordingPosition = Duration.zero;
      });
      await _recordingPlayer.play();
    } catch (e) {
      _toast('Could not play this recording: $e');
    } finally {
      if (mounted) setState(() => _loadingRecordingId = null);
    }
  }

  Future<void> _deleteRecording(Map<String, String> rec) async {
    final other = rec['direction'] == 'incoming' ? rec['from'] : rec['to'];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording?'),
        content: Text(
          'Delete the recording of your call with $other, including '
          'its transcript? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final id = rec['id'] ?? '';
    if (_playingRecordingId == id) {
      await _recordingPlayer.stop();
      if (mounted) setState(() => _playingRecordingId = null);
    }
    setState(() => _recordings.removeWhere((r) => r['id'] == id));
    try {
      final path = rec['recording_path'] ?? '';
      if (path.isNotEmpty) {
        await supabase.storage.from('recordings').remove([path]);
      }
      if (id.isNotEmpty) {
        await supabase.from('recordings').delete().eq('id', id);
      }
      _toast('Recording deleted.');
    } catch (e) {
      _toast('Recording removed here, but delete failed: $e');
      _pollRecordings();
    }
  }

  // Picks up missed calls logged since the last check (for example
  // from another signed-in session) so the Callbox missed-call count
  // and badge stay current while the app is open.
  Future<void> _pollMissedCalls() async {
    final user = _user;
    if (user == null) return; // Guest preview has no real calls.
    try {
      final rows = await supabase
          .from('calls')
          .select()
          .eq('user_id', user.id)
          .eq('direction', 'missed')
          .order('created_at', ascending: false)
          .limit(100);
      if (!mounted) return;
      final fresh = <CallItem>[];
      for (final row in rows) {
        final id = '${row['id'] ?? ''}';
        if (id.isEmpty || _calls.any((c) => c.id == id)) continue;
        final createdAt = DateTime.tryParse(
          '${row['created_at'] ?? ''}',
        )?.toLocal();
        final number = '${row['from_number'] ?? ''}';
        // Skip the database copy of a missed call this session already
        // logged locally (same number, moments apart).
        final alreadyLocal = _calls.any(
          (c) =>
              c.type == 'Missed' &&
              c.number == number &&
              c.createdAt != null &&
              createdAt != null &&
              c.createdAt!.difference(createdAt).inMinutes.abs() < 2,
        );
        if (alreadyLocal) continue;
        fresh.add(
          CallItem(
            id: id,
            createdAt: createdAt,
            name: 'Missed Call',
            number: number,
            type: 'Missed',
            time: '${row['created_at'] ?? ''}'.length >= 16
                ? '${row['created_at']}'.substring(0, 16)
                : 'Earlier',
            duration: _formatTime(
              (row['duration_seconds'] as num?)?.toInt() ?? 0,
            ),
            recorded: row['recording_url'] != null,
          ),
        );
      }
      if (fresh.isEmpty) return;
      final unseen = fresh
          .where(
            (c) =>
                c.createdAt != null &&
                c.createdAt!.isAfter(_missedCallsSeenAt),
          )
          .toList();
      setState(() {
        _calls.insertAll(0, fresh);
        // Already looking at Call History: these are seen.
        if (_selectedIndex == 6) _missedCallsSeenAt = DateTime.now();
      });
      if (unseen.isNotEmpty && _selectedIndex != 6 && _notifications) {
        _toast(
          unseen.length == 1
              ? 'Missed call from ${unseen.first.number}.'
              : '${unseen.length} missed calls.',
        );
      }
    } catch (_) {
      // Offline or schema not ready; next poll tries again.
    }
  }

  Future<void> _loadPhase3Data({bool refreshOnly = false}) async {
    final user = _user;
    if (user == null) return; // Guest preview stays local-only.
    try {
      final contacts = await supabase
          .from('contacts')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      final calls = await supabase
          .from('calls')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      final messages = await supabase
          .from('messages')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      final numbers = await supabase
          .from('virtual_numbers')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      final ivr = await supabase
          .from('ivr_settings')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
      final telnyx = await supabase
          .from('telnyx_settings')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _contacts
          ..clear()
          ..addAll([
            for (final row in contacts)
              {
                'id': '${row['id'] ?? ''}',
                'name': '${row['name'] ?? ''}',
                'number': '${row['phone'] ?? ''}',
                'note': '${row['note'] ?? 'Contact'}',
              },
          ]);
        _calls
          ..clear()
          ..addAll([
            for (final row in calls)
              CallItem(
                id: '${row['id'] ?? ''}',
                createdAt: DateTime.tryParse(
                  '${row['created_at'] ?? ''}',
                )?.toLocal(),
                name: '${row['direction'] ?? ''}' == 'incoming'
                    ? 'Incoming Call'
                    : '${row['direction'] ?? ''}' == 'missed'
                    ? 'Missed Call'
                    : 'Outgoing Call',
                number:
                    '${row['direction'] ?? ''}' == 'outgoing'
                        ? '${row['to_number'] ?? ''}'
                        : '${row['from_number'] ?? ''}',
                type: switch ('${row['direction'] ?? ''}') {
                  'incoming' => 'Incoming',
                  'missed' => 'Missed',
                  _ => 'Outgoing',
                },
                time: '${row['created_at'] ?? ''}'.length >= 16
                    ? '${row['created_at']}'.substring(0, 16)
                    : 'Earlier',
                duration: _formatTime(
                  (row['duration_seconds'] as num?)?.toInt() ?? 0,
                ),
                recorded: row['recording_url'] != null,
              ),
          ]);
        _numbers
          ..clear()
          ..addAll([
            for (final row in numbers)
              {
                'id': '${row['id'] ?? ''}',
                'number': (row['phone_number'] ?? '').toString().isEmpty
                    ? 'Number request pending'
                    : '${row['phone_number']}',
                'country': '${row['country'] ?? ''}',
                'status': '${row['status'] ?? 'Pending'}',
                'assigned': '${row['assigned_to'] ?? 'Main line'}',
                'order_id': '${row['telnyx_order_id'] ?? ''}',
                'cost': row['monthly_cost'] == null
                    ? ''
                    : '${row['monthly_cost']}',
              },
          ]);
        if (ivr != null) {
          _ivrRouting['Press 1'] = '${ivr['press_1'] ?? _ivrRouting['Press 1']}';
          _ivrRouting['Press 2'] = '${ivr['press_2'] ?? _ivrRouting['Press 2']}';
          _ivrRouting['Press 3'] = '${ivr['press_3'] ?? _ivrRouting['Press 3']}';
          _ivrRouting['After hours'] =
              '${ivr['after_hours'] ?? _ivrRouting['After hours']}';
        }
      });
      _applyMessages(messages);
      await _pollVoicemails();
      await _pollRecordings();
      // A Callbox refresh must not touch the live Telnyx connection:
      // updateConfig disconnects, and the SIP password is memory-only.
      if (telnyx != null && !refreshOnly) {
        _calling.updateConfig(
          callerNumber: '${telnyx['caller_number'] ?? ''}',
          sipUser: '${telnyx['sip_username'] ?? ''}',
        );
        final caller = _calling.callerNumber;
        if (caller.isNotEmpty && mounted) {
          setState(() => _callFrom = caller);
        }
      }
      if (_calling.isConfigured && !refreshOnly) {
        await _calling.connect();
      }
    } catch (_) {
      // Tables may not exist yet if the updated schema.sql has not been
      // run. The app keeps working locally; PHASE3.md says to run it.
    }
  }

  void _onCallEvent(CallEvent event) {
    if (!mounted) return;
    switch (event.phase) {
      case CallPhase.incoming:
        setState(() {
          _callPhase = CallPhase.incoming;
          _incomingNumber = event.number;
          _callDirection = 'Incoming';
          _callLogged = false;
          _callConnected = false;
          _callSeconds = 0;
        });
      case CallPhase.connecting:
      case CallPhase.ringing:
        if (_activeCallNumber.isNotEmpty ||
            _callPhase == CallPhase.incoming) {
          setState(() => _callPhase = event.phase);
        }
      case CallPhase.inCall:
        setState(() {
          _callPhase = CallPhase.inCall;
          _callConnected = true;
          if (_activeCallNumber.isEmpty) {
            _activeCallNumber = _incomingNumber;
          }
        });
        _callTimer?.cancel();
        _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _callSeconds++);
        });
      case CallPhase.ended:
        _finishCall(remoteEnded: true);
      case CallPhase.notConfigured:
        _toast(event.message.isEmpty
            ? kTelnyxNotConfiguredMessage
            : event.message);
      case CallPhase.error:
        _toast(event.message.isEmpty ? 'Call failed.' : event.message);
        _finishCall(remoteEnded: true);
      case CallPhase.idle:
        if (event.message.isNotEmpty) _toast(event.message);
    }
  }

  Future<void> _logCallToSupabase({
    required String direction,
    required String number,
    required int durationSeconds,
    required String status,
  }) async {
    final user = _user;
    if (user == null) return;
    try {
      await supabase.from('calls').insert({
        'user_id': user.id,
        'direction': direction,
        'from_number': direction == 'outgoing'
            ? _calling.callerNumber
            : number,
        'to_number': direction == 'outgoing'
            ? number
            : _calling.callerNumber,
        'duration_seconds': durationSeconds,
        'status': status,
      });
    } catch (_) {
      // Schema not updated yet; the local history entry still shows.
    }
  }

  void _finishCall({bool remoteEnded = false}) {
    if (_callLogged) {
      if (mounted && _callPhase == CallPhase.incoming) {
        setState(() => _callPhase = CallPhase.idle);
      }
      return;
    }
    _callLogged = true;
    _callTimer?.cancel();
    final number = _activeCallNumber.isNotEmpty
        ? _activeCallNumber
        : _incomingNumber;
    final seconds = _callSeconds;
    final wasConnected = _callConnected;
    final direction = _callDirection;
    final missed = direction == 'Incoming' && !wasConnected;
    final status = missed
        ? 'missed'
        : wasConnected
        ? 'completed'
        : 'cancelled';
    var cost = 0.0;
    if (wasConnected && !_freeSupportCall && seconds > 0) {
      final minutes = seconds <= 60 ? 1 : (seconds / 60).ceil();
      final isPhilippines =
          number.replaceAll(' ', '').startsWith('+63');
      final rate = isPhilippines ? 1.49 : 0.99;
      cost = minutes * rate > _balance ? _balance : minutes * rate;
    }
    if (!mounted) return;
    setState(() {
      _balance -= cost;
      if (number.isNotEmpty) {
        _calls.insert(
          0,
          CallItem(
            createdAt: DateTime.now(),
            name: missed
                ? 'Missed Call'
                : direction == 'Incoming'
                ? 'Incoming Call'
                : 'Outgoing Call',
            number: number,
            type: missed ? 'Missed' : direction,
            time: 'Just now',
            duration: _formatTime(seconds),
            recorded: _autoRecord && wasConnected,
          ),
        );
      }
      _activeCallNumber = '';
      _incomingNumber = '';
      _callSeconds = 0;
      _callPhase = CallPhase.idle;
      _callConnected = false;
      _freeSupportCall = false;
    });
    _logCallToSupabase(
      direction: missed
          ? 'missed'
          : direction == 'Incoming'
          ? 'incoming'
          : 'outgoing',
      number: number,
      durationSeconds: seconds,
      status: status,
    );
    if (wasConnected && _autoRecord) {
      Future.delayed(const Duration(seconds: 8), () {
        if (mounted) _syncRecordings(quiet: true);
      });
      Future.delayed(const Duration(seconds: 25), () {
        if (mounted) _syncRecordings(quiet: true);
      });
    }
    if (wasConnected) {
      _toast(
        cost > 0
            ? 'Call ended. Charge: ${_money(cost)}'
            : 'Call ended.',
      );
    } else if (missed) {
      _toast('Missed call from $number.');
    }
  }

  @override
  void dispose() {
    _quickDialController.dispose();
    _dialController.dispose();
    _contactSearchController.dispose();
    _transcriptSearchController.dispose();
    _callboxSearchController.dispose();
    _voicemailStateSub?.cancel();
    _voicemailPositionSub?.cancel();
    _voicemailDurationSub?.cancel();
    _voicemailPlayer.dispose();
    _recordingStateSub?.cancel();
    _recordingPositionSub?.cancel();
    _recordingDurationSub?.cancel();
    _recordingPlayer.dispose();
    _callTimer?.cancel();
    _smsPollTimer?.cancel();
    _replyController.dispose();
    _smsNumberController.dispose();
    _conversationReplyController.dispose();
    _callSub?.cancel();
    _calling.dispose();
    super.dispose();
  }

  String _money(double value) => '\$${value.toStringAsFixed(2)}';

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectPage(int index) {
    if (index != _selectedIndex) _pageHistory.add(_selectedIndex);
    setState(() {
      _selectedIndex = index;
      // Opening Call History means today's missed calls are seen.
      if (index == 6) _missedCallsSeenAt = DateTime.now();
    });
    // Opening Callbox reloads SMS/calls from Supabase, so a text that
    // just arrived shows without refreshing the whole browser page.
    if (index == 1) _loadPhase3Data(refreshOnly: true);
    // Opening Recordings imports any new Telnyx recordings.
    if (index == 5) _syncRecordings(quiet: true);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  void _goBack() {
    if (_pageHistory.isEmpty) return;
    setState(() {
      _selectedIndex = _pageHistory.removeLast();
      if (_selectedIndex == 6) _missedCallsSeenAt = DateTime.now();
    });
  }

  Future<void> _openPayment({Plan? plan}) async {
    final result = await Navigator.of(context).push<PaymentResult>(
      MaterialPageRoute(builder: (_) => PaymentPage(plan: plan)),
    );
    if (result == null || !mounted) return;
    if (_selectedIndex != 2) _pageHistory.add(_selectedIndex);
    setState(() {
      _selectedIndex = 2;
      if (result.isLoad) _balance += result.amount;
      _billing.insert(
        0,
        BillingItem(
          description: result.description,
          amount: result.amount,
          method: result.method,
          reference: result.reference,
          date: DateTime.now().toString().substring(0, 16),
        ),
      );
    });
  }

  String _formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  /// Android/iOS need runtime microphone permission before a WebRTC call;
  /// on web the browser asks by itself, so this is a no-op there.
  Future<bool> _ensureMicPermission() async {
    if (kIsWeb) return true;
    final status = await Permission.microphone.request();
    if (status.isGranted) return true;
    _toast(
      'Microphone permission is needed for calls. '
      'Allow it in your phone Settings → Apps → E-Caller.',
    );
    return false;
  }

  Future<void> _startCall(
    String number, {
    bool freeSupportCall = false,
  }) async {
    if (!await _ensureMicPermission()) return;
    final cleanNumber = number.trim();
    if (cleanNumber.isEmpty) {
      _toast('Enter a phone number first.');
      return;
    }
    if (!_calling.isConfigured) {
      // Honest state: no number/credential yet, so no fake call.
      _toast(kTelnyxNotConfiguredMessage);
      return;
    }
    if (!freeSupportCall && _balance <= 0) {
      _toast('You need load before making a call.');
      _openPayment();
      return;
    }
    if (_selectedIndex != 2) _pageHistory.add(_selectedIndex);
    setState(() {
      _selectedIndex = 2;
      _dialController.text = cleanNumber;
      _activeCallNumber = cleanNumber;
      _callDirection = 'Outgoing';
      _callPhase = CallPhase.connecting;
      _callConnected = false;
      _callLogged = false;
      _freeSupportCall = freeSupportCall;
      _callSeconds = 0;
      _muted = false;
      _onHold = false;
      _speaker = false;
      _recordingCall = _autoRecord;
    });
    await _calling.call(
      cleanNumber,
      callerName: widget.userName,
      callerNumber: _callFrom,
    );
  }

  Future<void> _answerIncoming() async {
    if (!await _ensureMicPermission()) return;
    setState(() {
      _activeCallNumber = _incomingNumber;
      _callPhase = CallPhase.connecting;
      if (_selectedIndex != 2) _pageHistory.add(_selectedIndex);
      _selectedIndex = 2;
    });
    await _calling.answer(callerName: widget.userName);
  }

  Future<void> _declineIncoming() async {
    await _calling.decline();
    _finishCall();
  }

  Future<void> _endCall() async {
    await _calling.hangUp();
    _finishCall();
  }

  String get _callStatusLabel => switch (_callPhase) {
    CallPhase.connecting => 'Connecting...',
    CallPhase.ringing => 'Ringing...',
    CallPhase.inCall => _onHold ? 'On hold' : 'In call',
    CallPhase.incoming => 'Incoming call',
    _ => '',
  };

  Widget _sidebar({bool inDrawer = false}) {
    return Container(
      width: 286,
      color: kEcallerPlum,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
              child: Row(
                children: [
                  const EcallerLogo(size: 54),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'E-Caller',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Cloud Phone',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  if (inDrawer)
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _selectPage(2),
                  icon: const Icon(Icons.add_call),
                  label: const Text('New Call'),
                  style: FilledButton.styleFrom(backgroundColor: kEcallerPink),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: _visibleNavIndexes.length,
                itemBuilder: (context, visibleIndex) {
                  final index = _visibleNavIndexes[visibleIndex];
                  final item = _navItems[index];
                  final selected = index == _selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -3),
                      minTileHeight: 38,
                      selected: selected,
                      selectedTileColor: Colors.white24,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                      leading: Badge(
                        isLabelVisible: index == 1 && _unreadCount > 0,
                        label: Text('$_unreadCount'),
                        backgroundColor: kEcallerPink,
                        child: Icon(
                          item.icon,
                          color: selected ? Colors.white : Colors.white70,
                        ),
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onTap: () => _selectPage(index),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Balance',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          _money(_balance),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => _openPayment(),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: kEcallerPlum,
                            ),
                            child: const Text('Add Load'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: kEcallerPink,
                        backgroundImage: widget.photoUrl.isEmpty ? null : NetworkImage(widget.photoUrl),
                        child: widget.photoUrl.isNotEmpty ? null : Text(
                          widget.userName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${widget.accountType} account',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Logout',
                        onPressed: () async {
                          try {
                            await supabase.auth.signOut();
                          } catch (_) {
                            // Guest preview has no session; still log out.
                          }
                          if (!context.mounted) return;
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.logout, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageShell(Widget child) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: child,
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, String detail) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
            ),
            Text(detail, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _callTile(CallItem call) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFF3EAFF),
          child: Text(call.name.substring(0, 1)),
        ),
        title: Text(
          call.name,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text('${call.number} · ${call.time}'),
        trailing: Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(label: Text(call.type)),
            Chip(label: Text(call.duration)),
            if (call.recorded ||
                _recordings.any(
                  (r) =>
                      (r['direction'] == 'incoming' ? r['from'] : r['to']) ==
                      call.number,
                ))
              const Chip(label: Text('Recorded')),
            IconButton(
              tooltip: 'Call back',
              onPressed: () => _startCall(call.number),
              icon: const Icon(Icons.call, color: kEcallerPurple),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardPage() {
    final phMinutes = (_balance / 1.49).floor();
    final intlMinutes = (_balance / 0.99).floor();
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                colors: [Color(0xFF4B294F), kEcallerPlumLight, kEcallerPurple],
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 20,
              runSpacing: 18,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CURRENT BALANCE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      _money(_balance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _balance > 0
                          ? 'Estimated $phMinutes minutes to Philippines or $intlMinutes minutes to US/Canada/UK.'
                          : 'Add load to see your estimated calling minutes.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton(
                      onPressed: () => _openPayment(),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: kEcallerPlum,
                      ),
                      child: const Text('Add Load'),
                    ),
                    OutlinedButton(
                      onPressed: () => _selectPage(7),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                      ),
                      child: const Text('Choose Plan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 560
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: columns == 1 ? 2.4 : 1.45,
                children: [
                  _statCard('Calls', '${_calls.length}', '${_calls.where((c) => c.type != 'Missed').length} answered · ${_calls.where((c) => c.type == 'Missed').length} missed'),
                  _statCard('Virtual numbers', '${_numbers.length}', 'Active numbers'),
                  _statCard('SMS', '${_chatMessages.length}', 'Messages in Callbox'),
                  widget.accountType == 'Business' ? _statCard('Team', '${_invitedAgents.length + 1}', 'Owner and invited agents') : _statCard('Account', 'Personal', 'Single user'),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final quickDial = Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Quick Dial',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(
                              _autoRecord
                                  ? 'Auto-record on'
                                  : 'Auto-record off',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _quickDialController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                hintText: 'Enter phone number',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton(
                            onPressed: () =>
                                _startCall(_quickDialController.text),
                            child: const Text('Call'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton(
                            onPressed: () => _selectPage(1),
                            child: const Text('Open Callbox'),
                          ),
                          OutlinedButton(
                            onPressed: () => _selectPage(3),
                            child: const Text('My Numbers'),
                          ),
                          OutlinedButton(
                            onPressed: () => _selectPage(5),
                            child: const Text('Recordings'),
                          ),
                          if (widget.accountType == 'Business')
                            OutlinedButton(
                              onPressed: () => _selectPage(8),
                              child: const Text('Team & Agents'),
                            ),
                          OutlinedButton(
                            onPressed: () => _selectPage(7),
                            child: const Text('Plans & Billing'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
              final attention = Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Needs your attention',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(_balance > 0 ? 'Balance is ready for calls' : 'Add load to start calling'),
                        trailing: TextButton(onPressed: () => _openPayment(), child: const Text('Add Load')),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(_numbers.isEmpty ? 'No virtual number yet' : '${_numbers.length} virtual number(s) active'),
                        trailing: TextButton(onPressed: () => _selectPage(3), child: const Text('Open')),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(_autoRecord ? 'Auto-record is on' : 'Auto-record is off'),
                        trailing: TextButton(onPressed: () => _selectPage(5), child: const Text('Recordings')),
                      ),
                    ],
                  ),
                ),
              );
              if (constraints.maxWidth > 820) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: quickDial),
                    const SizedBox(width: 16),
                    Expanded(child: attention),
                  ],
                );
              }
              return Column(
                children: [quickDial, const SizedBox(height: 16), attention],
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent calls',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              TextButton(
                onPressed: () => _selectPage(6),
                child: const Text('View all'),
              ),
            ],
          ),
          if (_calls.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No calls yet.'),
              ),
            ),
          ..._calls
              .take(3)
              .map(
                (call) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _callTile(call),
                ),
              ),
        ],
      ),
    );
  }

  // The other party of an SMS: sender for incoming, recipient for outgoing.
  String _conversationNumberOf(Map<String, String> message) =>
      (message['direction'] == 'incoming'
              ? message['from'] ?? ''
              : message['to'] ?? '')
          .trim();

  Widget _conversationPage(String number) {
    // _chatMessages is newest first; a conversation reads oldest first.
    final thread = _chatMessages
        .where((message) => _conversationNumberOf(message) == number)
        .toList()
        .reversed
        .toList();
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: () =>
                    setState(() => _openConversationNumber = null),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back to Callbox'),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh',
                onPressed: () async {
                  await _loadPhase3Data(refreshOnly: true);
                  if (mounted) _toast('Callbox refreshed.');
                },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            number,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const Text(
            'SMS conversation',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          if (thread.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No messages with this number yet.'),
              ),
            ),
          ...thread.map((message) {
            final incoming = message['direction'] == 'incoming';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: incoming
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: incoming
                          ? const Color(0xFFF3EAFF)
                          : kEcallerPurple,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${message['body']}',
                          style: TextStyle(
                            color: incoming ? Colors.black87 : Colors.white,
                          ),
                        ),
                        if (message['status'] == 'not_sent') ...[
                          const SizedBox(height: 6),
                          Text(
                            'Not sent yet — SMS is not set up.',
                            style: TextStyle(
                              fontSize: 12,
                              color: incoming
                                  ? Colors.black54
                                  : Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Write message',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _conversationReplyController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Write message',
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () async {
                      final text = _conversationReplyController.text.trim();
                      if (text.isEmpty) {
                        _toast('Write your message first.');
                        return;
                      }
                      _conversationReplyController.clear();
                      await _sendSms(to: number, text: text);
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Send'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // One unread-count chip in the Callbox header, e.g. "1 voicemail".
  // Always shown (even at 0) so she can see at a glance what is
  // unread; pink and bold when there is something new.
  Widget _unreadChip({
    required IconData icon,
    required int count,
    required String label,
    required VoidCallback onTap,
  }) {
    final hasNew = count > 0;
    return ActionChip(
      avatar: Icon(
        icon,
        size: 18,
        color: hasNew ? kEcallerPink : Colors.black45,
      ),
      label: Text(
        '$count $label${count == 1 ? '' : 's'}',
        style: TextStyle(
          fontWeight: hasNew ? FontWeight.w900 : FontWeight.normal,
          color: hasNew ? Colors.black : Colors.black54,
        ),
      ),
      backgroundColor: hasNew
          ? kEcallerPink.withValues(alpha: 0.14)
          : null,
      side: hasNew
          ? const BorderSide(color: kEcallerPink)
          : null,
      onPressed: onTap,
    );
  }

  Widget _callboxPage() {
    final openNumber = _openConversationNumber;
    if (openNumber != null) return _conversationPage(openNumber);
    final callboxQuery = _callboxSearchController.text.toLowerCase();
    final visibleCalls = _calls
        .where(
          (call) => '${call.name} ${call.number} ${call.type}'
              .toLowerCase()
              .contains(callboxQuery),
        )
        .toList();
    final visibleMessages = _chatMessages
        .where(
          (message) =>
              '${message['body']} ${message['to']} ${message['from']}'
                  .toLowerCase()
                  .contains(callboxQuery),
        )
        .toList();
    final visibleVoicemails = _voicemails
        .where(
          (vm) => 'voicemail ${vm['from']} ${vm['to']}'
              .toLowerCase()
              .contains(callboxQuery),
        )
        .toList();
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _unreadChip(
                icon: Icons.voicemail_outlined,
                count: _unreadVoicemailCount,
                label: 'voicemail',
                onTap: () {
                  setState(() => _callboxSearchController.clear());
                  _toast(
                    _unreadVoicemailCount == 0
                      ? 'No new voicemail.'
                        : '$_unreadVoicemailCount new voicemail'
                              '${_unreadVoicemailCount == 1 ? '' : 's'} below — tap play to listen.',
                  );
                },
              ),
              _unreadChip(
                icon: Icons.sms_outlined,
                count: _unreadSmsCount,
                label: 'message',
                onTap: () {
                  setState(() => _callboxSearchController.clear());
                  _toast(
                    _unreadSmsCount == 0
                      ? 'No unread messages.'
                        : '$_unreadSmsCount unread message'
                              '${_unreadSmsCount == 1 ? '' : 's'} below — tap to open.',
                  );
                },
              ),
              _unreadChip(
                icon: Icons.phone_missed_outlined,
                count: _unseenMissedCallCount,
                label: 'missed call',
                // Opens Call History, which marks them seen.
                onTap: () => _selectPage(6),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _callboxSearchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search calls, SMS and voicemail',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () async {
                  await _loadPhase3Data(refreshOnly: true);
                  if (mounted) _toast('Callbox refreshed.');
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Number:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _smsNumberController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+852... (with country code)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Write message',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _replyController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Write message',
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () async {
                      final to = _smsNumberController.text.trim();
                      final text = _replyController.text.trim();
                      if (to.isEmpty) {
                        _toast(
                          'Type the number first, with country code. '
                          'Example: +85291234567',
                        );
                        return;
                      }
                      if (text.isEmpty) {
                        _toast('Write your message first.');
                        return;
                      }
                      _replyController.clear();
                      await _sendSms(to: to, text: text);
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Send'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Voicemail',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  // Telnyx voicemail box: dial *98 from her own number
                  // and enter the PIN set in the Telnyx portal.
                  if (_callFrom.isEmpty &&
                      _calling.callerNumber.isNotEmpty) {
                    _callFrom = _calling.callerNumber;
                  }
                  _startCall('*98', freeSupportCall: true);
                },
                icon: const Icon(Icons.voicemail_outlined),
                label: const Text('Check voicemail (*98)'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (visibleVoicemails.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No voicemail yet. When voicemail is turned on in '
                  'Telnyx (My Numbers, Voice Mail), missed or declined '
                  'calls can leave a message and it will appear here.',
                ),
              ),
            ),
          ...visibleVoicemails.map(_voicemailTile),
          const SizedBox(height: 6),
          if (visibleCalls.isEmpty && visibleMessages.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No calls or SMS yet.'),
              ),
            ),
          ...visibleMessages.map(
            (message) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.sms_outlined)),
                  title: Text(
                    message['direction'] == 'incoming'
                        ? 'SMS from ${message['from']}'
                        : 'SMS to ${message['to']}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    message['status'] == 'not_sent'
                        ? '${message['body']}\nNot sent yet — SMS is not set up.'
                        : '${message['body']}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final number = _conversationNumberOf(message);
                    if (number.isEmpty) {
                      _toast('No number on this message.');
                      return;
                    }
                    setState(() {
                      _openConversationNumber = number;
                      _unreadIncoming.removeWhere(
                        (_, sender) => sender == number,
                      );
                    });
                  },
                ),
              ),
            ),
          ),
          ...visibleCalls.map(
            (call) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _callTile(call),
            ),
          ),
        ],
      ),
    );
  }

  Widget _voicemailTile(Map<String, String> vm) {
    final id = vm['id'] ?? '';
    final isCurrent = _playingVoicemailId == id && id.isNotEmpty;
    final isLoading = _loadingVoicemailId == id && id.isNotEmpty;
    final heard = vm['heard'] == 'true';
    final created = vm['created_at'] ?? '';
    final when = created.length >= 16
        ? created.substring(0, 16).replaceFirst('T', ' ')
        : 'Earlier';
    final durationSeconds = int.tryParse(vm['duration'] ?? '');
    final total = isCurrent ? _voicemailDuration : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton.filled(
                onPressed: isLoading ? null : () => _playVoicemail(vm),
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        isCurrent && _voicemailIsPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Voicemail from ${vm['from']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (!heard)
                          const Chip(
                            label: Text('New'),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    Text(
                      durationSeconds != null && durationSeconds > 0
                          ? '$when · ${_formatTime(durationSeconds)}'
                          : when,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    if (vm['status'] == 'url_only')
                      const Text(
                        'Recording link only — it may expire.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    if (vm['status'] == 'no_recording')
                      const Text(
                        'No recording was saved for this voicemail.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    if (isCurrent) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: total != null && total.inSeconds > 0
                            ? (_voicemailPosition.inSeconds / total.inSeconds)
                                  .clamp(0.0, 1.0)
                            : null,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatTime(_voicemailPosition.inSeconds)}'
                        '${total != null ? ' / ${_formatTime(total.inSeconds)}' : ''}',
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete voicemail',
                onPressed: () => _deleteVoicemail(vm),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dialerPage() {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'];
    return _pageShell(
      LayoutBuilder(
        builder: (context, constraints) {
          final dialer = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Builder(
                        builder: (context) {
                          // Only real numbers belong here; pending requests
                          // all share one label and crash the dropdown.
                          final real = <String>{
                            if (_calling.callerNumber.startsWith('+'))
                              _calling.callerNumber,
                            for (final n in _numbers)
                              if ('${n['number']}'.startsWith('+'))
                                '${n['number']}',
                          }.toList();
                          return DropdownButtonFormField<String>(
                            value: real.contains(_callFrom)
                                ? _callFrom
                                : (real.isEmpty ? null : real.first),
                            hint: const Text(
                              'No virtual number yet — add one in My Numbers',
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Call from',
                            ),
                            items: real
                                .map(
                                  (number) => DropdownMenuItem(
                                    value: number,
                                    child: Text(number),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _callFrom = value);
                              }
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _dialController,
                        keyboardType: TextInputType.phone,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Enter number',
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 2.1,
                        children: keys
                            .map(
                              (key) => OutlinedButton(
                                onPressed: () {
                                  setState(() => _dialController.text += key);
                                },
                                child: Text(
                                  key,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  setState(() => _dialController.clear()),
                              child: const Text('Clear'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: () => _startCall(_dialController.text),
                              icon: const Icon(Icons.call),
                              label: const Text('Call'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF16865C),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_activeCallNumber.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3EAFF),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _callDirection == 'Incoming'
                                    ? 'Call with $_activeCallNumber'
                                    : 'Calling $_activeCallNumber',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (_callStatusLabel.isNotEmpty)
                                Text(
                                  _callStatusLabel,
                                  style: const TextStyle(
                                    color: Colors.black54,
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                _formatTime(_callSeconds),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed: () {
                                      setState(() => _muted = !_muted);
                                      _calling.setMuted(_muted);
                                    },
                                    child: Text(_muted ? 'Unmute' : 'Mute'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () {
                                      setState(() => _onHold = !_onHold);
                                      _calling.setHold(_onHold);
                                    },
                                    child: Text(_onHold ? 'Resume' : 'Hold'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () {
                                      setState(() => _speaker = !_speaker);
                                      _calling.setSpeaker(_speaker);
                                    },
                                    child: Text(
                                      _speaker ? 'Speaker On' : 'Speaker',
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => _toast(
                                      _autoRecord
                                          ? 'This call is being recorded. '
                                                'Tell the other person: '
                                                '"This call may be recorded."'
                                          : 'Recording is off. Turn on '
                                                'auto-record in Settings and '
                                                'call recording in Telnyx.',
                                    ),
                                    child: Text(
                                      _recordingCall ? 'Recording' : 'Record',
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: _showTransfer,
                                    child: const Text('Transfer'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: _endCall,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFD92D20),
                                  ),
                                  child: const Text('End Call'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
          final info = Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Call rates',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Your balance is deducted using your Pay As You Go rates when the call ends.',
                    style: TextStyle(color: Colors.black54),
                  ),
                  SizedBox(height: 16),
                  Text('US / Canada / UK: \$0.99/min'),
                  SizedBox(height: 8),
                  Text('Philippines: \$1.49/min'),
                  SizedBox(height: 8),
                  const Text(
                    'When recording is on, tell the other person at the '
                    'start of the call: "This call may be recorded for '
                    'quality and training." Some places require both '
                    'sides to agree before recording.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _calling.isConfigured
                        ? 'Telnyx calling is set up. Caller number: '
                              '${_calling.callerNumber}'
                        : 'Telnyx calling is not set up yet. Buy a US '
                              'number and add the SIP credential '
                              '(see PHASE3.md) to enable real calls.',
                    style: TextStyle(
                      color: _calling.isConfigured
                          ? const Color(0xFF16865C)
                          : const Color(0xFFB54708),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _showTelnyxSetup,
                    icon: const Icon(Icons.settings_phone_outlined),
                    label: const Text('Telnyx Setup'),
                  ),
                ],
              ),
            ),
          );
          if (constraints.maxWidth > 860) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: dialer),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: info),
              ],
            );
          }
          return Column(children: [dialer, const SizedBox(height: 16), info]);
        },
      ),
    );
  }

  /// In-app Telnyx setup so the SIP password is typed here, never in a long
  /// terminal command. The password stays in memory only: it is not saved
  /// to the database, git, or this device, so it is asked again after a
  /// full page refresh. Username and caller number (not secret) are saved
  /// to `telnyx_settings` so they survive a refresh.
  Future<void> _showTelnyxSetup() async {
    final user = TextEditingController(text: _calling.sipUser);
    final caller = TextEditingController(text: _calling.callerNumber);
    final password = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Telnyx Setup'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Type the SIP credential from your Telnyx E-Caller2 '
                'connection. The password is never saved or sent anywhere '
                'except Telnyx login.',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: user,
                decoration: const InputDecoration(labelText: 'SIP username'),
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setLocal) => TextField(
                  controller: password,
                  obscureText: !_showSipPassword,
                  decoration: InputDecoration(
                    labelText: 'SIP password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showSipPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () =>
                          setLocal(() => _showSipPassword = !_showSipPassword),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: caller,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Caller number',
                  hintText: '+12148074898',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save & Connect'),
          ),
        ],
      ),
    );
    if (saved == true) {
      // Store the caller number in plain +digits form (no spaces or
      // dashes) so the inbound-SMS webhook's exact match finds it.
      final callerNumber = caller.text.replaceAll(RegExp(r'[\s\-()]'), '');
      _calling.updateConfig(
        sipUser: user.text,
        sipPassword: password.text,
        callerNumber: callerNumber,
      );
      // Save only the non-secret parts so a refresh keeps the right
      // username/caller number (and inbound SMS can find this account).
      // The SIP password is never saved anywhere. The save result is
      // shown to the user: a silent failure here leaves inbound SMS
      // with "no owner found" and no clue why.
      var saveNote = '';
      final account = _user;
      if (account == null) {
        saveNote =
            'Caller number NOT saved: not signed in (Guest). '
            'Log in, then Save & Connect again. ';
      } else if (user.text.trim().isEmpty || callerNumber.isEmpty) {
        saveNote = 'Caller number NOT saved: a field is empty. ';
      } else {
        try {
          final row = await supabase
              .from('telnyx_settings')
              .upsert({
                'user_id': account.id,
                'caller_number': callerNumber,
                'sip_username': user.text.trim(),
                'enabled': true,
              })
              .select('caller_number')
              .maybeSingle();
          saveNote = row?['caller_number'] == callerNumber
              ? 'Caller number saved: $callerNumber. '
              : 'Caller number NOT saved: database kept '
                    '${row?['caller_number']}. ';
        } catch (e) {
          saveNote = 'Caller number NOT saved: $e ';
        }
      }
      if (callerNumber.isNotEmpty) {
        _callFrom = callerNumber;
      }
      if (!mounted) {
        user.dispose();
        caller.dispose();
        password.dispose();
        return;
      }
      setState(() {});
      if (_calling.isConfigured) {
        await _calling.connect();
        _toast('${saveNote}Connecting to Telnyx... then try Call again.');
      } else {
        _toast(
          '${saveNote}Fill in SIP username, password, and caller number.',
        );
      }
    }
    user.dispose();
    caller.dispose();
    password.dispose();
  }

  Future<void> _showTransfer() async {
    final number = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transfer Call'),
        content: TextField(
          controller: number,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Transfer to number',
            hintText: '+63 9xx xxx xxxx',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Transfer'),
          ),
        ],
      ),
    );
    if (sent == true && number.text.trim().isNotEmpty) {
      _toast(
        'Call transfer is not enabled yet. It needs Telnyx Call Control '
        'on the backend, planned after basic calling works.',
      );
    }
  }

  Future<void> _showNumberSettings(Map<String, String> number) async {
    var assigned = _effectiveAssignment(number);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(number['number']!),
          content: DropdownButtonFormField<String>(
            value: assigned,
            decoration: const InputDecoration(labelText: 'Assigned to'),
            items: _assignmentOptions
                .map(
                  (option) =>
                      DropdownMenuItem(value: option, child: Text(option)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setDialogState(() => assigned = value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      setState(() => number['assigned'] = assigned);
      final id = number['id'] ?? '';
      if (id.isNotEmpty && _user != null) {
        try {
          await supabase
              .from('virtual_numbers')
              .update({'assigned_to': assigned})
              .eq('id', id);
        } catch (_) {}
      }
      _toast('${number['number']} assigned to $assigned.');
    }
  }

  Future<void> _showInviteAgent() async {
    final name = TextEditingController();
    final email = TextEditingController();
    var role = 'Sales';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Invite Agent'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'Sales', child: Text('Sales')),
                  DropdownMenuItem(value: 'Support', child: Text('Support')),
                  DropdownMenuItem(value: 'Billing', child: Text('Billing')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => role = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Send Invite'),
            ),
          ],
        ),
      ),
    );
    if (saved == true &&
        name.text.trim().isNotEmpty &&
        email.text.trim().isNotEmpty) {
      setState(
        () => _invitedAgents.add({
          'name': name.text.trim(),
          'role': role,
          'status': 'Invited',
        }),
      );
      _toast('Invite sent to ${email.text.trim()}.');
    }
  }

  Future<void> _showSupport(String action) async {
    if (action == 'Call Us') {
      _startCall(kSupportNumber, freeSupportCall: true);
      return;
    }
    final message = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(action),
        content: TextField(
          controller: message,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'How can we help you?', helperText: 'Sent to $kSupportEmail'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (sent == true && message.text.trim().isNotEmpty) {
      _toast(
        action == 'Email Us'
            ? 'Email sent to $kSupportEmail.'
            : 'Message sent to $kSupportEmail.',
      );
    }
  }

  // --- Real Add Number (telnyx-numbers Edge Function) ---
  // Search is free. Buying charges the Telnyx balance monthly and only
  // happens after the confirm dialog; the server also refuses a buy
  // without confirm: true.
  Future<Map<String, dynamic>> _invokeNumbers(
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await supabase.functions.invoke(
        'telnyx-numbers',
        body: body,
      );
      final data = res.data;
      if (data is Map) return Map<String, dynamic>.from(data);
      return {'ok': false, 'error': 'Unexpected reply: $data'};
    } on FunctionException catch (e) {
      final details = e.details;
      return {
        'ok': false,
        'error':
            '${details is Map ? details['error'] : details ?? 'Error ${e.status}'}',
      };
    } catch (e) {
      return {'ok': false, 'error': '$e'};
    }
  }

  Map<String, String> _numberEntryFromRow(Map row) => {
    'id': '${row['id'] ?? ''}',
    'number': (row['phone_number'] ?? '').toString().isEmpty
        ? 'Number request pending'
        : '${row['phone_number']}',
    'country': '${row['country'] ?? ''}',
    'status': '${row['status'] ?? 'Pending'}',
    'assigned': '${row['assigned_to'] ?? 'Main line'}',
    'order_id': '${row['telnyx_order_id'] ?? ''}',
    'cost': row['monthly_cost'] == null ? '' : '${row['monthly_cost']}',
  };

  Future<void> _syncNumbersFromTelnyx() async {
    if (_user == null) {
      _toast('Log in first (not Guest) to sync your Telnyx numbers.');
      return;
    }
    _toast('Checking Telnyx for your numbers...');
    final result = await _invokeNumbers({'action': 'sync'});
    if (!mounted) return;
    if (result['ok'] != true) {
      _toast('Sync failed: ${result['error']}');
      return;
    }
    await _loadPhase3Data(refreshOnly: true);
    if (!mounted) return;
    final imported = result['imported'] ?? 0;
    _toast(
      imported == 0
          ? 'Already up to date. No number was bought.'
          : 'Imported $imported number(s) from Telnyx. Nothing was bought.',
    );
  }

  Future<void> _refreshNumberStatuses() async {
    // Re-check Telnyx orders still Pending (regulatory countries), then
    // reload the list. Never buys anything.
    for (final number in _numbers) {
      final orderId = number['order_id'] ?? '';
      if (number['status'] == 'Pending' && orderId.isNotEmpty) {
        await _invokeNumbers({'action': 'status', 'order_id': orderId});
      }
    }
    await _loadPhase3Data(refreshOnly: true);
    if (mounted) _toast('My Numbers refreshed.');
  }

  Future<void> _showAddNumber() async {
    if (_user == null) {
      _toast('Log in first (not Guest) to add a real number.');
      return;
    }
    const countries = {
      'United States': 'US',
      'Canada': 'CA',
      'United Kingdom': 'GB',
      'Philippines': 'PH',
    };
    var country = 'United States';
    var assigned = 'Main line';
    final areaCode = TextEditingController();
    var searching = false;
    var buying = '';
    var error = '';
    var searched = false;
    var results = <Map<String, dynamic>>[];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> search() async {
            setDialogState(() {
              searching = true;
              error = '';
              searched = false;
              results = [];
            });
            final result = await _invokeNumbers({
              'action': 'search',
              'country_code': countries[country],
              'area_code': areaCode.text.trim(),
            });
            if (!dialogContext.mounted) return;
            setDialogState(() {
              searching = false;
              searched = true;
              if (result['ok'] == true) {
                results = [
                  for (final n in (result['numbers'] as List? ?? []))
                    Map<String, dynamic>.from(n as Map),
                ];
              } else {
                error = '${result['error']}';
              }
            });
          }

          Future<void> buy(Map<String, dynamic> candidate) async {
            final phone = '${candidate['phone_number']}';
            final monthly = candidate['monthly_cost'];
            final price = monthly == null
                ? 'the monthly price shown by Telnyx'
                : '\$${double.tryParse('$monthly')?.toStringAsFixed(2) ?? monthly}/month';
            final confirmed = await showDialog<bool>(
              context: dialogContext,
              builder: (confirmContext) => AlertDialog(
                title: Text('Buy $phone?'),
                content: Text(
                  'This charges your Telnyx balance $price, starting '
                  'now and every month until you cancel the number in '
                  'the Telnyx portal.\n\nVoice and SMS are set up '
                  'automatically. Voicemail must be turned on for this '
                  'number in the Telnyx portal if you want it.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(confirmContext, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(confirmContext, true),
                    child: const Text('Buy number'),
                  ),
                ],
              ),
            );
            if (confirmed != true || !dialogContext.mounted) return;
            setDialogState(() {
              buying = phone;
              error = '';
            });
            final result = await _invokeNumbers({
              'action': 'buy',
              'phone_number': phone,
              'country': country,
              'assigned_to': assigned,
              'monthly_cost': monthly,
              'confirm': true,
            });
            if (!dialogContext.mounted) return;
            setDialogState(() => buying = '');
            if (result['ok'] != true) {
              setDialogState(() => error = '${result['error']}');
              return;
            }
            final row = result['number'];
            if (mounted && row is Map) {
              setState(() {
                _numbers.removeWhere((n) => n['number'] == phone);
                _numbers.insert(0, _numberEntryFromRow(row));
                if (!_callFrom.startsWith('+')) _callFrom = phone;
              });
            }
            if (dialogContext.mounted) Navigator.pop(dialogContext);
            _toast(
              result['order_status'] == 'success'
                  ? '$phone is yours and Active. Call it to test!'
                  : '$phone ordered. Telnyx status: '
                        '${result['order_status']} — tap refresh in '
                        'My Numbers to re-check.',
            );
          }

          return AlertDialog(
            title: const Text('Add Number'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Search real numbers. Searching is free; you only '
                      'pay if you tap Buy and confirm.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: country,
                      decoration: const InputDecoration(labelText: 'Country'),
                      items: countries.keys
                          .map(
                            (name) => DropdownMenuItem(
                              value: name,
                              child: Text(name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => country = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: areaCode,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Area code (optional)',
                        hintText: 'e.g. 214',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: assigned,
                      decoration: const InputDecoration(
                        labelText: 'Assigned to',
                      ),
                      items: _assignmentOptions
                          .map(
                            (option) => DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => assigned = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: searching ? null : search,
                      icon: searching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.search),
                      label: Text(
                        searching ? 'Searching...' : 'Search numbers',
                      ),
                    ),
                    if (error.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        error,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                    if (searched && results.isEmpty && error.isEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'No numbers found. Try another area code or '
                        'country. Some countries need documents or have '
                        'no numbers available.',
                      ),
                    ],
                    for (final candidate in results) ...[
                      const Divider(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${candidate['phone_number']}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  [
                                    if (candidate['monthly_cost'] != null)
                                      '\$${double.tryParse('${candidate['monthly_cost']}')?.toStringAsFixed(2) ?? candidate['monthly_cost']}/month',
                                    if ('${candidate['region'] ?? ''}'
                                        .isNotEmpty)
                                      '${candidate['region']}',
                                    ((candidate['features'] as List?) ?? [])
                                        .join(' + '),
                                  ].where((s) => s.isNotEmpty).join(' • '),
                                  style: const TextStyle(
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            onPressed: buying.isEmpty
                                ? () => buy(candidate)
                                : null,
                            child: Text(
                              buying == candidate['phone_number']
                                  ? 'Buying...'
                                  : 'Buy',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _numbersPage() {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'My Numbers',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _syncNumbersFromTelnyx,
                icon: const Icon(Icons.sync),
                label: const Text('Sync from Telnyx'),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _refreshNumberStatuses,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _showAddNumber,
                icon: const Icon(Icons.add),
                label: const Text('Add Number'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_numbers.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(24), child: Text('No virtual number yet. Click Add Number to search and buy a real number, or Sync from Telnyx if you already bought one in the portal.'))),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: _numbers
                .map(
                  (number) => SizedBox(
                    width: 340,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Chip(label: Text(number['status']!)),
                            const SizedBox(height: 12),
                            Text(
                              number['number']!,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${number['country']}\nAssigned to: ${_effectiveAssignment(number)}'
                              '${(number['cost'] ?? '').isEmpty ? '' : '\n\$${double.tryParse(number['cost']!)?.toStringAsFixed(2) ?? number['cost']}/month (Telnyx)'}',
                              style: const TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton(
                              onPressed: () => _showNumberSettings(number),
                              child: const Text('Number Settings'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddContact() async {
    final name = TextEditingController();
    final number = TextEditingController();
    final note = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            TextField(
              controller: number,
              decoration: const InputDecoration(labelText: 'Phone number'),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true &&
        name.text.trim().isNotEmpty &&
        number.text.trim().isNotEmpty) {
      final entry = {
        'id': '',
        'name': name.text.trim(),
        'number': number.text.trim(),
        'note': note.text.trim().isEmpty ? 'Contact' : note.text.trim(),
      };
      final user = _user;
      var savedToDb = false;
      if (user != null) {
        try {
          final row = await supabase
              .from('contacts')
              .insert({
                'user_id': user.id,
                'name': entry['name'],
                'phone': entry['number'],
                'note': entry['note'],
              })
              .select()
              .single();
          entry['id'] = '${row['id'] ?? ''}';
          savedToDb = true;
        } catch (_) {
          savedToDb = false;
        }
      }
      if (!mounted) return;
      setState(() => _contacts.insert(0, entry));
      _toast(
        savedToDb
            ? 'Contact saved. It will still be here after refresh.'
            : user == null
            ? 'Contact saved for this preview. Log in to save it '
                  'permanently.'
            : 'Contact saved on this device only. Run the updated '
                  'schema.sql in Supabase to save it permanently.',
      );
    }
  }

  Future<void> _sendSms({
    required String to,
    required String text,
    String contactName = '',
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || to.trim().isEmpty) return;
    final from = _calling.callerNumber.startsWith('+')
        ? _calling.callerNumber
        : _callFrom.startsWith('+')
            ? _callFrom
            : _calling.callerNumber;
    final sent = await _messaging.sendSms(
      to: to.trim(),
      from: from,
      text: cleanText,
    );
    final entry = {
      'id': '',
      'body': cleanText,
      'to': to.trim(),
      'from': from,
      'direction': 'outgoing',
      'status': sent ? 'sent' : 'not_sent',
    };
    if (mounted) {
      setState(() {
        _chatMessages.insert(0, entry);
        _unreadIncoming.removeWhere((_, sender) => sender == to.trim());
      });
    }
    final user = _user;
    if (user != null) {
      try {
        await supabase.from('messages').insert({
          'user_id': user.id,
          'direction': 'outgoing',
          'from_number': from,
          'to_number': to.trim(),
          'body': cleanText,
          'status': sent ? 'sent' : 'not_sent',
        });
      } catch (_) {
        // Schema not updated yet; message still shows in Callbox.
      }
    }
    final messaging = _messaging;
    _toast(
      sent
          ? 'SMS sent${contactName.isEmpty ? '' : ' to $contactName'}.'
          : messaging is SupabaseMessagingService &&
                  messaging.lastError.isNotEmpty
              ? messaging.lastError
              : kSmsNotConfiguredMessage,
    );
  }

  Future<void> _showSmsComposer(Map<String, String> contact) async {
    final message = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('SMS to ${contact['name']}'),
        content: TextField(
          controller: message,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Message to ${contact['number']}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (sent == true && message.text.trim().isNotEmpty) {
      await _sendSms(
        to: contact['number']!,
        text: message.text,
        contactName: contact['name']!,
      );
    }
  }

  Widget _contactsPage() {
    final query = _contactSearchController.text.toLowerCase();
    final visible = _contacts.where((contact) {
      return '${contact['name']} ${contact['number']}'.toLowerCase().contains(
        query,
      );
    }).toList();
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Contacts',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ),
              FilledButton.icon(
                onPressed: _showAddContact,
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Add Contact'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _contactSearchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search contacts',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No contacts yet. Tap Add Contact to add one.'),
              ),
            ),
          ...visible.map(
            (contact) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(contact['name']!.substring(0, 1)),
                  ),
                  title: Text(
                    contact['name']!,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text('${contact['number']} · ${contact['note']}'),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'Call',
                        onPressed: () => _startCall(contact['number']!),
                        icon: const Icon(Icons.call, color: kEcallerPurple),
                      ),
                      IconButton(
                        tooltip: 'SMS',
                        onPressed: () => _showSmsComposer(contact),
                        icon: const Icon(Icons.sms_outlined),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordingsPage() {
    final query = _transcriptSearchController.text.trim().toLowerCase();
    final visible = _recordings.where((rec) {
      if (query.isEmpty) return true;
      final other = rec['direction'] == 'incoming' ? rec['from'] : rec['to'];
      return (other ?? '').toLowerCase().contains(query) ||
          (rec['transcript'] ?? '').toLowerCase().contains(query) ||
          (rec['ai_summary'] ?? '').toLowerCase().contains(query);
    }).toList();
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recordings',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: 'Sync recordings from Telnyx',
                onPressed: _syncingRecordings
                    ? null
                    : () => _syncRecordings(),
                icon: _syncingRecordings
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
              const Text('Auto-record'),
              Switch(
                value: _autoRecord,
                onChanged: (value) {
                  setState(() => _autoRecord = value);
                  _toast(
                    value
                        ? 'Auto-record on. Recording itself is switched '
                              'on in Telnyx (number + outbound profile).'
                        : 'Auto-record off in the app. To stop recording '
                              'completely, also turn it off in Telnyx.',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Consent: when recording is on, tell the other person at '
                'the start of the call: "This call may be recorded for '
                'quality and training." Some places require both sides '
                'to agree before recording.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _transcriptSearchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search transcripts or numbers',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _recordings.isEmpty
                      ? 'No recordings yet. Turn on call recording in '
                            'Telnyx (My Numbers for incoming, Outbound '
                            'Voice Profile for outgoing), make a call, '
                            'then tap refresh here. '
                            '${_autoTranscribe ? '' : 'Auto-transcribe is off. '}'
                            'Tap "Summarize with AI" on a recording '
                            'with a transcript for an AI summary.'
                      : 'No recordings match your search.',
                ),
              ),
            ),
          ...visible.map((rec) {
            final id = rec['id'] ?? '';
            final incoming = rec['direction'] == 'incoming';
            final other = incoming ? rec['from'] : rec['to'];
            final seconds = int.tryParse(rec['duration'] ?? '') ?? 0;
            final when = (rec['recorded_at'] ?? '').length >= 16
                ? (rec['recorded_at'] ?? '').substring(0, 16)
                : '';
            final isPlayingThis = _playingRecordingId == id;
            final transcript = rec['transcript'] ?? '';
            final tStatus = rec['transcript_status'] ?? '';
            final aiSummary = rec['ai_summary'] ?? '';
            final sStatus = rec['summary_status'] ?? 'none';
            final summarizing =
                sStatus == 'pending' || _summarizingIds.contains(id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xFFF3EAFF),
                            child: Icon(
                              incoming
                                  ? Icons.call_received
                                  : Icons.call_made,
                              color: kEcallerPurple,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  other ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${incoming ? 'Incoming' : 'Outgoing'}'
                                  '${when.isEmpty ? '' : ' · $when'}'
                                  '${seconds > 0 ? ' · ${_formatTime(seconds)}' : ''}',
                                  style: const TextStyle(
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_loadingRecordingId == id)
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          else
                            IconButton(
                              tooltip: isPlayingThis && _recordingIsPlaying
                                  ? 'Pause'
                                  : 'Play recording',
                              onPressed: () => _playRecording(rec),
                              icon: Icon(
                                isPlayingThis && _recordingIsPlaying
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_filled,
                                color: kEcallerPurple,
                                size: 36,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Delete recording',
                            onPressed: () => _deleteRecording(rec),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      if (isPlayingThis)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${_formatTime(_recordingPosition.inSeconds)}'
                            '${_recordingDuration != null ? ' / ${_formatTime(_recordingDuration!.inSeconds)}' : ''}',
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ),
                      if (rec['status'] != 'ready')
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Audio not saved yet (${rec['status']}). '
                            'Tap refresh to sync again.',
                            style: const TextStyle(
                              color: Color(0xFFB54708),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      if (transcript.isNotEmpty)
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text(
                            'Transcript',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: SelectableText(transcript),
                            ),
                          ],
                        )
                      else if (tStatus == 'pending')
                        const Text(
                          'Transcribing... tap refresh in a moment.',
                          style: TextStyle(color: Colors.black54),
                        )
                      else
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: _syncingRecordings
                                ? null
                                : () => _transcribeRecording(rec),
                            icon: const Icon(Icons.text_snippet_outlined),
                            label: Text(
                              tStatus == 'failed'
                                  ? 'Retry transcript'
                                  : 'Transcribe',
                            ),
                          ),
                        ),
                      if (transcript.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        if (aiSummary.isNotEmpty)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            initiallyExpanded: true,
                            title: const Text(
                              'AI Summary',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: SelectableText(aiSummary),
                              ),
                            ],
                          )
                        else if (summarizing)
                          const Text(
                            'Summarizing with AI...',
                            style: TextStyle(color: Colors.black54),
                          )
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: () => _summarizeRecording(rec),
                              icon: const Icon(Icons.auto_awesome_outlined),
                              label: Text(
                                sStatus == 'failed'
                                    ? 'Retry AI summary'
                                    : 'Summarize with AI',
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _historyPage() {
    final visible = _historyFilter == 'All'
        ? _calls
        : _calls.where((call) => call.type == _historyFilter).toList();
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Call History',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: ['All', 'Incoming', 'Outgoing', 'Missed']
                .map(
                  (filter) => ChoiceChip(
                    label: Text(filter),
                    selected: _historyFilter == filter,
                    onSelected: (_) =>
                        setState(() => _historyFilter = filter),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No calls yet.'),
              ),
            ),
          ...visible.map(
            (call) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _callTile(call),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planCard(Plan plan) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (plan.popular)
              const Align(
                alignment: Alignment.centerLeft,
                child: Chip(label: Text('Popular')),
              ),
            const SizedBox(height: 8),
            Text(
              plan.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.black),
                children: [
                  TextSpan(
                    text: '\$${plan.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextSpan(
                    text: plan.unit,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...plan.features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 19,
                      color: kEcallerPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => _openPayment(plan: plan),
              child: const Text('Billing'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _billingPage() {
    final plans = _plans[_planCountry]!;
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plans & Billing',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Pay with GCash or Visa/Mastercard only.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openPayment(),
                icon: const Icon(Icons.add),
                label: const Text('Add Load'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'international',
                label: Text('US / Canada / UK'),
              ),
              ButtonSegment(value: 'philippines', label: Text('Philippines')),
            ],
            selected: {_planCountry},
            onSelectionChanged: (selection) {
              setState(() => _planCountry = selection.first);
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1000
                  ? 4
                  : constraints.maxWidth > 680
                  ? 2
                  : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: plans.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: columns == 1 ? 1.15 : 0.72,
                ),
                itemBuilder: (context, index) => _planCard(plans[index]),
              );
            },
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Billing & Payment History',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  if (_billing.isEmpty)
                    const Text(
                      'No payments yet.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ..._billing.map(
                    (item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        item.description,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        '${item.date} · Ref ${item.reference}\nNot charged yet — payment gateway is not connected',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _money(item.amount),
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          Text(item.method),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _teamPage() {
    final members = [
      (widget.userName, 'Owner', 'Online'),
      ..._invitedAgents.map(
        (agent) => (agent['name']!, agent['role']!, agent['status']!),
      ),
    ];
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Team & Agents',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ),
              FilledButton.icon(
                onPressed: _showInviteAgent,
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Invite Agent'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...members.map(
            (member) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(member.$1.substring(0, 1).toUpperCase()),
                  ),
                  title: Text(
                    member.$1,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(member.$2),
                  trailing: Chip(label: Text(member.$3)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ivrDropdown(String label, List<String> options) {
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-${_ivrRouting[label]}'),
      initialValue: _ivrRouting[label],
      decoration: InputDecoration(labelText: label),
      items: options
          .map((option) => DropdownMenuItem(value: option, child: Text(option)))
          .toList(),
      onChanged: (value) {
        if (value != null) setState(() => _ivrRouting[label] = value);
      },
    );
  }

  Widget _ivrPage() {
    return _pageShell(
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'IVR Menu',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              const Text(
                '“Thank you for calling E-Caller. Please choose an option.”',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = [
                    _ivrDropdown('Press 1', const [
                      'Sales Team',
                      'Support Team',
                      'Billing',
                      'Voicemail',
                    ]),
                    _ivrDropdown('Press 2', const [
                      'Support Team',
                      'Sales Team',
                      'Billing',
                      'Voicemail',
                    ]),
                    _ivrDropdown('Press 3', const [
                      'Billing',
                      'Sales Team',
                      'Support Team',
                      'Voicemail',
                    ]),
                    _ivrDropdown('After hours', const [
                      'Voicemail',
                      'Forward to mobile',
                      'Play closed message',
                    ]),
                  ];
                  if (constraints.maxWidth > 720) {
                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 6.5,
                      children: fields,
                    );
                  }
                  return Column(
                    children: fields
                        .map(
                          (field) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: field,
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
              const Text('Test caller routing', style: TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: ['Press 1','Press 2','Press 3','After hours'].map((key) => OutlinedButton(
                  onPressed: () => _routeIvr(key),
                  child: Text('$key → ${_ivrRouting[key]}'),
                )).toList(),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final user = _user;
                  if (user == null) {
                    _toast(
                      'IVR settings saved for this preview. Log in to '
                      'save them permanently.',
                    );
                    return;
                  }
                  try {
                    await supabase.from('ivr_settings').upsert({
                      'user_id': user.id,
                      'press_1': _ivrRouting['Press 1'],
                      'press_2': _ivrRouting['Press 2'],
                      'press_3': _ivrRouting['Press 3'],
                      'after_hours': _ivrRouting['After hours'],
                      'updated_at': DateTime.now().toUtc().toIso8601String(),
                    });
                    _toast('IVR settings saved.');
                  } catch (_) {
                    _toast(
                      'IVR settings kept on this device only. Run the '
                      'updated schema.sql in Supabase, then save again.',
                    );
                  }
                },
                child: const Text('Save IVR'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _routeIvr(String key) {
    final destination = _ivrRouting[key] ?? 'Voicemail';
    if (destination == 'Voicemail') {
      _selectPage(1);
      _toast(
        'Caller goes to voicemail. Left messages appear here in Callbox.',
      );
    } else if (destination == 'Billing') {
      _selectPage(7);
    } else if (destination == 'Forward to mobile') {
      _selectPage(2);
      _toast('Forwarding caller to your mobile number.');
    } else if (destination == 'Play closed message') {
      _toast('Playing closed message to caller.');
    } else {
      _selectPage(widget.accountType == 'Business' ? 8 : 12);
      _toast('Routing caller to $destination.');
    }
  }

  Widget _analyticsPage() {
    final incoming = _calls.where((c) => c.type == 'Incoming').length;
    final outgoing = _calls.where((c) => c.type == 'Outgoing').length;
    final missed = _calls.where((c) => c.type == 'Missed').length;
    final maxCount = [incoming, outgoing, missed, _chatMessages.length].reduce((a, b) => a > b ? a : b);
    double ratio(int value) => maxCount == 0 ? 0 : value / maxCount;
    final bars = <(String, double)>[
      ('Incoming', ratio(incoming)),
      ('Outgoing', ratio(outgoing)),
      ('Missed', ratio(missed)),
      ('SMS', ratio(_chatMessages.length)),
    ];
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 560
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: columns == 1 ? 2.4 : 1.45,
                children: [
                  _statCard('Total calls', '${_calls.length}', 'Recorded in E-Caller'),
                  _statCard('Answered', '${_calls.where((c) => c.type != 'Missed').length}', 'Answered calls'),
                  _statCard('Missed', '${_calls.where((c) => c.type == 'Missed').length}', 'Missed calls'),
                  _statCard('SMS', '${_chatMessages.length}', 'Sent and received'),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Call and SMS activity',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 260,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: bars
                          .map(
                            (bar) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Container(
                                      height: 210 * bar.$2,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            kEcallerPink,
                                            kEcallerPurple,
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      bar.$1,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _switchAccountType() async {
    if (widget.accountType != 'Business') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OnboardingPage(
            initialName: widget.userName,
            photoUrl: widget.photoUrl,
            switchToBusiness: true,
          ),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Switch to Personal?'),
        content: const Text(
          'Team & Agents will be hidden and this becomes a single-user '
          'account. You can switch back to Business anytime in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Switch to Personal'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final user = supabase.auth.currentUser;
    if (user != null) {
      try {
        await supabase
            .from('profiles')
            .update({'account_type': 'Personal'}).eq('id', user.id);
      } catch (_) {
        if (mounted) {
          _toast('Could not switch account type. Please try again.');
        }
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => EcallerHome(
          userName: widget.userName,
          accountType: 'Personal',
          photoUrl: widget.photoUrl,
        ),
      ),
    );
  }

  Widget _settingsPage() {
    Widget setting(String title, bool value, ValueChanged<bool> onChanged) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        value: value,
        onChanged: onChanged,
      );
    }

    return _pageShell(
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _language == 'Tagalog' ? 'Mga Setting' : 'Settings',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    widget.accountType == 'Business'
                        ? Icons.business_outlined
                        : Icons.person_outline,
                    color: kEcallerPurple,
                  ),
                  title: Text(
                    'Account type: ${widget.accountType}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    widget.accountType == 'Business'
                        ? 'Company account with Team & Agents.'
                        : 'Single user, no team. Switch if you need Team & Agents.',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _switchAccountType,
                  icon: const Icon(Icons.swap_horiz_outlined),
                  label: Text(
                    widget.accountType == 'Business'
                        ? 'Switch to Personal'
                        : 'Switch to Business',
                  ),
                ),
                const SizedBox(height: 10),
                setting(
                  _language == 'Tagalog' ? 'Mga Abiso' : 'Notifications',
                  _notifications,
                  (value) => setState(() => _notifications = value),
                ),
                setting(
                  _language == 'Tagalog' ? 'Tunog / Ringtone' : 'Sound / Ringtone',
                  _sound,
                  (value) => setState(() => _sound = value),
                ),
                setting(
                  _language == 'Tagalog' ? 'Auto-record ng tawag' : 'Auto-record calls',
                  _autoRecord,
                  (value) => setState(() => _autoRecord = value),
                ),
                setting(
                  _language == 'Tagalog' ? 'Auto-transcribe ng recordings' : 'Auto-transcribe recordings',
                  _autoTranscribe,
                  (value) => setState(() => _autoTranscribe = value),
                ),
                setting(
                  _language == 'Tagalog' ? 'AI summary ng tawag' : 'AI call summaries',
                  _aiSummaries,
                  (value) => setState(() => _aiSummaries = value),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _language,
                  decoration: InputDecoration(
                    labelText: _language == 'Tagalog' ? 'Wika' : 'Language',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'English', child: Text('English')),
                    DropdownMenuItem(value: 'Tagalog', child: Text('Tagalog')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _language = value);
                  },
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _showTelnyxSetup,
                  icon: const Icon(Icons.settings_phone_outlined),
                  label: const Text('Telnyx Setup (calling)'),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => _toast(
                    _language == 'Tagalog'
                        ? 'Na-save na ang mga setting.'
                        : 'Settings saved.',
                  ),
                  child: Text(
                    _language == 'Tagalog'
                        ? 'I-save ang Mga Setting'
                        : 'Save Settings',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _supportPage() {
    final actions = [
      (
        'Chat with Support',
        'Message the E-Caller support team.',
        Icons.chat_outlined,
      ),
      ('Email Us', 'Send to $kSupportEmail.', Icons.email_outlined),
      ('Call Us', 'Call support at $kSupportNumber.', Icons.call_outlined),
    ];
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: actions
                .map(
                  (action) => SizedBox(
                    width: 340,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(action.$3, color: kEcallerPurple, size: 30),
                            const SizedBox(height: 12),
                            Text(
                              action.$1,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              action.$2,
                              style: const TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () => _showSupport(action.$1),
                              child: const Text('Open'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'FAQ',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  ExpansionTile(
                    title: Text('How do I add load?'),
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(
                          'Go to Plans & Billing, click Add Load, type the amount, then pay using GCash or Visa/Mastercard.',
                        ),
                      ),
                    ],
                  ),
                  ExpansionTile(
                    title: Text('Why can I not make a call?'),
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(
                          'Check your balance, internet connection and the country code of the number.',
                        ),
                      ),
                    ],
                  ),
                  ExpansionTile(
                    title: Text('What does the recording transcript show?'),
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(
                          'It shows what was said in the call, with timestamps. AI summaries are not connected yet.',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _currentPage() {
    switch (_selectedIndex) {
      case 0:
        return _dashboardPage();
      case 1:
        return _callboxPage();
      case 2:
        return _dialerPage();
      case 3:
        return _numbersPage();
      case 4:
        return _contactsPage();
      case 5:
        return _recordingsPage();
      case 6:
        return _historyPage();
      case 7:
        return _billingPage();
      case 8:
        return _teamPage();
      case 9:
        return _ivrPage();
      case 10:
        return _analyticsPage();
      case 11:
        return _settingsPage();
      default:
        return _supportPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _navItems[_selectedIndex];
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final bottomIndex = switch (_selectedIndex) {
          0 => 0,
          1 => 1,
          2 => 2,
          7 => 3,
          _ => 4,
        };
        return Scaffold(
          key: _scaffoldKey,
          drawer: isWide ? null : Drawer(child: _sidebar(inDrawer: true)),
          appBar: AppBar(
            leading: _pageHistory.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Back',
                    onPressed: _goBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
            backgroundColor: kEcallerBg,
            surfaceTintColor: Colors.transparent,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                Text(
                  item.subtitle,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ],
            ),
            actions: [
              if (isWide)
                const Chip(
                  avatar: Icon(
                    Icons.circle,
                    color: Color(0xFF16865C),
                    size: 11,
                  ),
                  label: Text('Line online'),
                ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () {
                  if (_unreadCount > 0) {
                    _selectPage(1);
                  } else {
                    _toast(
                      _notifications
                          ? 'No new notifications.'
                          : 'Notifications are off. Turn them on in Settings.',
                    );
                  }
                },
                icon: Badge(
                  isLabelVisible: _unreadCount > 0,
                  label: Text('$_unreadCount'),
                  backgroundColor: kEcallerPink,
                  child: Icon(
                    _notifications
                        ? Icons.notifications_outlined
                        : Icons.notifications_off_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Stack(
            children: [
              isWide
                  ? Row(
                      children: [
                        _sidebar(),
                        Expanded(child: _currentPage()),
                      ],
                    )
                  : _currentPage(),
              if (_callPhase == CallPhase.incoming)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black54,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircleAvatar(
                                  radius: 36,
                                  child: Icon(
                                    Icons.call_received,
                                    size: 34,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Incoming call',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _incomingNumber,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: _declineIncoming,
                                        icon: const Icon(Icons.call_end),
                                        label: const Text('Decline'),
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFFD92D20),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: _answerIncoming,
                                        icon: const Icon(Icons.call),
                                        label: const Text('Answer'),
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF16865C),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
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
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: bottomIndex,
                  onDestinationSelected: (index) {
                    if (index == 4) {
                      _scaffoldKey.currentState?.openDrawer();
                      return;
                    }
                    _selectPage([0, 1, 2, 7][index]);
                  },
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: _unreadCount > 0,
                        label: Text('$_unreadCount'),
                        backgroundColor: kEcallerPink,
                        child: const Icon(Icons.inbox_outlined),
                      ),
                      label: 'Callbox',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.dialpad_outlined),
                      label: 'Dialer',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      label: 'Billing',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.more_horiz),
                      label: 'More',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class PaymentResult {
  const PaymentResult({
    required this.amount,
    required this.method,
    required this.description,
    required this.reference,
    required this.isLoad,
  });

  final double amount;
  final String method;
  final String description;
  final String reference;
  final bool isLoad;
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, this.plan});

  final Plan? plan;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _gcashNameController = TextEditingController();
  final TextEditingController _gcashMobileController = TextEditingController();
  final TextEditingController _cardNameController = TextEditingController();
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cardExpiryController = TextEditingController();
  final TextEditingController _cardCvvController = TextEditingController();
  final TextEditingController _billingEmailController = TextEditingController();

  String _method = 'gcash';
  bool _processing = false;
  PaymentResult? _success;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.plan != null) {
      _amountController.text = widget.plan!.price.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _gcashNameController.dispose();
    _gcashMobileController.dispose();
    _cardNameController.dispose();
    _cardNumberController.dispose();
    _cardExpiryController.dispose();
    _cardCvvController.dispose();
    _billingEmailController.dispose();
    super.dispose();
  }

  String _digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  Future<void> _pay() async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    String? error;
    var methodLabel = 'GCash';

    if (amount <= 0) {
      error = 'Please type a valid amount.';
    } else if (_method == 'gcash') {
      if (_gcashNameController.text.trim().isEmpty) {
        error = 'Please enter the GCash account name.';
      } else if (_digits(_gcashMobileController.text).length < 10) {
        error = 'Please enter a valid GCash mobile number.';
      }
    } else {
      final cardDigits = _digits(_cardNumberController.text);
      if (_cardNameController.text.trim().isEmpty) {
        error = 'Please enter the full name on the card.';
      } else if (cardDigits.length < 15) {
        error = 'Please enter a valid Visa or Mastercard number.';
      } else if (!RegExp(r'^\d{2}/\d{2}$')
          .hasMatch(_cardExpiryController.text.trim())) {
        error = 'Please enter expiry as MM/YY.';
      } else if (_digits(_cardCvvController.text).length < 3) {
        error = 'Please enter the CVV.';
      } else if (!_billingEmailController.text.contains('@')) {
        error = 'Please enter a valid billing email.';
      } else {
        final brand = cardDigits.startsWith('4') ? 'Visa' : 'Mastercard';
        methodLabel =
            '$brand •••• ${cardDigits.substring(cardDigits.length - 4)}';
      }
    }

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _error = null;
      _processing = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;

    final reference =
        'EC-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final result = PaymentResult(
      amount: amount,
      method: methodLabel,
      description: widget.plan == null
          ? 'Add Load'
          : '${widget.plan!.name} plan payment',
      reference: reference,
      isLoad: widget.plan == null,
    );
    setState(() {
      _processing = false;
      _success = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPlan = widget.plan != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isPlan ? '${widget.plan!.name} Plan' : 'Add Load'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: EcallerLogo(size: 72),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isPlan ? '${widget.plan!.name} Plan' : 'E-Caller Payment',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isPlan
                          ? 'Pay for your E-Caller ${widget.plan!.name} plan${widget.plan!.unit}.'
                          : 'Type the amount you want to add to your E-Caller balance.',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _amountController,
                      readOnly: isPlan,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount (USD)',
                        hintText: 'Type amount',
                        prefixText: '\$ ',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'gcash',
                          label: Text('GCash'),
                          icon: Icon(Icons.account_balance_wallet_outlined),
                        ),
                        ButtonSegment(
                          value: 'card',
                          label: Text('Visa / Mastercard'),
                          icon: Icon(Icons.credit_card_outlined),
                        ),
                      ],
                      selected: {_method},
                      onSelectionChanged: _processing || _success != null
                          ? null
                          : (selection) {
                              setState(() => _method = selection.first);
                            },
                    ),
                    const SizedBox(height: 18),
                    if (_method == 'gcash') ...[
                      TextField(
                        controller: _gcashNameController,
                        decoration: const InputDecoration(
                          labelText: 'GCash account name',
                          hintText: 'Full name',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _gcashMobileController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'GCash mobile number',
                          hintText: '09XX XXX XXXX',
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'In production, the customer authorizes payment inside GCash through the payment gateway.',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ] else ...[
                      TextField(
                        controller: _cardNameController,
                        decoration: const InputDecoration(
                          labelText: 'Full name / Name on card',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _cardNumberController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Card number',
                          hintText: '1234 5678 9012 3456',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _cardExpiryController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Expiry date',
                                hintText: 'MM/YY',
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: TextField(
                              controller: _cardCvvController,
                              obscureText: true,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'CVV',
                                hintText: '123',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _billingEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Billing email',
                          hintText: 'you@example.com',
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Payment gateway is not connected yet, so no real charge will be made. Card details are never stored.',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFD92D20),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (_processing) ...[
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 14),
                      const Text(
                        'Processing payment…',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const Text(
                        'Please do not close this window.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    ] else if (_success != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9F8F1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Checkout complete — not charged yet.\n'
                          'Amount: \$${_success!.amount.toStringAsFixed(2)}\n'
                          'Method: ${_success!.method}\n'
                          'Reference: ${_success!.reference}\n'
                          'Status: Not charged yet — payment gateway is not connected.',
                          style: const TextStyle(
                            color: Color(0xFF0D5C3D),
                            height: 1.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(_success),
                        child: const Text('Done'),
                      ),
                    ] else
                      FilledButton(
                        onPressed: _pay,
                        child: const Text('Pay Now'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
