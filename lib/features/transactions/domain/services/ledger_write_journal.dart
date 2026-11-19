import 'package:flutter/foundation.dart';
import 'package:ispend/core/database/hive_database_service.dart';

/// Crash-safety journal for multi-box ledger mutations (accounts + transactions).
///
/// Write order: pending → accounts → transaction → clear pending.
/// On startup, [recoverPendingOps] rolls incomplete ops back to [accountsBefore].
class LedgerWriteJournal {
  LedgerWriteJournal(this._db);

  final HiveDatabaseService _db;

  static const String pendingKey = 'active';

  /// Test-only: throw after accounts are written but before tx commit.
  @visibleForTesting
  static void Function()? debugThrowAfterAccountsWrite;

  Future<void> runCreate({
    required String transactionId,
    required Map<String, Map<String, dynamic>> accountsBefore,
    required Map<String, Map<String, dynamic>> accountsAfter,
    required Map<String, dynamic> transactionJson,
  }) async {
    await _run(
      op: 'create',
      transactionId: transactionId,
      accountsBefore: accountsBefore,
      accountsAfter: accountsAfter,
      transactionJson: transactionJson,
      commitTransaction: () async {
        await _db.transactionsBox.put(transactionId, transactionJson);
      },
    );
  }

  Future<void> runUpdate({
    required String transactionId,
    required Map<String, Map<String, dynamic>> accountsBefore,
    required Map<String, Map<String, dynamic>> accountsAfter,
    required Map<String, dynamic> previousTransactionJson,
    required Map<String, dynamic> transactionJson,
  }) async {
    await _run(
      op: 'update',
      transactionId: transactionId,
      accountsBefore: accountsBefore,
      accountsAfter: accountsAfter,
      previousTransactionJson: previousTransactionJson,
      transactionJson: transactionJson,
      commitTransaction: () async {
        await _db.transactionsBox.put(transactionId, transactionJson);
      },
    );
  }

  Future<void> runDelete({
    required String transactionId,
    required Map<String, Map<String, dynamic>> accountsBefore,
    required Map<String, Map<String, dynamic>> accountsAfter,
    required Map<String, dynamic> previousTransactionJson,
  }) async {
    await _run(
      op: 'delete',
      transactionId: transactionId,
      accountsBefore: accountsBefore,
      accountsAfter: accountsAfter,
      previousTransactionJson: previousTransactionJson,
      commitTransaction: () async {
        await _db.transactionsBox.delete(transactionId);
      },
    );
  }

  Future<void> _run({
    required String op,
    required String transactionId,
    required Map<String, Map<String, dynamic>> accountsBefore,
    required Map<String, Map<String, dynamic>> accountsAfter,
    required Future<void> Function() commitTransaction,
    Map<String, dynamic>? previousTransactionJson,
    Map<String, dynamic>? transactionJson,
  }) async {
    final pending = <String, dynamic>{
      'op': op,
      'transactionId': transactionId,
      'accountsBefore': accountsBefore,
      'accountsAfter': accountsAfter,
      if (previousTransactionJson != null)
        'previousTransactionJson': previousTransactionJson,
      if (transactionJson != null) 'transactionJson': transactionJson,
      'phase': 'started',
    };
    await _db.ledgerPendingBox.put(pendingKey, pending);

    await _db.accountsBox.putAll(accountsAfter);
    await _db.ledgerPendingBox.put(pendingKey, {
      ...pending,
      'phase': 'accounts_written',
    });

    debugThrowAfterAccountsWrite?.call();

    await commitTransaction();
    await _db.ledgerPendingBox.delete(pendingKey);
  }

  /// Rolls back any incomplete pending ledger op left from a crash.
  Future<bool> recoverPendingOps() async {
    final raw = _db.ledgerPendingBox.get(pendingKey);
    if (raw == null) return false;

    final pending = Map<String, dynamic>.from(
      raw.map((k, v) => MapEntry(k.toString(), v)),
    );
    final accountsBeforeRaw = pending['accountsBefore'];
    if (accountsBeforeRaw is! Map) {
      await _db.ledgerPendingBox.delete(pendingKey);
      return false;
    }

    final accountsBefore = <String, Map<dynamic, dynamic>>{};
    for (final entry in accountsBeforeRaw.entries) {
      if (entry.value is Map) {
        accountsBefore[entry.key.toString()] =
            Map<dynamic, dynamic>.from(entry.value as Map);
      }
    }
    await _db.accountsBox.putAll(accountsBefore);

    final op = pending['op']?.toString();
    final txId = pending['transactionId']?.toString();
    if (txId != null) {
      if (op == 'create') {
        await _db.transactionsBox.delete(txId);
      } else if (op == 'update' || op == 'delete') {
        final prev = pending['previousTransactionJson'];
        if (prev is Map) {
          await _db.transactionsBox.put(
            txId,
            Map<dynamic, dynamic>.from(prev),
          );
        }
      }
    }

    await _db.ledgerPendingBox.delete(pendingKey);
    return true;
  }
}
