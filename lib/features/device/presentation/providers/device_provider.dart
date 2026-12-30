import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/usb_manager.dart';
import '../../data/parsers/device_protocol_parser.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/entities/device_data.dart';
import '../../domain/repositories/device_repository.dart';

final usbManagerProvider = Provider<UsbManager>((ref) {
  final manager = UsbManager();
  ref.onDispose(() => unawaited(manager.dispose()));
  return manager;
});

final deviceRepositoryProvider = Provider<DeviceRepositoryImpl>((ref) {
  final repository = DeviceRepositoryImpl(
    usbManager: ref.watch(usbManagerProvider),
    parser: DeviceProtocolParser(),
  );
  ref.onDispose(() => unawaited(repository.dispose()));
  return repository;
});

enum DeviceStatus { disconnected, connecting, connected, reconnecting, error }

class DeviceState {
  const DeviceState({
    this.status = DeviceStatus.disconnected,
    this.latestData,
    this.error,
    this.retryCount = 0,
  });

  final DeviceStatus status;
  final DeviceData? latestData;
  final String? error;
  final int retryCount;

  DeviceState copyWith({
    DeviceStatus? status,
    DeviceData? latestData,
    String? error,
    int? retryCount,
    bool clearError = false,
  }) {
    return DeviceState(
      status: status ?? this.status,
      latestData: latestData ?? this.latestData,
      error: clearError ? null : error ?? this.error,
      retryCount: retryCount ?? this.retryCount,
    );
  }
}

final deviceProvider =
    StateNotifierProvider<DeviceNotifier, DeviceState>((ref) {
  return DeviceNotifier(ref.watch(deviceRepositoryProvider));
});

class DeviceNotifier extends StateNotifier<DeviceState> {
  DeviceNotifier(this.repository) : super(const DeviceState()) {
    _dataSubscription = repository.deviceDataStream.listen((data) {
      state = state.copyWith(latestData: data);
    });

    _connectionSubscription = repository.connectionStream.listen((status) {
      if (_manualDisconnect) return;
      if (status == DeviceConnectionStatus.disconnected &&
          _wasConnected) {
        _wasConnected = false;
        unawaited(_retryConnect());
      } else if (status == DeviceConnectionStatus.connected) {
        _wasConnected = true;
        _retryCount = 0;
        state = state.copyWith(
          status: DeviceStatus.connected,
          retryCount: 0,
          clearError: true,
        );
      }
    });
  }

  final DeviceRepositoryImpl repository;
  StreamSubscription? _dataSubscription;
  StreamSubscription? _connectionSubscription;
  bool _manualDisconnect = false;
  bool _wasConnected = false;
  bool _disposed = false;
  int _retryCount = 0;
  static const int maxRetries = 5;

  Future<void> connect() async {
    _manualDisconnect = false;
    _retryCount = 0;
    await _attemptConnect();
  }

  Future<void> _attemptConnect() async {
    if (_disposed || _manualDisconnect) return;
    state = state.copyWith(
      status: DeviceStatus.connecting,
      clearError: true,
    );
    try {
      await repository.connect();
      if (_disposed) return;
      _wasConnected = true;
      _retryCount = 0;
      state = state.copyWith(
        status: DeviceStatus.connected,
        retryCount: 0,
        clearError: true,
      );
    } catch (error) {
      if (_disposed) return;
      state = state.copyWith(
        status: DeviceStatus.error,
        error: error.toString(),
      );
      await _retryConnect();
    }
  }

  Future<void> _retryConnect() async {
    if (_disposed || _manualDisconnect || _retryCount >= maxRetries) {
      state = state.copyWith(status: DeviceStatus.error);
      return;
    }

    _retryCount++;
    final delaySeconds = 1 << (_retryCount - 1);
    state = state.copyWith(
      status: DeviceStatus.reconnecting,
      retryCount: _retryCount,
    );

    await Future<void>.delayed(Duration(seconds: delaySeconds));
    if (!_disposed && !_manualDisconnect) {
      await _attemptConnect();
    }
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _wasConnected = false;
    await repository.disconnect();
    state = state.copyWith(
      status: DeviceStatus.disconnected,
      clearError: true,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _dataSubscription?.cancel();
    _connectionSubscription?.cancel();
    super.dispose();
  }
}
