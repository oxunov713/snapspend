import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:snapspend/features/expenses/expense.dart';
import 'package:snapspend/features/expenses/expenses_repository.dart';

/// A tiny in-memory version of the Snapspend API, enough to test syncing.
class FakeServer implements HttpClientAdapter {
  bool offline = false;
  final rows = <String, Map<String, dynamic>>{}; // server id → expense json
  final calls = <String>[];
  var _nextId = 1;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    calls.add('${o.method} ${o.path}');
    final data = o.data is Map ? Map<String, dynamic>.from(o.data as Map) : <String, dynamic>{};

    if (o.method == 'POST' && o.path == '/expenses') {
      // same idempotency as the real server: a known client_id returns the existing row
      final existing = rows.values.where((r) => r['client_id'] != null && r['client_id'] == data['client_id']);
      if (existing.isNotEmpty) return _json(existing.first, 200);
      final id = '00000000-0000-0000-0000-${(_nextId++).toString().padLeft(12, '0')}';
      final row = {...data, 'id': id, 'updated_at': DateTime.now().toUtc().toIso8601String()};
      rows[id] = row;
      return _json(row, 201);
    }
    if (o.method == 'PUT') {
      final id = o.path.split('/').last;
      if (!rows.containsKey(id)) return _json({'error': {'code': 'not_found', 'message': ''}}, 404);
      rows[id] = {...rows[id]!, ...data, 'updated_at': DateTime.now().toUtc().toIso8601String()};
      return _json(rows[id]!, 200);
    }
    if (o.method == 'DELETE') {
      final id = o.path.split('/').last;
      return rows.remove(id) == null ? _json({'error': {'code': 'not_found', 'message': ''}}, 404) : _json(null, 204);
    }
    if (o.method == 'GET' && o.path == '/expenses') {
      return _json({'expenses': rows.values.toList()}, 200);
    }
    return _json({'error': {'code': 'not_found', 'message': ''}}, 404);
  }

  ResponseBody _json(Object? body, int status) => ResponseBody.fromString(
        body == null ? '' : jsonEncode(body),
        status,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory dir;
  late Box<Map> box;
  late FakeServer server;
  late ExpensesRepository repo;
  const nov = Month(2026, 11);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('snapspend_test');
    Hive.init(dir.path);
    box = await Hive.openBox<Map>('expenses_${DateTime.now().microsecondsSinceEpoch}');
    server = FakeServer();
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    repo = ExpensesRepository(dio, box, () async => 'Asia/Tashkent');
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Future<Expense> addLunch() => repo.add(
        amountMinor: 4500000,
        currency: 'UZS',
        note: 'lunch',
        spentAt: DateTime(2026, 11, 28, 12),
      );

  test('an expense added offline waits, then syncs when the internet is back', () async {
    server.offline = true;
    final e = await addLunch();
    await repo.sync();

    expect(repo.byKey(e.key)!.syncState, SyncState.pendingCreate);
    expect(repo.pendingCount, 1);
    expect(server.rows, isEmpty);

    server.offline = false;
    await repo.sync();

    final synced = repo.byKey(e.key)!;
    expect(synced.syncState, SyncState.synced);
    expect(synced.serverId, isNotNull);
    expect(server.rows.values.single['client_id'], e.key);
    expect(repo.pendingCount, 0);
  });

  test('syncing twice never creates a duplicate', () async {
    final e = await addLunch();
    await repo.sync();
    // pretend the first response got lost: mark it pending again and resend
    await box.put(e.key, repo.byKey(e.key)!.copyWith(syncState: SyncState.pendingCreate).toMap());
    await repo.sync();
    expect(server.rows.length, 1);
  });

  test('edit and delete reach the server', () async {
    final e = await addLunch();
    await repo.sync();

    await repo.update(repo.byKey(e.key)!.copyWith(amountMinor: 5000000));
    await repo.sync();
    expect(server.rows.values.single['amount_minor'], 5000000);

    await repo.delete(repo.byKey(e.key)!);
    expect(repo.all(), isEmpty, reason: 'hidden right away, before the server knows');
    await repo.sync();
    expect(server.rows, isEmpty);
    expect(box.isEmpty, isTrue);
  });

  test('deleting something never synced needs no request', () async {
    server.offline = true;
    final e = await addLunch();
    await repo.delete(e);
    server.offline = false;
    await repo.sync();
    expect(server.calls, isEmpty);
    expect(box.isEmpty, isTrue);
  });

  test('pull brings in expenses from other devices and drops ones deleted there', () async {
    server.rows['srv-1'] = {
      'id': '11111111-1111-1111-1111-111111111111',
      'client_id': null,
      'amount_minor': 9600000,
      'currency': 'UZS',
      'merchant': 'Evos',
      'spent_at': '2026-11-20T16:10:00Z',
      'updated_at': '2026-11-20T16:10:00Z',
    };
    final mine = await addLunch();
    await repo.sync();

    // deleted on another phone
    server.rows.removeWhere((_, r) => r['client_id'] == mine.key);
    await repo.sync(months: [nov]);

    final keys = repo.all().map((e) => e.key).toList();
    expect(keys, ['11111111-1111-1111-1111-111111111111']);
  });

  test('a pending local edit is not overwritten by the pull', () async {
    final e = await addLunch();
    await repo.sync();
    server.offline = true;
    await repo.update(repo.byKey(e.key)!.copyWith(note: 'lunch with team'));
    server.offline = false;

    // push happens first in sync, so the edit wins
    await repo.sync(months: [nov]);
    expect(repo.byKey(e.key)!.note, 'lunch with team');
    expect(server.rows.values.single['note'], 'lunch with team');
  });

  test('undo after the delete reached the server creates it again', () async {
    final e = await addLunch();
    await repo.sync();
    final before = repo.byKey(e.key)!;
    await repo.delete(before);
    await repo.sync();
    expect(server.rows, isEmpty);

    await repo.undoDelete(before);
    await repo.sync();
    expect(server.rows.length, 1);
    expect(repo.all().single.note, 'lunch');
  });
}
