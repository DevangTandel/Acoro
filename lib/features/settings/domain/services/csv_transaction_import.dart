import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

class CsvImportRowResult {
  const CsvImportRowResult({
    required this.lineNumber,
    this.transaction,
    this.error,
  });

  final int lineNumber;
  final TransactionEntity? transaction;
  final String? error;

  bool get isOk => transaction != null && error == null;
}

class CsvImportPlan {
  const CsvImportPlan({
    required this.rows,
    required this.okCount,
    required this.errorCount,
  });

  final List<CsvImportRowResult> rows;
  final int okCount;
  final int errorCount;

  List<TransactionEntity> get transactions =>
      rows.map((r) => r.transaction).whereType<TransactionEntity>().toList();
}

/// Parses ACORO CSV exports (`date,title,type,amount,currency,account,category,note`).
class CsvTransactionImport {
  const CsvTransactionImport._();

  static CsvImportPlan parse({
    required String csv,
    required List<Account> accounts,
    required List<Category> categories,
    String Function()? idFactory,
  }) {
    final lines = csv
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      return const CsvImportPlan(rows: [], okCount: 0, errorCount: 0);
    }

    var start = 0;
    if (lines.first.toLowerCase().startsWith('date,')) {
      start = 1;
    }

    final accountsByName = {
      for (final a in accounts) a.name.trim().toLowerCase(): a,
    };
    final categoriesByName = {
      for (final c in categories) c.name.trim().toLowerCase(): c,
    };

    final rows = <CsvImportRowResult>[];
    var ok = 0;
    var err = 0;
    var seq = 0;

    for (var i = start; i < lines.length; i++) {
      final lineNo = i + 1;
      try {
        final cols = _parseCsvLine(lines[i]);
        if (cols.length < 8) {
          throw FormatException('Expected 8 columns, got ${cols.length}');
        }
        final date = DateTime.parse(cols[0].trim());
        final title = cols[1].trim();
        final typeName = cols[2].trim().toLowerCase();
        final type = TransactionType.values.firstWhere(
          (t) => t.name == typeName,
          orElse: () => throw FormatException('Unknown type "${cols[2]}"'),
        );
        if (type.isTransfer) {
          throw const FormatException(
            'Transfer rows are not supported in CSV import',
          );
        }
        final currency = cols[4].trim().toUpperCase();
        final amount = Money.fromDecimalString(
          cols[3].trim(),
          currencyCode: currency,
        );
        final account = accountsByName[cols[5].trim().toLowerCase()];
        if (account == null) {
          throw FormatException('Unknown account "${cols[5]}"');
        }
        if (account.balance.currencyCode != currency) {
          throw FormatException(
            'Currency $currency does not match account ${account.name}',
          );
        }
        final categoryName = cols[6].trim();
        final categoryId = categoryName.isEmpty
            ? null
            : categoriesByName[categoryName.toLowerCase()]?.id;
        if (categoryName.isNotEmpty && categoryId == null) {
          throw FormatException('Unknown category "$categoryName"');
        }
        final note = cols[7].trim().isEmpty ? null : cols[7].trim();
        final id =
            idFactory?.call() ??
            'tx_import_${date.millisecondsSinceEpoch}_${seq++}';
        final tx = TransactionEntity(
          id: id,
          title: title.isEmpty ? 'Imported' : title,
          type: type,
          amount: amount,
          accountId: account.id,
          categoryId: type.isTransfer ? null : categoryId,
          note: note,
          tags: const ['imported'],
          occurredAt: date.isUtc ? date : date.toUtc(),
          createdAt: DateTime.now().toUtc(),
        );
        rows.add(CsvImportRowResult(lineNumber: lineNo, transaction: tx));
        ok++;
      } catch (e) {
        rows.add(CsvImportRowResult(lineNumber: lineNo, error: e.toString()));
        err++;
      }
    }

    return CsvImportPlan(rows: rows, okCount: ok, errorCount: err);
  }

  static List<String> _parseCsvLine(String line) {
    final out = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < line.length && line[i + 1] == '"') {
            buf.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          buf.write(ch);
        }
      } else if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        out.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    out.add(buf.toString());
    return out;
  }
}
