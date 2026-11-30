/// Where a local expense stands compared to the server.
enum SyncState { synced, pendingCreate, pendingUpdate, pendingDelete }

/// One expense as stored on the phone.
///
/// [key] is the id we create on the phone (a UUID). It's sent to the server as
/// client_id, so a retried upload never creates a duplicate. Expenses that were
/// created on another device have no client_id, so their server id is used as key.
class Expense {
  const Expense({
    required this.key,
    this.serverId,
    this.categoryId,
    required this.amountMinor,
    required this.currency,
    this.merchant = '',
    this.note = '',
    this.paymentMethod = 'card',
    this.source = 'manual',
    required this.spentAt,
    required this.updatedAt,
    this.syncState = SyncState.synced,
  });

  final String key;
  final String? serverId;
  final String? categoryId;
  final int amountMinor;
  final String currency;
  final String merchant;
  final String note;
  final String paymentMethod;
  final String source;
  final DateTime spentAt;
  final DateTime updatedAt;
  final SyncState syncState;

  bool get isPending => syncState != SyncState.synced;
  bool get isDeleted => syncState == SyncState.pendingDelete;

  /// Merchant if there is one, otherwise the note.
  String get title => merchant.isNotEmpty ? merchant : note;

  Expense copyWith({
    String? serverId,
    String? categoryId,
    bool clearCategory = false,
    int? amountMinor,
    String? currency,
    String? merchant,
    String? note,
    String? paymentMethod,
    String? source,
    DateTime? spentAt,
    DateTime? updatedAt,
    SyncState? syncState,
  }) {
    return Expense(
      key: key,
      serverId: serverId ?? this.serverId,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      merchant: merchant ?? this.merchant,
      note: note ?? this.note,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      source: source ?? this.source,
      spentAt: spentAt ?? this.spentAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
    );
  }

  // ---- Hive ----

  Map<String, dynamic> toMap() => {
        'key': key,
        'server_id': serverId,
        'category_id': categoryId,
        'amount_minor': amountMinor,
        'currency': currency,
        'merchant': merchant,
        'note': note,
        'payment_method': paymentMethod,
        'source': source,
        'spent_at': spentAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_state': syncState.name,
      };

  factory Expense.fromMap(Map map) => Expense(
        key: map['key'] as String,
        serverId: map['server_id'] as String?,
        categoryId: map['category_id'] as String?,
        amountMinor: map['amount_minor'] as int,
        currency: map['currency'] as String,
        merchant: map['merchant'] as String? ?? '',
        note: map['note'] as String? ?? '',
        paymentMethod: map['payment_method'] as String? ?? 'card',
        source: map['source'] as String? ?? 'manual',
        spentAt: DateTime.parse(map['spent_at'] as String).toLocal(),
        updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
        syncState: SyncState.values.byName(map['sync_state'] as String? ?? 'synced'),
      );

  // ---- API ----

  /// Body for POST /expenses and PUT /expenses/{id}.
  Map<String, dynamic> toApi({bool includeClientId = true}) => {
        if (includeClientId && _isUuid(key)) 'client_id': key,
        'category_id': categoryId,
        'amount_minor': amountMinor,
        'currency': currency,
        'merchant': merchant,
        'note': note,
        'payment_method': paymentMethod,
        'source': source,
        'spent_at': spentAt.toUtc().toIso8601String(),
      };

  factory Expense.fromApi(Map json) => Expense(
        key: (json['client_id'] as String?) ?? json['id'] as String,
        serverId: json['id'] as String,
        categoryId: json['category_id'] as String?,
        amountMinor: json['amount_minor'] as int,
        currency: json['currency'] as String,
        merchant: json['merchant'] as String? ?? '',
        note: json['note'] as String? ?? '',
        paymentMethod: json['payment_method'] as String? ?? 'card',
        source: json['source'] as String? ?? 'manual',
        spentAt: DateTime.parse(json['spent_at'] as String).toLocal(),
        updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
      );
}

final _uuidRe = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
bool _isUuid(String s) => _uuidRe.hasMatch(s);

/// A month like 2026-11. Used as a family argument, so it needs == and hashCode.
class Month {
  const Month(this.year, this.month);

  factory Month.of(DateTime d) => Month(d.year, d.month);

  final int year;
  final int month;

  DateTime get start => DateTime(year, month);
  DateTime get end => DateTime(year, month + 1);
  Month get previous => Month.of(DateTime(year, month - 1));
  Month get next => Month.of(DateTime(year, month + 1));

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);

  /// "2026-11", the format the API uses.
  String get key => '$year-${month.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) => other is Month && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => key;
}
