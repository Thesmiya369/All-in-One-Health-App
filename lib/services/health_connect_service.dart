import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class HealthConnectService {
  Future<bool> openHealthConnectSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    // Health Connect settings deep link (Android only)
    final candidates = [
      Uri.parse('healthconnect://settings'),
      Uri.parse('android-app://com.google.android.apps.healthdata'),
      Uri.parse('market://details?id=com.google.android.apps.healthdata'),
      Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata'),
    ];

    for (final uri in candidates) {
      if (await canLaunchUrl(uri)) {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return true;
      }
    }
    return false;
  }

  Future<bool> openGoogleFit() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    final candidates = [
      Uri.parse('android-app://com.google.android.apps.fitness'),
      Uri.parse('market://details?id=com.google.android.apps.fitness'),
      Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.apps.fitness'),
    ];
    for (final uri in candidates) {
      if (await canLaunchUrl(uri)) {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return true;
      }
    }
    return false;
  }
}

final healthConnectProvider = Provider<HealthConnectService>((ref) => HealthConnectService());
