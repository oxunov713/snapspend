import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../ai/ai_repository.dart';
import '../expenses/expense.dart';
import '../settings/locale_controller.dart';

part 'insights_provider.g.dart';

/// The AI summary for a month. The server caches it and only asks Gemini again
/// when that month's expenses change, so opening the screen is cheap.
@riverpod
class Insights extends _$Insights {
  @override
  Future<Insight> build(Month month) {
    final lang = ref.watch(aiLanguageProvider);
    return ref.read(aiRepositoryProvider).insights(month, lang);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(aiRepositoryProvider).insights(month, ref.read(aiLanguageProvider), refresh: true),
    );
  }
}
