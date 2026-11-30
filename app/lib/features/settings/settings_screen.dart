import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import 'locale_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _languageNames = {'en': 'English', 'uz': 'O‘zbekcha', 'ru': 'Русский'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = ref.watch(authProvider).value;
    final picked = ref.watch(localeSettingProvider)?.languageCode;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: l10n.back, icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: Text(l10n.settings, style: displayStyle(20)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (user != null)
            AppCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primarySoft,
                    child: Text(
                      (user.name.isNotEmpty ? user.name : user.email).characters.first.toUpperCase(),
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (user.name.isNotEmpty) Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(user.email, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Text(l10n.language, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: RadioGroup<String?>(
              groupValue: picked,
              onChanged: (code) => ref.read(localeSettingProvider.notifier).set(code),
              child: Column(
                children: [
                  RadioListTile<String?>(value: null, title: Text(l10n.systemLanguage)),
                  for (final entry in _languageNames.entries)
                    RadioListTile<String?>(value: entry.key, title: Text(entry.value)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.about, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.aboutText, style: const TextStyle(height: 1.4)),
                const SizedBox(height: 8),
                Text(AppConfig.apiUrl, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => ref.read(authProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
            label: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }
}
