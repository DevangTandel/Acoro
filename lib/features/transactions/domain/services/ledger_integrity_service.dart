import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

class LedgerIntegrityIssue {
  const LedgerIntegrityIssue({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;
}

/// Lightweight structural integrity checks (orphans / transfer currency mismatch).
class LedgerIntegrityService {
  LedgerIntegrityService(this._db);

  final HiveDatabaseService _db;

  List<LedgerIntegrityIssue> check() {
    final issues = <LedgerIntegrityIssue>[];
    final accountIds = _db.accountsBox.keys.map((k) => k.toString()).toSet();

    for (final raw in _db.transactionsBox.values) {
      late final TransactionEntity tx;
      try {
        tx = TransactionEntity.fromJson(
          _asStringMap(Map<dynamic, dynamic>.from(raw)),
        );
      } catch (_) {
        issues.add(
          const LedgerIntegrityIssue(
            code: 'corrupt_transaction',
            message: 'A transaction row could not be parsed',
          ),
        );
        continue;
      }

      if (!accountIds.contains(tx.accountId)) {
        issues.add(
          LedgerIntegrityIssue(
            code: 'orphan_transaction',
            message: 'Transaction ${tx.id} references missing account ${tx.accountId}',
          ),
        );
      }

      if (tx.type.isTransfer) {
        final dest = tx.destinationAccountId;
        if (dest == null || !accountIds.contains(dest)) {
          issues.add(
            LedgerIntegrityIssue(
              code: 'orphan_transfer_destination',
              message:
                  'Transfer ${tx.id} references missing destination ${dest ?? '(null)'}',
            ),
          );
        } else {
          final sourceRaw = _db.accountsBox.get(tx.accountId);
          final destRaw = _db.accountsBox.get(dest);
          if (sourceRaw is Map && destRaw is Map) {
            final source = Account.fromJson(_asStringMap(sourceRaw));
            final destination = Account.fromJson(_asStringMap(destRaw));
            if (source.balance.currencyCode !=
                destination.balance.currencyCode) {
              issues.add(
                LedgerIntegrityIssue(
                  code: 'transfer_currency_mismatch',
                  message:
                      'Transfer ${tx.id} crosses ${source.balance.currencyCode} → ${destination.balance.currencyCode}',
                ),
              );
            }
          }
        }
      }
    }

    if (_db.ledgerPendingBox.isNotEmpty) {
      issues.add(
        const LedgerIntegrityIssue(
          code: 'pending_ledger_op',
          message: 'A ledger write was interrupted and needs recovery',
        ),
      );
    }

    return issues;
  }

  Map<String, dynamic> _asStringMap(Map<dynamic, dynamic> raw) {
    return raw.map((k, v) {
      if (v is Map) {
        return MapEntry(
          k.toString(),
          _asStringMap(Map<dynamic, dynamic>.from(v)),
        );
      }
      return MapEntry(k.toString(), v);
    });
  }
}
