import '../repositories/device_repository.dart';

class ConnectDevice {
  const ConnectDevice(this.repository);
  final DeviceRepository repository;

  Future<void> call() => repository.connect();
}
