import 'dart:async';

import '../../domain/entities/device_data.dart';
import '../../domain/repositories/device_repository.dart';
import '../datasources/usb_manager.dart';
import '../parsers/device_protocol_parser.dart';

class DeviceRepositoryImpl implements DeviceRepository {
  DeviceRepositoryImpl({
    required this.usbManager,
    required this.parser,
  }) {
    _bytesSubscription = usbManager.bytesStream.listen((bytes) {
      for (final frame in parser.addBytes(bytes)) {
        if (!_dataController.isClosed) _dataController.add(frame);
      }
    }, onError: _dataController.addError);

    _stateSubscription = usbManager.stateStream.listen((state) {
      if (_connectionController.isClosed) return;
      _connectionController.add(_mapState(state));
    });
  }

  final UsbManager usbManager;
  final DeviceProtocolParser parser;

  final _dataController = StreamController<DeviceData>.broadcast();
  final _connectionController =
      StreamController<DeviceConnectionStatus>.broadcast();

  StreamSubscription? _bytesSubscription;
  StreamSubscription? _stateSubscription;

  DeviceConnectionStatus _mapState(UsbManagerState state) {
    return switch (state) {
      UsbManagerState.disconnected =>
        DeviceConnectionStatus.disconnected,
      UsbManagerState.connecting => DeviceConnectionStatus.connecting,
      UsbManagerState.connected => DeviceConnectionStatus.connected,
      UsbManagerState.error => DeviceConnectionStatus.error,
    };
  }

  @override
  Stream<DeviceData> get deviceDataStream => _dataController.stream;

  @override
  Stream<DeviceConnectionStatus> get connectionStream =>
      _connectionController.stream;

  @override
  Future<void> connect() async {
    parser.reset();
    await usbManager.connect();
  }

  @override
  Future<void> disconnect() async {
    parser.reset();
    await usbManager.disconnect();
  }

  Future<void> dispose() async {
    await _bytesSubscription?.cancel();
    await _stateSubscription?.cancel();
    await usbManager.dispose();
    await _dataController.close();
    await _connectionController.close();
  }
}
