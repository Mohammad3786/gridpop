import 'dart:convert';

import 'package:hive_ce_flutter/hive_flutter.dart';

/// Abstraction for offline key-value persistence.
abstract interface class StorageService {
  Future<void> init();
  Future<Map<String, dynamic>?> readJson(String key);
  Future<void> writeJson(String key, Map<String, dynamic> value);
  Future<void> delete(String key);
}

/// Canonical storage keys.
class StorageKeys {
  StorageKeys._();

  static const String boxName = 'gridpop_store';
  static const String profile = 'profile_v1';
  static const String activeRun = 'active_run_v1';
  static const String purchaseReceipt = 'purchase_receipt_v1';
  static const String consent = 'consent_v1';
}

/// Fast offline key-value storage backed by Hive CE.
class HiveStorageService implements StorageService {
  Box<String>? _box;

  @override
  Future<void> init() async {
    if (_box != null && _box!.isOpen) return;
    await Hive.initFlutter();
    _box = await Hive.openBox<String>(StorageKeys.boxName);
  }

  Box<String> get _requireBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('HiveStorageService.init() must be called first');
    }
    return box;
  }

  @override
  Future<Map<String, dynamic>?> readJson(String key) async {
    final raw = _requireBox.get(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeJson(String key, Map<String, dynamic> value) async {
    await _requireBox.put(key, jsonEncode(value));
  }

  @override
  Future<void> delete(String key) async {
    await _requireBox.delete(key);
  }
}

/// In-memory [StorageService] for unit/widget tests and fallback scenarios.
class InMemoryStorageService implements StorageService {
  final Map<String, String> _data = {};

  @override
  Future<void> init() async {}

  @override
  Future<Map<String, dynamic>?> readJson(String key) async {
    final raw = _data[key];
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  @override
  Future<void> writeJson(String key, Map<String, dynamic> value) async {
    _data[key] = jsonEncode(value);
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}
