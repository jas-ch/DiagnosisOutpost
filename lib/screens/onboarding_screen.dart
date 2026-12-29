import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_info.dart';
import '../services/onboarding_service.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;
  bool _ageVerified = false;
  bool _termsAgreed = false;
  bool _privacyAgreed = false;
  bool _disclaimerAgreed = false;
  bool _analyticsOptIn = true;

  static const _pages = 6;

  bool get _isRequiredScreen => _currentPage == 0 || _currentPage == 1;

  bool get _canAdvance {
    return switch (_currentPage) {
      0 => _ageVerified,
      1 => _termsAgreed && _privacyAgreed && _disclaimerAgreed,
      _ => true,
    };
  }

  void _next() {
    if (!_canAdvance) return;

    if (_currentPage == 1) {
      _recordConsent();
    }

    if (_currentPage < _pages - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  Future<void> _recordConsent() async {
    final record = ConsentRecord(
      ageVerified: _ageVerified,
      termsAgreed: _termsAgreed,
      privacyAgreed: _privacyAgreed,
      disclaimerAgreed: _disclaimerAgreed,
      termsVersion: AppInfo.termsVersion,
      privacyVersion: AppInfo.privacyVersion,
      disclaimerVersion: AppInfo.disclaimerVersion,
      consentTimestamp: DateTime.now().toUtc().toIso8601String(),
    );
    await OnboardingService.setConsent(record);
  }

  Future<void> _finish() async {
    await OnboardingService.markComplete();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  void _skip() {
    _finish();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: _isRequiredScreen
                  ? const SizedBox.shrink()
                  : TextButton(
                      onPressed: _skip,
                      child: const Text('Skip'),
                    ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _currentPage = index),
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _AgeVerificationPage(
                    value: _ageVerified,
                    onChanged: (v) => setState(() => _ageVerified = v),
                  ),
                  _ConsentPage(
                    termsAgreed: _termsAgreed,
                    privacyAgreed: _privacyAgreed,
                    disclaimerAgreed: _disclaimerAgreed,
                    onTermsChanged: (v) => setState(() => _termsAgreed = v),
                    onPrivacyChanged: (v) => setState(() => _privacyAgreed = v),
                    onDisclaimerChanged: (v) =>
                        setState(() => _disclaimerAgreed = v),
                    onOpenTerms: () => _openUrl(AppInfo.termsUrl),
                    onOpenPrivacy: () => _openUrl(AppInfo.privacyUrl),
                    onOpenDisclaimer: () => _openUrl(AppInfo.disclaimerUrl),
                  ),
                  _SplashPage(),
                  _PrivacyPromisePage(),
                  _DisclaimerPage(),
                  _OptInPage(
                    value: _analyticsOptIn,
                    onChanged: (v) => setState(() => _analyticsOptIn = v),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Row(
                    children: List.generate(
                      _pages,
                      (index) => Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentPage == index
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _canAdvance ? _next : null,
                    child: Text(_currentPage == _pages - 1 ? 'Get Started' : 'Next'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgeVerificationPage extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _AgeVerificationPage({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cake_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Age Verification',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'You must be at least 13 years old to use Diagnosis Outpost.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          const Text(
            'Are you 13 or older?',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('No'),
                selected: value == false,
                onSelected: (_) => onChanged(false),
              ),
              const SizedBox(width: 16),
              ChoiceChip(
                label: const Text('Yes'),
                selected: value == true,
                onSelected: (_) => onChanged(true),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (value == false)
            const Text(
              'Sorry, you must be at least 13 years old to continue.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }
}

class _ConsentPage extends StatelessWidget {
  final bool termsAgreed;
  final bool privacyAgreed;
  final bool disclaimerAgreed;
  final ValueChanged<bool> onTermsChanged;
  final ValueChanged<bool> onPrivacyChanged;
  final ValueChanged<bool> onDisclaimerChanged;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;
  final VoidCallback onOpenDisclaimer;

  const _ConsentPage({
    required this.termsAgreed,
    required this.privacyAgreed,
    required this.disclaimerAgreed,
    required this.onTermsChanged,
    required this.onPrivacyChanged,
    required this.onDisclaimerChanged,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
    required this.onOpenDisclaimer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.fact_check_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Terms & Privacy',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Before you continue, please review and agree to the following:',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            CheckboxListTile(
              value: termsAgreed,
              onChanged: (v) => onTermsChanged(v ?? false),
              title: Wrap(
                children: [
                  const Text('I have read and agree to the '),
                  GestureDetector(
                    onTap: onOpenTerms,
                    child: Text(
                      'Terms of Service',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text('.'),
                ],
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            CheckboxListTile(
              value: privacyAgreed,
              onChanged: (v) => onPrivacyChanged(v ?? false),
              title: Wrap(
                children: [
                  const Text('I have read and agree to the '),
                  GestureDetector(
                    onTap: onOpenPrivacy,
                    child: Text(
                      'Privacy Policy',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text('.'),
                ],
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            CheckboxListTile(
              value: disclaimerAgreed,
              onChanged: (v) => onDisclaimerChanged(v ?? false),
              title: Wrap(
                children: [
                  const Text(
                    'I understand that Diagnosis Outpost provides informational health awareness only. '
                    'It is not medical advice, diagnosis, treatment, or a substitute for professional '
                    'medical care. ',
                  ),
                  GestureDetector(
                    onTap: onOpenDisclaimer,
                    child: Text(
                      'Learn more',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text('.'),
                ],
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.health_and_safety,
            size: 80,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Diagnosis Outpost',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Community Outbreak Sentinel',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          const Text(
            'Real-time outbreak intelligence, on-device risk checks, and civic health awareness — all in one place.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PrivacyPromisePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.privacy_tip_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Privacy First',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Diagnosis Outpost is designed for health awareness. Your health signals are processed on your device whenever possible. Otherwise, you may opt in to send media information — such as recorded audio or photos taken — to our backend for analysis, which will only be processed in memory and not stored.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'Your location is used only to show nearby outbreak signals and is never sold or shared with advertisers.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _DisclaimerPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Medical Disclaimer',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          const Text(
            'This app is for educational and civic awareness purposes only. It is not a substitute for professional medical advice, diagnosis, or treatment.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'If you have serious symptoms or are worried about your health, please contact a healthcare provider or emergency services.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _OptInPage extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _OptInPage({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Help the Community',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          const Text(
            'You can anonymously share outbreak signal data to help public health agencies spot trends faster. No personal information is included.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            value: value,
            onChanged: onChanged,
            title: const Text('Share anonymous signals'),
            subtitle: const Text('You can change this later in settings.'),
          ),
        ],
      ),
    );
  }
}
