import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

abstract interface class DataExportService {
  String buildCsv({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
  });

  Future<Result<File>> exportCsvFile({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    Directory? overrideDirectory,
  });

  Future<Result<List<int>>> buildPdfBytes({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    String? primaryCurrencyCode,
  });

  Future<Result<File>> exportPdfFile({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    String? primaryCurrencyCode,
    Directory? overrideDirectory,
  });
}

@LazySingleton(as: DataExportService)
class DefaultDataExportService implements DataExportService {
  @override
  String buildCsv({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
  }) {
    final accountsById = {for (final a in accounts) a.id: a};
    final categoriesById = {for (final c in categories) c.id: c};
    final buf = StringBuffer(
      'date,title,type,amount,currency,account,category,note\n',
    );
    final dateFmt = DateFormat('yyyy-MM-dd');
    for (final tx in transactions) {
      final account = accountsById[tx.accountId]?.name ?? tx.accountId;
      final category = tx.categoryId == null
          ? ''
          : (categoriesById[tx.categoryId]?.name ?? tx.categoryId!);
      final note = (tx.note ?? '').replaceAll('"', '""');
      buf.writeln(
        [
          dateFmt.format(tx.occurredAt.toLocal()),
          '"${tx.title.replaceAll('"', '""')}"',
          tx.type.name,
          tx.amount.majorAmount.toStringAsFixed(2),
          tx.amount.currencyCode,
          '"$account"',
          '"$category"',
          '"$note"',
        ].join(','),
      );
    }
    return buf.toString();
  }

  @override
  Future<Result<File>> exportCsvFile({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    Directory? overrideDirectory,
  }) async {
    if (transactions.isEmpty) {
      return const Result.failure(
        AppFailure.validation(message: 'No transactions to export'),
      );
    }
    try {
      final csv = buildCsv(
        transactions: transactions,
        accounts: accounts,
        categories: categories,
      );
      final dir = overrideDirectory ?? await getTemporaryDirectory();
      final file = File(
        '${dir.path}/acoro_export_${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsString(csv);
      return Result.success(file);
    } catch (error) {
      return Result.failure(
        AppFailure.unexpected(message: 'CSV export failed', error: error),
      );
    }
  }

  @override
  Future<Result<List<int>>> buildPdfBytes({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    String? primaryCurrencyCode,
  }) async {
    if (transactions.isEmpty) {
      return const Result.failure(
        AppFailure.validation(message: 'No transactions to export'),
      );
    }
    try {
      final accountsById = {for (final a in accounts) a.id: a};
      final categoriesById = {for (final c in categories) c.id: c};
      final doc = pw.Document();
      final dateFmt = DateFormat.yMMMd();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Text(
              'ACORO Export',
              style: const pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text('Generated ${dateFmt.format(DateTime.now())}'),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: const [
                'Date',
                'Title',
                'Type',
                'Amount',
                'Account',
                'Category',
              ],
              data: [
                for (final tx in transactions)
                  [
                    dateFmt.format(tx.occurredAt.toLocal()),
                    tx.title,
                    tx.type.name,
                    tx.amount.format(currencyCode: primaryCurrencyCode),
                    accountsById[tx.accountId]?.name ?? '',
                    tx.categoryId == null
                        ? ''
                        : (categoriesById[tx.categoryId]?.name ?? ''),
                  ],
              ],
            ),
          ],
        ),
      );
      return Result.success(await doc.save());
    } catch (error) {
      return Result.failure(
        AppFailure.unexpected(message: 'PDF export failed', error: error),
      );
    }
  }

  @override
  Future<Result<File>> exportPdfFile({
    required List<TransactionEntity> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    String? primaryCurrencyCode,
    Directory? overrideDirectory,
  }) async {
    final bytesResult = await buildPdfBytes(
      transactions: transactions,
      accounts: accounts,
      categories: categories,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    return bytesResult.fold(
      onSuccess: (bytes) async {
        try {
          final dir = overrideDirectory ?? await getTemporaryDirectory();
          final file = File(
            '${dir.path}/acoro_export_${DateTime.now().millisecondsSinceEpoch}.pdf',
          );
          await file.writeAsBytes(bytes);
          return Result.success(file);
        } catch (error) {
          return Result.failure(
            AppFailure.unexpected(message: 'PDF write failed', error: error),
          );
        }
      },
      onFailure: (failure) async => Result.failure(failure),
    );
  }
}
