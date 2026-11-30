import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/api/api_client.dart';
import '../../core/storage/local_db.dart';
import 'category.dart';

part 'categories_repository.g.dart';

/// Categories are cached in Hive so the app can show them offline.
/// Creating one needs the server (it checks the name is unique).
class CategoriesRepository {
  CategoriesRepository(this._dio);

  final Dio _dio;

  /// Hive returns values sorted by key (random UUIDs), so each row keeps its position.
  List<Category> cached() {
    final rows = LocalDb.categories.values.toList()
      ..sort((a, b) => (a['pos'] as int? ?? 0).compareTo(b['pos'] as int? ?? 0));
    return rows.map(Category.fromMap).toList();
  }

  Future<void> refresh() async {
    final res = await apiCall(() => _dio.get<Map<String, dynamic>>('/categories'));
    final list = (res.data!['categories'] as List).cast<Map>();
    final box = LocalDb.categories;
    await box.clear();
    await box.putAll({
      for (final (i, c) in list.indexed) c['id'] as String: {...c, 'pos': i},
    });
  }

  Future<Category> create({required String name, required String color, required String icon}) async {
    final res = await apiCall(() => _dio.post<Map<String, dynamic>>(
          '/categories',
          data: {'name': name, 'color': color, 'icon': icon},
        ));
    final category = Category.fromMap(res.data!);
    await LocalDb.categories.put(category.id, {...category.toMap(), 'pos': 1000 + LocalDb.categories.length});
    return category;
  }
}

@Riverpod(keepAlive: true)
CategoriesRepository categoriesRepository(Ref ref) => CategoriesRepository(ref.watch(dioProvider));

/// All categories, updating live when the Hive box changes.
@Riverpod(keepAlive: true)
Stream<List<Category>> categories(Ref ref) async* {
  final repo = ref.watch(categoriesRepositoryProvider);
  yield repo.cached();
  await for (final _ in LocalDb.categories.watch()) {
    yield repo.cached();
  }
}

/// id → category, for quick lookups when drawing lists.
@Riverpod(keepAlive: true)
Map<String, Category> categoriesById(Ref ref) {
  final list = ref.watch(categoriesProvider).value ?? const [];
  return {for (final c in list) c.id: c};
}
