import 'dart:async';

import 'package:flutter/material.dart';

const Color kEcallerPink = Color(0xFFEC4899);
const Color kEcallerPurple = Color(0xFF8B5CF6);
const Color kEcallerPlum = Color(0xFF5B355F);
const Color kEcallerPlumLight = Color(0xFF71466F);
const Color kEcallerBg = Color(0xFFF7F3FA);
const Color kEcallerBorder = Color(0xFFeadff0);
const String kSupportEmail = 'ermaliehva.2026@gmail.com';
const String kSupportNumber = '+639659015578';

void main() {
  runApp(const EcallerApp());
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
      home: const LoginPage(),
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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _continue(String name, {String photoUrl = ''}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OnboardingPage(initialName: name, photoUrl: photoUrl),
      ),
    );
  }

  Future<void> _googleLogin() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final photo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose a Google account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Google profile name, email and photo will be used in E-Caller.'),
            const SizedBox(height: 12),
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Google name')),
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Google email')),
            TextField(controller: photo, decoration: const InputDecoration(labelText: 'Google profile photo URL')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Continue')),
        ],
      ),
    );
    if (ok == true) {
      _continue(
        name.text.trim().isEmpty ? email.text.split('@').first : name.text.trim(),
        photoUrl: photo.text.trim(),
      );
    }
  }

  void _emailLogin() {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid email address.')),
      );
      return;
    }
    _continue(email.split('@').first);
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
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _googleLogin,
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
                          onPressed: _emailLogin,
                          child: const Text('Login'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () => _continue('Guest'),
                          child: const Text('Continue as Guest'),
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
  const OnboardingPage({super.key, required this.initialName, this.photoUrl = ''});

  final String initialName;
  final String photoUrl;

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
  String _accountType = 'Personal';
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

  void _finish() {
    if (_accountType == 'Business' &&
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
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => EcallerHome(userName: name, accountType: _accountType, photoUrl: widget.photoUrl),
      ),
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
                    const Text(
                      'Set up your E-Caller account',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose how you will use E-Caller.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _choiceCard(
                          'Personal',
                          'For your own virtual number, calls and SMS.',
                          Icons.person_outline,
                        ),
                        const SizedBox(width: 14),
                        _choiceCard(
                          'Business',
                          'For teams, agents, IVR routing and shared numbers.',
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
                      onPressed: _finish,
                      child: const Text('Continue to Dashboard'),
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
  });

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
  final TextEditingController _replyController = TextEditingController();
  final TextEditingController _callboxSearchController =
      TextEditingController();
  String _historyFilter = 'All';
  final List<String> _chatMessages = ['Please send the quotation today.'];
  bool _voicemailStarted = false;
  bool _voicemailPlaying = false;
  int _voicemailSeconds = 0;
  Timer? _voicemailTimer;
  String _playingRecording = '';

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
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
  final List<CallItem> _calls = [
    const CallItem(
      name: 'Maria Santos',
      number: '+63 917 555 0142',
      type: 'Missed',
      time: 'Today, 9:42 AM',
      duration: '—',
      recorded: false,
    ),
    const CallItem(
      name: 'John Reyes',
      number: '+1 555 010 7788',
      type: 'Incoming',
      time: 'Today, 8:15 AM',
      duration: '6:24',
      recorded: true,
    ),
    const CallItem(
      name: 'Ana Cruz',
      number: '+63 928 555 0190',
      type: 'Outgoing',
      time: 'Yesterday, 4:03 PM',
      duration: '3:41',
      recorded: true,
    ),
  ];

  final List<Map<String, String>> _numbers = [];

  final List<Map<String, String>> _contacts = [
    {'name': 'Maria Santos', 'number': '+63 917 555 0142', 'note': 'Customer'},
    {
      'name': 'John Reyes',
      'number': '+1 555 010 7788',
      'note': 'Business partner',
    },
    {'name': 'Ana Cruz', 'number': '+63 928 555 0190', 'note': 'Supplier'},
  ];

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
  void dispose() {
    _quickDialController.dispose();
    _dialController.dispose();
    _contactSearchController.dispose();
    _transcriptSearchController.dispose();
    _replyController.dispose();
    _callboxSearchController.dispose();
    _voicemailTimer?.cancel();
    _callTimer?.cancel();
    super.dispose();
  }

  String _money(double value) => '\$${value.toStringAsFixed(2)}';

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  Future<void> _openPayment({Plan? plan}) async {
    final result = await Navigator.of(context).push<PaymentResult>(
      MaterialPageRoute(builder: (_) => PaymentPage(plan: plan)),
    );
    if (result == null || !mounted) return;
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

  void _startCall(String number, {bool freeSupportCall = false}) {
    final cleanNumber = number.trim();
    if (cleanNumber.isEmpty) {
      _toast('Enter a phone number first.');
      return;
    }
    if (!freeSupportCall && _balance <= 0) {
      _toast('You need load before making a call.');
      _openPayment();
      return;
    }
    setState(() {
      _selectedIndex = 2;
      _dialController.text = cleanNumber;
      _activeCallNumber = cleanNumber;
      _callSeconds = 0;
      _muted = false;
      _onHold = false;
      _speaker = false;
      _recordingCall = _autoRecord;
    });
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callSeconds++);
    });
  }

  void _endCall() {
    _callTimer?.cancel();
    final minutes = _callSeconds <= 60 ? 1 : (_callSeconds / 60).ceil();
    final isPhilippines = _activeCallNumber
        .replaceAll(' ', '')
        .startsWith('+63');
    final rate = isPhilippines ? 1.49 : 0.99;
    final cost = minutes * rate > _balance ? _balance : minutes * rate;
    setState(() {
      _balance -= cost;
      _calls.insert(
        0,
        CallItem(
          name: 'Outgoing Call',
          number: _activeCallNumber,
          type: 'Outgoing',
          time: 'Just now',
          duration: _formatTime(_callSeconds),
          recorded: _autoRecord,
        ),
      );
      _activeCallNumber = '';
      _callSeconds = 0;
    });
    _toast('Call ended. Charge: ${_money(cost)}');
  }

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
                      selected: selected,
                      selectedTileColor: Colors.white24,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                      leading: Icon(
                        item.icon,
                        color: selected ? Colors.white : Colors.white70,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      trailing: item.title == 'Callbox'
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: kEcallerPink,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                '3',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                          : null,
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
                        onPressed: () {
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
            if (call.recorded) const Chip(label: Text('Recorded')),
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
                                hintText: '+1 555 010 1234',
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

  Widget _callboxPage() {
    final items = [
      (
        'Maria Santos',
        'Missed call · +63 917 555 0142',
        Icons.call_missed,
        'Call back',
      ),
      (
        'John Reyes',
        'SMS: “Please send the quotation today.”',
        Icons.sms_outlined,
        'Reply',
      ),
      (
        'Voicemail',
        'New voicemail on +1 555-0100',
        Icons.voicemail_outlined,
        'Listen',
      ),
    ];
    final callboxQuery = _callboxSearchController.text.toLowerCase();
    final visibleItems = items
        .where(
          (item) =>
              '${item.$1} ${item.$2} ${item.$4}'
                  .toLowerCase()
                  .contains(callboxQuery),
        )
        .toList();
    return _pageShell(
      Column(
        children: [
          TextField(
            controller: _callboxSearchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search calls, SMS and voicemail',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'John Reyes · SMS',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  ..._chatMessages.map(
                    (message) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Align(
                        alignment: message == _chatMessages.first
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: message == _chatMessages.first
                                ? const Color(0xFFF3E8FF)
                                : kEcallerPink,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            message,
                            style: TextStyle(
                              color: message == _chatMessages.first
                                  ? Colors.black87
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _replyController,
                          decoration: const InputDecoration(
                            hintText: 'Write a reply...',
                          ),
                          onSubmitted: (_) => _sendReply(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _sendReply,
                        child: const Text('Send'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (visibleItems.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No calls, SMS or voicemail found.'),
              ),
            ),
          ...visibleItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(child: Icon(item.$3)),
                  title: Text(
                    item.$1,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(item.$2),
                  trailing: TextButton(
                    onPressed: () {
                      if (item.$4 == 'Call back') {
                        _startCall('+63 917 555 0142');
                      } else if (item.$4 == 'Listen') {
                        _toggleVoicemail();
                      } else if (item.$4 == 'Reply') {
                        _showCallboxReply();
                      }
                    },
                    child: Text(item.$4),
                  ),
                ),
              ),
            ),
          ),
          if (_voicemailStarted)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton.filled(
                          onPressed: _toggleVoicemail,
                          icon: Icon(
                            _voicemailPlaying ? Icons.pause : Icons.play_arrow,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: _voicemailSeconds / 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${_formatTime(_voicemailSeconds)} / 0:24'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Transcript: “Hello, this is Maria. Please call me back about my appointment tomorrow. Thank you.”',
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _toggleVoicemail() {
    if (_voicemailPlaying) {
      _voicemailTimer?.cancel();
      setState(() => _voicemailPlaying = false);
      return;
    }
    setState(() {
      _voicemailStarted = true;
      _voicemailPlaying = true;
      if (_voicemailSeconds >= 24) _voicemailSeconds = 0;
    });
    _voicemailTimer?.cancel();
    _voicemailTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _voicemailSeconds++;
        if (_voicemailSeconds >= 24) {
          _voicemailSeconds = 24;
          _voicemailPlaying = false;
          _voicemailTimer?.cancel();
        }
      });
    });
  }

  void _sendReply() {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _chatMessages.add(text);
      _replyController.clear();
    });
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
                      DropdownButtonFormField<String>(
                        value: _numbers.any((n) => n['number'] == _callFrom)
                            ? _callFrom
                            : (_numbers.isEmpty ? null : _numbers.first['number']),
                        hint: const Text('No virtual number yet — add one in My Numbers'),
                        decoration: const InputDecoration(
                          labelText: 'Call from',
                        ),
                        items: _numbers
                            .map(
                              (n) => DropdownMenuItem(
                                value: n['number'],
                                child: Text("${n['number']} · ${n['country']}"),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _callFrom = value);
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
                                'Calling $_activeCallNumber',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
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
                                    onPressed: () =>
                                        setState(() => _muted = !_muted),
                                    child: Text(_muted ? 'Unmute' : 'Mute'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () =>
                                        setState(() => _onHold = !_onHold),
                                    child: Text(_onHold ? 'Resume' : 'Hold'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () =>
                                        setState(() => _speaker = !_speaker),
                                    child: Text(
                                      _speaker ? 'Speaker On' : 'Speaker',
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => setState(
                                      () => _recordingCall = !_recordingCall,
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
                children: const [
                  Text(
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
                  Text(
                    'A recording notice should play before real recorded calls.',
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

  Future<void> _showCallboxReply() async {
    final message = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reply to John Reyes'),
        content: TextField(
          controller: message,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Write your reply...'),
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
      setState(() => _chatMessages.add(message.text.trim()));
      _toast('Reply sent.');
    }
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
      setState(() => _activeCallNumber = number.text.trim());
      _toast('Call transferred to ${number.text.trim()}.');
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

  Future<void> _showAddNumber() async {
    var country = 'United States';
    var assigned = 'Main line';
    final prefixes = {
      'United States': '+1 555-01',
      'Canada': '+1 555-02',
      'United Kingdom': '+44 20 7946 0',
      'Philippines': '+63 2 8555 01',
    };
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Number'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: country,
                decoration: const InputDecoration(labelText: 'Country'),
                items: prefixes.keys
                    .map(
                      (name) =>
                          DropdownMenuItem(value: name, child: Text(name)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => country = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: assigned,
                decoration: const InputDecoration(labelText: 'Assigned to'),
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Add Number'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      var suffix = _numbers.length;
      var number =
          '${prefixes[country]}${suffix.toString().padLeft(2, '0')}';
      while (_numbers.any((item) => item['number'] == number)) {
        suffix++;
        number = '${prefixes[country]}${suffix.toString().padLeft(2, '0')}';
      }
      setState(() {
        _numbers.add({
          'number': number,
          'country': country,
          'status': 'Active',
          'assigned': assigned,
        });
      });
      _toast('$number added and active.');
    }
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
              FilledButton.icon(
                onPressed: _showAddNumber,
                icon: const Icon(Icons.add),
                label: const Text('Add Number'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_numbers.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(24), child: Text('No virtual number yet. Click Add Number to choose a country and get your number.'))),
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
                              '${number['country']}\nAssigned to: ${_effectiveAssignment(number)}',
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
      setState(
        () => _contacts.insert(0, {
          'name': name.text.trim(),
          'number': number.text.trim(),
          'note': note.text.trim().isEmpty ? 'Contact' : note.text.trim(),
        }),
      );
      _toast('Contact saved.');
    }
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
      setState(() => _chatMessages.add(message.text.trim()));
      _toast('SMS sent to ${contact['name']}.');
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
                child: Text('No contacts found.'),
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

  Widget _recordingCard({
    required String title,
    required String meta,
    required String summary,
    required List<String> keyPoints,
    required List<String> actionItems,
    required List<List<String>> transcript,
  }) {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: CircleAvatar(
          backgroundColor: kEcallerPurple,
          child: IconButton(
            onPressed: () => setState(
              () => _playingRecording = _playingRecording == title ? '' : title,
            ),
            icon: Icon(
              _playingRecording == title ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
            ),
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text(meta),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_aiSummaries)
                  const Text(
                    'AI summaries are off. Turn them on in Settings.',
                    style: TextStyle(color: Colors.black54),
                  ),
                if (_aiSummaries)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kEcallerBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI Summary',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      Text(summary),
                      const SizedBox(height: 12),
                      const Text(
                        'Key points',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      ...keyPoints.map((point) => Text('• $point')),
                      const SizedBox(height: 12),
                      const Text(
                        'Action items',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      ...actionItems.map((item) => Text('• $item')),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Transcript — both speakers',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                if (!_autoTranscribe)
                  const Text(
                    'Auto-transcribe is off. Turn it on in Settings.',
                    style: TextStyle(color: Colors.black54),
                  ),
                if (_autoTranscribe)
                ...transcript.map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 2,
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(
                            line[0],
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        SizedBox(
                          width: 52,
                          child: Text(
                            line[1],
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ),
                        SizedBox(width: 560, child: Text(line[2])),
                      ],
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

  Widget _recordingsPage() {
    final query = _transcriptSearchController.text.trim().toLowerCase();
    bool matches(String haystack) =>
        query.isEmpty || haystack.toLowerCase().contains(query);
    final showJohn = matches(
      'John Reyes Quotation follow-up updated quotation delivery schedule payment terms send it today',
    );
    final showAna = matches(
      'Ana Cruz Delivery schedule confirmed call one hour before arrival tomorrow morning',
    );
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
              const Text('Auto-record'),
              Switch(
                value: _autoRecord,
                onChanged: (value) => setState(() => _autoRecord = value),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _transcriptSearchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search transcripts',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          if (!showJohn && !showAna)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No recordings found.'),
              ),
            ),
          if (showJohn)
          _recordingCard(
            title: 'John Reyes — Quotation follow-up',
            meta: 'Today, 8:15 AM · 6:24 · +1 555-0100',
            summary: 'John asked for the updated quotation and wants it sent today. He also asked about delivery time and payment terms.',
            keyPoints: const [
              'Updated quotation requested',
              'Delivery schedule to confirm',
              'Payment terms to include',
            ],
            actionItems: const [
              'Send quotation today',
              'Confirm delivery date',
            ],
            transcript: const [
              [
                'Agent',
                '00:04',
                'Hello John, this is E-Caller support. How can I help you?',
              ],
              [
                'John Reyes',
                '00:11',
                'Hi, I am following up on the quotation you promised yesterday.',
              ],
              [
                'Agent',
                '00:20',
                'Yes, we are finalizing it now and we can send it today.',
              ],
              [
                'John Reyes',
                '00:31',
                'Please include the delivery schedule and payment terms.',
              ],
              [
                'Agent',
                '00:42',
                'Of course. I will send the complete quotation this afternoon.',
              ],
            ],
          ),
          if (showJohn && showAna) const SizedBox(height: 12),
          if (showAna)
          _recordingCard(
            title: 'Ana Cruz — Delivery schedule',
            meta: 'Yesterday, 4:03 PM · 3:41 · +63 2 8555 0100',
            summary: 'Ana confirmed the delivery schedule and requested a call one hour before arrival.',
            keyPoints: const ['Delivery confirmed', 'Call before arrival'],
            actionItems: const ['Notify Ana one hour before delivery'],
            transcript: const [
              [
                'Agent',
                '00:03',
                'Hello Ana, I am calling to confirm tomorrow’s delivery.',
              ],
              [
                'Ana Cruz',
                '00:12',
                'Yes, tomorrow morning is okay. Please call me one hour before arrival.',
              ],
              [
                'Agent',
                '00:24',
                'Noted. We will call you before the delivery team leaves.',
              ],
            ],
          ),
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
      ('Agent One', 'Sales', 'Online'),
      ('Agent Two', 'Support', 'Away'),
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
                onPressed: () => _toast('IVR settings saved.'),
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
      setState(() => _selectedIndex = 1);
      _toggleVoicemail();
    } else if (destination == 'Billing') {
      setState(() => _selectedIndex = 7);
    } else if (destination == 'Forward to mobile') {
      setState(() => _selectedIndex = 2);
      _toast('Forwarding caller to your mobile number.');
    } else if (destination == 'Play closed message') {
      _toast('Playing closed message to caller.');
    } else {
      setState(() => _selectedIndex = widget.accountType == 'Business' ? 8 : 12);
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
                          'It shows what both speakers said, with speaker labels and timestamps. The AI summary shows key points and action items.',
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
                onPressed: () => _toast(
                  _notifications
                      ? 'No new notifications.'
                      : 'Notifications are off. Turn them on in Settings.',
                ),
                icon: Icon(
                  _notifications
                      ? Icons.notifications_outlined
                      : Icons.notifications_off_outlined,
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: isWide
              ? Row(
                  children: [
                    _sidebar(),
                    Expanded(child: _currentPage()),
                  ],
                )
              : _currentPage(),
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
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inbox_outlined),
                      label: 'Callbox',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.dialpad_outlined),
                      label: 'Dialer',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      label: 'Billing',
                    ),
                    NavigationDestination(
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
