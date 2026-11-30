import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'features/expenses/expenses_providers.dart';
import 'features/settings/locale_controller.dart';
import 'l10n/app_localizations.dart';

class SnapspendApp extends ConsumerStatefulWidget {
  const SnapspendApp({super.key});

  @override
  ConsumerState<SnapspendApp> createState() => _SnapspendAppState();
}

class _SnapspendAppState extends ConsumerState<SnapspendApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // first sync as soon as the app starts
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(syncControllerProvider.notifier).run());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // coming back to the app is a good moment to sync
    if (state == AppLifecycleState.resumed) ref.read(syncControllerProvider.notifier).run();
  }

  @override
  Widget build(BuildContext context) {
    // keeps the sync listeners (internet back, month changed) alive
    ref.watch(syncControllerProvider);

    return MaterialApp.router(
      title: 'Snapspend',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
      locale: ref.watch(localeSettingProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      // material_ui and cupertino_ui ship their own localization delegates
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
    );
  }
}
