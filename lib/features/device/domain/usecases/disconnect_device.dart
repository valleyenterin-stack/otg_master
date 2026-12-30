import '../repositories/device_repository.dart';

class DisconnectDevice {
  const DisconnectDevice(this.repository);
  final DeviceRepository repository;

  Future<void> call() => repository.disconnect();
}
