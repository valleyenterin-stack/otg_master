import '../entities/device_data.dart';

abstract interface class DeviceRepository {
  Stream<DeviceData> get deviceDataStream;
  Stream<DeviceConnectionStatus> get connectionStream;

  Future<void> connect();
  Future<void> disconnect();
}

enum DeviceConnectionStatus {
  disconnected,
  connecting,
  connected,
  error,
}
