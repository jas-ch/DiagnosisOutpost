import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diagnosis_odyssey/constants/app_info.dart';
import 'package:diagnosis_odyssey/services/onboarding_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OnboardingService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('isComplete returns false by default', () async {
      final complete = await OnboardingService.isComplete();
      expect(complete, isFalse);
    });

    test('markComplete persists completion', () async {
      await OnboardingService.markComplete();
      final complete = await OnboardingService.isComplete();
      expect(complete, isTrue);
    });

    test('reset clears completion and consent', () async {
      await OnboardingService.markComplete();
      await OnboardingService.setConsent(const ConsentRecord(
        ageVerified: true,
        termsAgreed: true,
        privacyAgreed: true,
        disclaimerAgreed: true,
        termsVersion: AppInfo.termsVersion,
        privacyVersion: AppInfo.privacyVersion,
        disclaimerVersion: AppInfo.disclaimerVersion,
        consentTimestamp: '2026-12-28T06:00:00Z',
      ));
      await OnboardingService.reset();
      final complete = await OnboardingService.isComplete();
      expect(complete, isFalse);
      expect(await OnboardingService.getConsent(), isNull);
    });

    test('needsConsent returns true when onboarding is not complete', () async {
      expect(await OnboardingService.needsConsent(), isTrue);
    });

    test('needsConsent returns false after consent with current versions',
        () async {
      await OnboardingService.setConsent(const ConsentRecord(
        ageVerified: true,
        termsAgreed: true,
        privacyAgreed: true,
        disclaimerAgreed: true,
        termsVersion: AppInfo.termsVersion,
        privacyVersion: AppInfo.privacyVersion,
        disclaimerVersion: AppInfo.disclaimerVersion,
        consentTimestamp: '2026-12-28T06:00:00Z',
      ));
      await OnboardingService.markComplete();
      expect(await OnboardingService.needsConsent(), isFalse);
    });

    test('needsConsent returns true when saved versions are stale', () async {
      await OnboardingService.setConsent(const ConsentRecord(
        ageVerified: true,
        termsAgreed: true,
        privacyAgreed: true,
        disclaimerAgreed: true,
        termsVersion: '2026-01-01T00:00:00Z',
        privacyVersion: '2026-01-01T00:00:00Z',
        disclaimerVersion: '2026-01-01T00:00:00Z',
        consentTimestamp: '2026-01-01T00:00:00Z',
      ));
      await OnboardingService.markComplete();
      expect(await OnboardingService.needsConsent(), isTrue);
    });

    test('needsConsent returns true when disclaimer version is stale',
        () async {
      await OnboardingService.setConsent(const ConsentRecord(
        ageVerified: true,
        termsAgreed: true,
        privacyAgreed: true,
        disclaimerAgreed: true,
        termsVersion: AppInfo.termsVersion,
        privacyVersion: AppInfo.privacyVersion,
        disclaimerVersion: '2026-01-01T00:00:00Z',
        consentTimestamp: '2026-01-01T00:00:00Z',
      ));
      await OnboardingService.markComplete();
      expect(await OnboardingService.needsConsent(), isTrue);
    });

    test('getConsent returns the saved record', () async {
      final record = ConsentRecord(
        ageVerified: true,
        termsAgreed: true,
        privacyAgreed: true,
        disclaimerAgreed: true,
        termsVersion: AppInfo.termsVersion,
        privacyVersion: AppInfo.privacyVersion,
        disclaimerVersion: AppInfo.disclaimerVersion,
        consentTimestamp: DateTime.utc(2026, 12, 28, 6).toIso8601String(),
      );
      await OnboardingService.setConsent(record);
      final saved = await OnboardingService.getConsent();
      expect(saved, isNotNull);
      expect(saved!.ageVerified, isTrue);
      expect(saved.termsAgreed, isTrue);
      expect(saved.privacyAgreed, isTrue);
      expect(saved.disclaimerAgreed, isTrue);
      expect(saved.termsVersion, AppInfo.termsVersion);
      expect(saved.privacyVersion, AppInfo.privacyVersion);
      expect(saved.disclaimerVersion, AppInfo.disclaimerVersion);
    });
  });
}
