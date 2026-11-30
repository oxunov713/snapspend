import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/ai/ai_repository.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/login_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/expenses/expense_form_screen.dart';
import '../features/expenses/expenses_screen.dart';
import '../features/home/home_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/scan/review_screen.dart';
import '../features/scan/scan_screen.dart';
import '../features/settings/settings_screen.dart';
import 'shell.dart';
import 'theme.dart';

part 'router.g.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const home = '/home';
  static const expenses = '/expenses';
  static const chat = '/chat';
  static const insights = '/insights';
  static const scan = '/scan';
  static const review = '/review';
  static const add = '/add';
  static const settings = '/settings';
  static String edit(String key) => '/expense/$key';
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  // GoRouter re-runs redirect when this notifier changes
  final auth = ValueNotifier<AsyncValue<User?>>(const AsyncLoading());
  ref.onDispose(auth.dispose);
  ref.listen(authProvider, (_, next) => auth.value = next, fireImmediately: true);

  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (auth.value.isLoading && !auth.value.hasValue) {
        return loc == Routes.splash ? null : Routes.splash;
      }
      final signedIn = auth.value.value != null;
      if (!signedIn) return loc == Routes.login ? null : Routes.login;
      if (loc == Routes.login || loc == Routes.splash) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const _Splash()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.expenses, builder: (_, _) => const ExpensesScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.chat, builder: (_, _) => const ChatScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.insights, builder: (_, _) => const InsightsScreen())]),
        ],
      ),
      GoRoute(path: Routes.scan, builder: (_, _) => const ScanScreen()),
      GoRoute(
        path: Routes.review,
        // the draft only lives in memory; after a web refresh there's nothing to review
        redirect: (_, state) => state.extra is Draft ? null : Routes.home,
        builder: (_, state) => ReviewScreen(draft: state.extra! as Draft),
      ),
      GoRoute(path: Routes.add, builder: (_, _) => const ExpenseFormScreen()),
      GoRoute(
        path: '/expense/:key',
        builder: (_, state) => ExpenseFormScreen(expenseKey: state.pathParameters['key']),
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
  }
}
