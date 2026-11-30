import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Hive boxes the app uses. Data is stored as plain maps, so no type adapters
/// or code generation are needed — each model has toMap/fromMap.
abstract final class LocalDb {
  static const expensesBox = 'expenses';
  static const categoriesBox = 'categories';
  static const settingsBox = 'settings';

  static Future<void> init() async {
    await Hive.initFlutter('snapspend');
    await Future.wait([
      Hive.openBox<Map>(expensesBox),
      Hive.openBox<Map>(categoriesBox),
      Hive.openBox(settingsBox),
    ]);
  }

  static Box<Map> get expenses => Hive.box<Map>(expensesBox);
  static Box<Map> get categories => Hive.box<Map>(categoriesBox);
  static Box get settings => Hive.box(settingsBox);

  /// Sign out: the next account on this phone must not see this one's data.
  static Future<void> clearUserData() async {
    await expenses.clear();
    await categories.clear();
    await settings.delete('user');
  }
}
