// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'locale_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The language the user picked in settings, or null to follow the phone.

@ProviderFor(LocaleSetting)
final localeSettingProvider = LocaleSettingProvider._();

/// The language the user picked in settings, or null to follow the phone.
final class LocaleSettingProvider
    extends $NotifierProvider<LocaleSetting, Locale?> {
  /// The language the user picked in settings, or null to follow the phone.
  LocaleSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localeSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localeSettingHash();

  @$internal
  @override
  LocaleSetting create() => LocaleSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Locale? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Locale?>(value),
    );
  }
}

String _$localeSettingHash() => r'8f0c43166849a98cbfb980f65e353637ffbcadc9';

/// The language the user picked in settings, or null to follow the phone.

abstract class _$LocaleSetting extends $Notifier<Locale?> {
  Locale? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Locale?, Locale?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Locale?, Locale?>,
              Locale?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The language AI answers in: the app's language, falling back to English.

@ProviderFor(aiLanguage)
final aiLanguageProvider = AiLanguageProvider._();

/// The language AI answers in: the app's language, falling back to English.

final class AiLanguageProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// The language AI answers in: the app's language, falling back to English.
  AiLanguageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'aiLanguageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$aiLanguageHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return aiLanguage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$aiLanguageHash() => r'8fc431fddb40a0b07fd04eb82c5d12b001819eba';
