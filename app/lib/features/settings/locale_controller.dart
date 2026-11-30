import 'dart:ui';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/storage/local_db.dart';

part 'locale_controller.g.dart';

const supportedLanguages = ['en', 'uz', 'ru'];

/// The language the user picked in settings, or null to follow the phone.
@Riverpod(keepAlive: true)
class LocaleSetting extends _$LocaleSetting {
  @override
  Locale? build() {
    final code = LocalDb.settings.get('locale') as String?;
    return code == null ? null : Locale(code);
  }

  Future<void> set(String? code) async {
    if (code == null) {
      await LocalDb.settings.delete('locale');
      state = null;
    } else {
      await LocalDb.settings.put('locale', code);
      state = Locale(code);
    }
  }
}

/// The language AI answers in: the app's language, falling back to English.
@riverpod
String aiLanguage(Ref ref) {
  final picked = ref.watch(localeSettingProvider)?.languageCode;
  final code = picked ?? PlatformDispatcher.instance.locale.languageCode;
  return supportedLanguages.contains(code) ? code : 'en';
}
