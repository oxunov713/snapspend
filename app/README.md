# Snapspend app

Flutter client for Snapspend. Riverpod 3 with code generation, go_router, Dio, Hive CE.

## Run

```bash
flutter pub get
dart run build_runner build        # generates the *.g.dart provider files
flutter run --dart-define=API_URL=http://10.0.2.2:8080
```

`API_URL` defaults to `http://10.0.2.2:8080`, the host machine as seen from the Android emulator. Debug builds allow plain `http`; release builds expect an `https` server.

## Structure

```
lib/
  main.dart, app.dart        Hive init, ProviderScope, MaterialApp.router, localization
  core/
    api/                     Dio + auth interceptor, ApiException, SSE parser
    storage/                 Hive boxes, token in secure storage
    router.dart, shell.dart  routes, auth redirect, bottom navigation
    money.dart               minor-unit formatting and parsing
    theme.dart, widgets.dart colors, fonts, shared widgets
  features/
    auth/                    sign in / register
    expenses/                model, offline-first repository + sync, list, add/edit form
    categories/              cached categories, create custom
    scan/                    camera screen, review of the AI draft
    chat/                    streaming chat controller and screen
    insights/                monthly AI summary + weekly chart
    ai/                      calls to the AI endpoints
    settings/                language, sign out
  l10n/                      app_en / app_uz / app_ru .arb files
```

## Offline sync in short

1. Every add/edit/delete is written to Hive with a `sync_state` (`pendingCreate`, `pendingUpdate`, `pendingDelete`).
2. `ExpensesRepository.sync()` pushes pending rows, then pulls the visible months. Syncs run one at a time.
3. Local pending changes win over the pull; synced rows take the server's version.
4. A sync runs on app start, when the app comes back to the foreground, when the internet returns and when you switch months.

The UI reads only from Hive (`allExpensesProvider` watches the box), so screens work the same online and offline.

## Fonts

Inter and Space Grotesk are bundled in `assets/fonts` (SIL Open Font License), so text looks right offline and on first launch.
