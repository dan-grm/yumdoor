/// An item typed into the shopping list that isn't on Tandoor's list yet:
/// added without a connection, or its request got no answer.
///
/// It keeps the typed [line]; amount, unit and food are found when it is
/// sent, since that needs the server.
class PendingShoppingItem {
  const PendingShoppingItem({
    required this.id,
    required this.line,
    required this.at,
    this.checked = false,
    this.deleted = false,
    this.userId,
    this.attempt,
  });

  /// Made up on the device.
  final String id;

  /// "2 Zitronen", as typed.
  final String line;

  /// When it was typed; they are sent in this order.
  final DateTime at;

  /// Checked off before it was sent.
  final bool checked;

  /// Deleted here after a request that may have created it: hidden, and kept
  /// until it is known whether there is something to delete.
  final bool deleted;

  /// Who added it, if known: another user's login doesn't send it.
  final int? userId;

  /// The request to create it, once one was made whose answer isn't known.
  final PendingShoppingAttempt? attempt;

  PendingShoppingItem copyWith({
    String? line,
    bool? checked,
    bool? deleted,
    PendingShoppingAttempt? attempt,
  }) => PendingShoppingItem(
    id: id,
    line: line ?? this.line,
    at: at,
    checked: checked ?? this.checked,
    deleted: deleted ?? this.deleted,
    userId: userId,
    attempt: attempt ?? this.attempt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'line': line,
    'at': at.toUtc().toIso8601String(),
    'checked': checked,
    'deleted': deleted,
    'userId': userId,
    'attempt': attempt?.toJson(),
  };

  /// Reads what [toJson] wrote; `null` if it isn't that.
  static PendingShoppingItem? fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'line': final String line,
      'at': final String at,
      'checked': final bool checked,
      'deleted': final bool deleted,
      'userId': final int? userId,
      'attempt': final Object? attempt,
    }) {
      final time = DateTime.tryParse(at);
      if (time == null) return null;
      return PendingShoppingItem(
        id: id,
        line: line,
        at: time,
        checked: checked,
        deleted: deleted,
        userId: userId,
        attempt: PendingShoppingAttempt.fromJson(attempt),
      );
    }
    return null;
  }
}

/// What a request to create an entry asked for, to recognize the entry if it
/// was created although no answer came. Tandoor has no key that would keep
/// a second request from creating it again.
class PendingShoppingAttempt {
  const PendingShoppingAttempt({
    required this.foodId,
    required this.amount,
    required this.unitId,
    required this.note,
    required this.afterEntryId,
  });

  final int foodId;
  final double amount;
  final int? unitId;
  final String note;

  /// The newest entry before the request; its own is newer.
  final int afterEntryId;

  Map<String, Object?> toJson() => {
    'foodId': foodId,
    'amount': amount,
    'unitId': unitId,
    'note': note,
    'afterEntryId': afterEntryId,
  };

  static PendingShoppingAttempt? fromJson(Object? json) => switch (json) {
    {
      'foodId': final int foodId,
      'amount': final num amount,
      'unitId': final int? unitId,
      'note': final String note,
      'afterEntryId': final int afterEntryId,
    } =>
      PendingShoppingAttempt(
        foodId: foodId,
        amount: amount.toDouble(),
        unitId: unitId,
        note: note,
        afterEntryId: afterEntryId,
      ),
    _ => null,
  };
}
