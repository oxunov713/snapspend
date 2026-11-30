import 'package:flutter_test/flutter_test.dart';
import 'package:snapspend/features/expenses/expense.dart';
import 'package:snapspend/features/expenses/expenses_providers.dart';

Expense e(int minor, {String currency = 'UZS', String? cat}) => Expense(
      key: '$minor-$cat-$currency',
      amountMinor: minor,
      currency: currency,
      categoryId: cat,
      spentAt: DateTime(2026, 11, 10),
      updatedAt: DateTime(2026, 11, 10),
    );

void main() {
  test('totals per currency and categories biggest first', () {
    final stats = computeStats([
      e(100, cat: 'food'),
      e(300, cat: 'groceries'),
      e(200, cat: 'food'),
      e(1250, currency: 'USD', cat: 'food'),
    ]);

    expect(stats.currency, 'UZS');
    expect(stats.total, 600);
    expect(stats.totals['USD'], 1250); // never added to UZS
    expect(stats.categories.map((c) => c.categoryId), ['food', 'groceries']);
    expect(stats.categories.first.totalMinor, 300);
    expect(stats.categories.first.count, 2);
  });

  test('empty month', () {
    final stats = computeStats([]);
    expect(stats.total, 0);
    expect(stats.categories, isEmpty);
  });

  test('Month helpers', () {
    const nov = Month(2026, 11);
    expect(nov.key, '2026-11');
    expect(nov.previous, const Month(2026, 10));
    expect(const Month(2026, 1).previous, const Month(2025, 12));
    expect(const Month(2026, 12).next, const Month(2027, 1));
    expect(nov.contains(DateTime(2026, 11, 30, 23, 59)), isTrue);
    expect(nov.contains(DateTime(2026, 12, 1)), isFalse);
  });

  test('Expense survives a round trip through Hive maps and the API', () {
    final original = Expense(
      key: 'e699e030-a4a8-497c-af8e-8e36c6ff879e',
      serverId: 'b0c3a6b2-0f8e-4b4e-9a53-0d7f1c2e9a11',
      categoryId: 'cat',
      amountMinor: 24850000,
      currency: 'UZS',
      merchant: 'Korzinka',
      source: 'receipt',
      spentAt: DateTime(2026, 11, 29, 18, 42),
      updatedAt: DateTime(2026, 11, 29, 18, 43),
      syncState: SyncState.pendingUpdate,
    );
    final back = Expense.fromMap(original.toMap());
    expect(back.toMap(), original.toMap());

    final body = original.toApi();
    expect(body['client_id'], original.key);
    expect(body['amount_minor'], 24850000);
    expect(original.toApi(includeClientId: false).containsKey('client_id'), isFalse);
  });
}
