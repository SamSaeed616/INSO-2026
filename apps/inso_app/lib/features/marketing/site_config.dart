import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../../core/network/api_client.dart';

final siteConfigProvider = FutureProvider<SiteConfig>((ref) async {
  final result = await ref
      .watch(apiProvider)
      .get<Map<String, Object?>>('/api/site/config');
  return SiteConfig(result.data ?? const {});
});

class SiteConfig {
  SiteConfig(this._data);
  final Map<String, Object?> _data;
  bool get maintenance => _data['maintenanceMode'] == true;
  bool get registration => _data['registrationOpen'] != false;
  String announcement(BuildContext context) =>
      _data['announcementEnabled'] == true
      ? tr(
          context,
          _data['announcementEn'] as String? ?? '',
          _data['announcementAr'] as String? ?? '',
        )
      : '';
}
