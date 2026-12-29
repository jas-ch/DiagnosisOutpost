import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_info.dart';
import 'api_service.dart';

/// Consent record persisted locally and submitted to the backend.
class ConsentRecord {
  final bool ageVerified;
  final bool termsAgreed;
  final bool privacyAgreed;
  final bool disclaimerAgreed;
  final String termsVersion;
  final String privacyVersion;
  final String disclaimerVersion;
  final String consentTimestamp;

  const ConsentRecord({
    required this.ageVerified,
    required this.termsAgreed,
    required this.privacyAgreed,
    required this.disclaimerAgreed,
    required this.termsVersion,
    required this.privacyVersion,
    required this.disclaimerVersion,
    required this.consentTimestamp,
  });

  Map<String, dynamic> toJson() => {
        'ageVerified': ageVerified,
        'termsAgreed': termsAgreed,
        'privacyAgreed': privacyAgreed,
        'disclaimerAgreed': disclaimerAgreed,
        'termsVersion': termsVersion,
        'privacyVersion': privacyVersion,
        'disclaimerVersion': disclaimerVersion,
        'consentTimestamp': consentTimestamp,
      };

  factory ConsentRecord.fromJson(Map<String, dynamic> json) => ConsentRecord(
        ageVerified: json['ageVerified'] as bool? ?? false,
        termsAgreed: json['termsAgreed'] as bool? ?? false,
        privacyAgreed: json['privacyAgreed'] as bool? ?? false,
        disclaimerAgreed: json['disclaimerAgreed'] as bool? ?? false,
        termsVersion: json['termsVersion'] as String? ?? '',
        privacyVersion: json['privacyVersion'] as String? ?? '',
        disclaimerVersion: json['disclaimerVersion'] as String? ?? '',
        consentTimestamp: json['consentTimestamp'] as String? ?? '',
      );
}

/// Tracks onboarding completion and clickwrap consent.
class OnboardingService {
  static const _completeKey = 'onboarding_complete';
  static const _consentKey = 'onboarding_consent';

  static Future<bool> isComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completeKey) ?? false;
  }

  static Future<ConsentRecord?> getConsent() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_consentKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ConsentRecord.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns true if the user has not completed onboarding or the saved
  /// consent versions are older than the current app versions.
  static Future<bool> needsConsent() async {
    if (!await isComplete()) return true;
    final consent = await getConsent();
    if (consent == null) return true;
    return consent.termsVersion != AppInfo.termsVersion ||
        consent.privacyVersion != AppInfo.privacyVersion ||
        consent.disclaimerVersion != AppInfo.disclaimerVersion;
  }

  /// Persist consent locally, submit it to the backend, and mark onboarding
  /// complete. The backend submission is best-effort and must not block the
  /// user flow.
  static Future<void> setConsent(ConsentRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_consentKey, jsonEncode(record.toJson()));

    try {
      await ApiService.submitConsent(
        ageVerified: record.ageVerified,
        termsAgreed: record.termsAgreed,
        privacyAgreed: record.privacyAgreed,
        disclaimerAgreed: record.disclaimerAgreed,
        termsVersion: record.termsVersion,
        privacyVersion: record.privacyVersion,
        disclaimerVersion: record.disclaimerVersion,
        consentTimestamp: record.consentTimestamp,
      );
    } catch (_) {
      // Best-effort; local consent is authoritative for the app flow.
    }
  }

  static Future<void> markComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_completeKey, true);
  }

  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_completeKey);
    await prefs.remove(_consentKey);
  }
}
