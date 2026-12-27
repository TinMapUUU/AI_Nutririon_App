import 'dart:math';

import 'package:flutter/foundation.dart';

import '../storage/secure_storage_keys.dart';

@immutable
class DeviceIdentity {
  const DeviceIdentity({required this.id, required this.label});

  final String id;
  final String label;
}

class DeviceIdentityProvider {
  DeviceIdentityProvider(
    this._store, {
    this.platformOverride,
    Random? random,
    DateTime Function()? clock,
  }) : _random = random ?? Random.secure(),
       _clock = clock ?? DateTime.now;

  final KeyValueSecureStore _store;
  final TargetPlatform? platformOverride;
  final Random _random;
  final DateTime Function() _clock;

  String? _cachedDeviceId;
  Future<String>? _inFlightDeviceId;

  Future<DeviceIdentity> getIdentity() async {
    final deviceId = await _resolveDeviceId();

    final platform = platformOverride ?? defaultTargetPlatform;
    final label = switch (platform) {
      TargetPlatform.iOS => 'iOS device',
      TargetPlatform.android => 'Android device',
      _ => 'Mobile device',
    };

    return DeviceIdentity(id: deviceId, label: label);
  }

  Future<String> _resolveDeviceId() {
    final cached = _cachedDeviceId;
    if (cached != null && cached.trim().isNotEmpty) {
      return Future<String>.value(cached);
    }

    final existing = _inFlightDeviceId;
    if (existing != null) {
      return existing;
    }

    final future = _loadOrCreateDeviceId();
    _inFlightDeviceId = future;
    return future.whenComplete(() {
      if (identical(_inFlightDeviceId, future)) {
        _inFlightDeviceId = null;
      }
    });
  }

  Future<String> _loadOrCreateDeviceId() async {
    final stored = await _store.read(SecureStorageKeys.deviceId);
    if (stored != null && stored.trim().isNotEmpty) {
      _cachedDeviceId = stored.trim();
      return _cachedDeviceId!;
    }

    final created = _createDeviceId();
    await _store.write(SecureStorageKeys.deviceId, created);
    _cachedDeviceId = created;
    return created;
  }

  String _createDeviceId() {
    final ts = _clock().millisecondsSinceEpoch.toRadixString(36);
    const alphabet = '0123456789abcdefghijklmnopqrstuvwxyz';
    final buffer = StringBuffer();
    for (var i = 0; i < 24; i++) {
      buffer.write(alphabet[_random.nextInt(alphabet.length)]);
    }
    return '$ts-$buffer';
  }
}
