import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce/hive.dart';
import 'package:injectable/injectable.dart';

/// Provides the 32-byte AES key used to encrypt Hive boxes at rest.
abstract interface class HiveEncryptionKeyStore {
  Future<Uint8List> getOrCreateKey();

  /// Removes the stored key (used by startup wipe / recovery).
  Future<void> clearKey();
}

/// In-memory key store for unit tests (and callers that inject a fixed key).
class InMemoryHiveEncryptionKeyStore implements HiveEncryptionKeyStore {
  InMemoryHiveEncryptionKeyStore([Uint8List? seed]) : _seed = seed;

  Uint8List? _seed;

  @override
  Future<Uint8List> getOrCreateKey() async {
    return _seed ??= Uint8List.fromList(Hive.generateSecureKey());
  }

  @override
  Future<void> clearKey() async {
    _seed = null;
  }
}

@LazySingleton(as: HiveEncryptionKeyStore)
class SecureHiveEncryptionKeyStore implements HiveEncryptionKeyStore {
  SecureHiveEncryptionKeyStore() : _storage = const FlutterSecureStorage();

  /// Test-only constructor that injects a storage mock/fake.
  SecureHiveEncryptionKeyStore.withStorage(this._storage);

  static const String storageKey = 'ispend_hive_aes_key_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<Uint8List> getOrCreateKey() async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) {
      final bytes = base64Decode(existing);
      if (bytes.length == 32) {
        return Uint8List.fromList(bytes);
      }
    }

    final generated = Uint8List.fromList(Hive.generateSecureKey());
    await _storage.write(key: storageKey, value: base64Encode(generated));
    return generated;
  }

  @override
  Future<void> clearKey() async {
    await _storage.delete(key: storageKey);
  }
}
