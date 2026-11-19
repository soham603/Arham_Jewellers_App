import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _deviceIdKey = 'arham_device_id';
const Duration _storageReadTimeout = Duration(seconds: 2);

final FlutterSecureStorage _deviceIdStorage = const FlutterSecureStorage(
  aOptions: AndroidOptions(resetOnError: true),
);

String? _cachedDeviceId;
Future<String>? _pendingDeviceId;

Future<String> getDeviceId() {
  final cached = _cachedDeviceId;
  if (cached != null && cached.isNotEmpty) return Future.value(cached);

  final pending = _pendingDeviceId;
  if (pending != null) return pending;

  final future = _resolveDeviceId();
  _pendingDeviceId = future;
  return future.whenComplete(() {
    _pendingDeviceId = null;
  });
}

Future<String> _resolveDeviceId() async {
  final stored = await _readStoredDeviceId();
  if (stored != null) {
    _cachedDeviceId = stored;
    return stored;
  }

  final seeded = await _seedDeviceId();
  await _writeStoredDeviceId(seeded);
  _cachedDeviceId = seeded;
  return seeded;
}

Future<String?> _readStoredDeviceId() async {
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      final value = await _deviceIdStorage
          .read(key: _deviceIdKey)
          .timeout(_storageReadTimeout);
      if (value != null && value.isNotEmpty) return value;
      break;
    } catch (_) {
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }
  }

  try {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_deviceIdKey);
    if (value != null && value.isNotEmpty) return value;
  } catch (_) {}

  return null;
}

Future<void> _writeStoredDeviceId(String value) async {
  try {
    await _deviceIdStorage
        .write(key: _deviceIdKey, value: value)
        .timeout(_storageReadTimeout);
  } catch (_) {}

  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_deviceIdKey, value);
  } catch (_) {}
}

Future<String> _seedDeviceId() async {
  if (kIsWeb) return _generateDeviceUuid();

  try {
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      if (androidInfo.id.isNotEmpty) return androidInfo.id;
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      final vendorId = iosInfo.identifierForVendor;
      if (vendorId != null && vendorId.isNotEmpty) return vendorId;
    }
  } catch (_) {}

  return _generateDeviceUuid();
}

String _generateDeviceUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int byte) => byte.toRadixString(16).padLeft(2, '0');
  final value = bytes.map(hex).join();
  return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
      '${value.substring(12, 16)}-${value.substring(16, 20)}-'
      '${value.substring(20)}';
}

Future<String> getDeviceName() async {
  if (kIsWeb) {
    return 'Web Browser';
  }

  final deviceInfo = DeviceInfoPlugin();
  try {
    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      return androidInfo.model;
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return iosInfo.name;
    }
  } catch (_) {
    return 'Unknown Device';
  }
  return 'Unknown Device';
}
