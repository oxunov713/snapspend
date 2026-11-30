import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/storage/local_db.dart';
import '../../core/timezone.dart';
import 'expense.dart';

part 'expenses_repository.g.dart';

/// Offline-first expenses.
///
/// The UI only ever reads from Hive. Every change is written to Hive first with
/// a "pending" state, then [sync] pushes pending changes to the server and pulls
/// fresh data back. If there's no internet the change just waits in Hive.
class ExpensesRepository {
  ExpensesRepository(this._dio, this._box, this._timezone);

  final Dio _dio;
  final Box<Map> _box;
  final Future<String> Function() _timezone;
  static const _uuid = Uuid();

  // syncs run one after another, never two at once
  Future<void> _last = Future.value();

  // ---- reading ----

  List<Expense> all() => _box.values.map(Expense.fromMap).where((e) => !e.isDeleted).toList();

  Expense? byKey(String key) {
    final m = _box.get(key);
    return m == null ? null : Expense.fromMap(m);
  }

  int get pendingCount => _box.values.where((m) => m['sync_state'] != SyncState.synced.name).length;

  Stream<void> changes() => _box.watch().map((_) {});

  // ---- writing (local first) ----

  Future<Expense> add({
    required int amountMinor,
    required String currency,
    String? categoryId,
    String merchant = '',
    String note = '',
    String paymentMethod = 'card',
    String source = 'manual',
    required DateTime spentAt,
  }) async {
    final e = Expense(
      key: _uuid.v4(),
      categoryId: categoryId,
      amountMinor: amountMinor,
      currency: currency,
      merchant: merchant,
      note: note,
      paymentMethod: paymentMethod,
      source: source,
      spentAt: spentAt,
      updatedAt: DateTime.now(),
      syncState: SyncState.pendingCreate,
    );
    await _box.put(e.key, e.toMap());
    unawaited(sync());
    return e;
  }

  Future<void> update(Expense e) async {
    // not on the server yet → it's still a create
    final state = e.serverId == null ? SyncState.pendingCreate : SyncState.pendingUpdate;
    await _box.put(e.key, e.copyWith(syncState: state, updatedAt: DateTime.now()).toMap());
    unawaited(sync());
  }

  Future<void> delete(Expense e) async {
    if (e.serverId == null) {
      await _box.delete(e.key); // never reached the server, nothing to tell it
    } else {
      await _box.put(e.key, e.copyWith(syncState: SyncState.pendingDelete).toMap());
      unawaited(sync());
    }
  }

  /// Undo for a delete.
  Future<void> undoDelete(Expense original) async {
    if (_box.containsKey(original.key) || original.serverId == null) {
      // the delete hasn't reached the server yet (or never needed to): just put it back
      await _box.put(original.key, original.toMap());
    } else {
      // already deleted on the server: create it again
      await _box.put(original.key, Expense.fromMap({
        ...original.toMap(),
        'server_id': null,
        'sync_state': SyncState.pendingCreate.name,
      }).toMap());
    }
    unawaited(sync());
  }

  // ---- syncing ----

  /// Push pending changes, then pull [months] from the server.
  /// A call made while another sync is running waits for it, then runs.
  Future<void> sync({List<Month> months = const []}) {
    final next = _last.catchError((_) {}).then((_) => _sync(months));
    _last = next;
    return next;
  }

  Future<void> _sync(List<Month> months) async {
    try {
      await _push();
      for (final m in months) {
        await _pull(m);
      }
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      // offline: everything stays pending and goes out next time
      debugPrint('sync skipped: offline');
    }
  }

  Future<void> _push() async {
    final pending = _box.values.map(Expense.fromMap).where((e) => e.isPending).toList();
    for (final e in pending) {
      try {
        switch (e.syncState) {
          case SyncState.pendingDelete:
            await _deleteRemote(e.serverId!);
            await _box.delete(e.key);
          case SyncState.pendingCreate:
            final res = await apiCall(() => _dio.post<Map<String, dynamic>>('/expenses', data: e.toApi()));
            await _saveIfUnchanged(e, Expense.fromApi(res.data!));
          case SyncState.pendingUpdate:
            final res = await apiCall(() => _dio.put<Map<String, dynamic>>(
                  '/expenses/${e.serverId}',
                  data: e.toApi(includeClientId: false),
                ));
            await _saveIfUnchanged(e, Expense.fromApi(res.data!));
          case SyncState.synced:
            break;
        }
      } on ApiException catch (err) {
        if (err.isNetwork) rethrow;
        if (err.status == 404 && e.syncState == SyncState.pendingUpdate) {
          // deleted on another device meanwhile
          await _box.delete(e.key);
        } else {
          // the server rejected this one (bad data); keep it and move on to the rest
          debugPrint('sync: ${e.key} rejected: $err');
        }
      }
    }
  }

  Future<void> _deleteRemote(String serverId) async {
    try {
      await apiCall(() => _dio.delete<void>('/expenses/$serverId'));
    } on ApiException catch (e) {
      if (e.status != 404) rethrow; // already gone is fine
    }
  }

  /// The user may have edited the expense again while the request was in flight.
  /// Only mark it synced if the local copy is still the one we sent.
  Future<void> _saveIfUnchanged(Expense sent, Expense fromServer) async {
    final current = byKey(sent.key);
    if (current == null) return;
    if (current.updatedAt != sent.updatedAt) {
      await _box.put(sent.key, current.copyWith(serverId: fromServer.serverId, syncState: SyncState.pendingUpdate).toMap());
      return;
    }
    // the server echoes our client_id back, so fromServer.key == sent.key
    await _box.put(sent.key, fromServer.toMap());
  }

  Future<void> _pull(Month month) async {
    final tz = await _timezone();
    final fromServer = <String, Expense>{};
    var offset = 0;
    while (true) {
      final res = await apiCall(() => _dio.get<Map<String, dynamic>>('/expenses', queryParameters: {
            'month': month.key,
            'tz': tz,
            'limit': 200,
            'offset': offset,
          }));
      final page = (res.data!['expenses'] as List).cast<Map>();
      for (final json in page) {
        final e = Expense.fromApi(json);
        fromServer[e.key] = e;
      }
      if (page.length < 200) break;
      offset += 200;
    }

    // server wins for synced rows; local pending changes are kept until pushed
    for (final e in fromServer.values) {
      final local = byKey(e.key);
      if (local == null || !local.isPending) {
        await _box.put(e.key, e.toMap());
      }
    }
    // synced rows in this month that the server no longer has were deleted elsewhere
    final gone = _box.values
        .map(Expense.fromMap)
        .where((e) => !e.isPending && month.contains(e.spentAt) && !fromServer.containsKey(e.key))
        .map((e) => e.key)
        .toList();
    await _box.deleteAll(gone);
  }
}

@Riverpod(keepAlive: true)
ExpensesRepository expensesRepository(Ref ref) {
  return ExpensesRepository(ref.watch(dioProvider), LocalDb.expenses, deviceTimezone);
}
