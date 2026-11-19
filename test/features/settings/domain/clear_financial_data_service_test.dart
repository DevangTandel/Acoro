import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/features/settings/domain/services/clear_financial_data_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('acoro_purge_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('purgeLocalBackupFiles removes acoro and pre_restore backups only', () {
    final keep = File('${tempDir.path}/notes.txt')..writeAsStringSync('x');
    final backup = File('${tempDir.path}/acoro_backup_2026.ispendbak')
      ..writeAsStringSync('bak');
    final pre = File('${tempDir.path}/pre_restore_abc.ispendbak')
      ..writeAsStringSync('pre');
    final other = File('${tempDir.path}/other.ispendbak')
      ..writeAsStringSync('other');

    final deleted = purgeLocalBackupFiles(tempDir);

    expect(deleted, 2);
    expect(keep.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);
    expect(backup.existsSync(), isFalse);
    expect(pre.existsSync(), isFalse);
  });

  test('purgeLocalBackupFiles is a no-op on missing directory', () {
    final missing = Directory('${tempDir.path}/does_not_exist');
    expect(purgeLocalBackupFiles(missing), 0);
  });
}
