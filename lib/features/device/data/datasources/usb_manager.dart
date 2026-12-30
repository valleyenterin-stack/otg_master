import 'dart:async';
import 'dart:typed_data';

import 'package:usb_serial/usb_serial.dart';

enum UsbManagerState { disconnected, connecting, connected, error }

/// Android USB serial adapter. Generic USB OTG serial is Android-only.
class UsbManager {
  UsbPort? _port;
  StreamSubscription<Uint8List>? _inputSubscription;
  StreamSubscription<UsbEvent>? _usbEventSubscription;

  final _bytesController =
      StreamController<Uint8List>.broadcast();
  final _stateController =
      StreamController<UsbManagerState>.broadcast();

  UsbManagerState _state = UsbManagerState.disconnected;

  Stream<Uint8List> get bytesStream => _bytesController.stream;
  Stream<UsbManagerState> get stateStream => _stateController.stream;
  UsbManagerState get state => _state;

  UsbManager() {
    _usbEventSubscription = UsbSerial.usbEventStream?.listen((event) {
      if (event.event == UsbEvent.ACTION_USB_DETACHED) {
        unawaited(disconnect());
      }
    });
  }

  void _setState(UsbManagerState value) {
    _state = value;
    if (!_stateController.isClosed) _stateController.add(value);
  }

  Future<List<UsbDevice>> listDevices() => UsbSerial.listDevices();

  Future<void> connect({
    int baudRate = 115200,
    int? vendorId,
    int? productId,
  }) async {
    if (_state == UsbManagerState.connected) return;

    _setState(UsbManagerState.connecting);

    try {
      final devices = await UsbSerial.listDevices();
      final matches = devices.where((device) {
        final vendorMatches =
            vendorId == null || device.vid == vendorId;
        final productMatches =
            productId == null || device.pid == productId;
        return vendorMatches && productMatches;
      }).toList();

      if (matches.isEmpty) {
        throw StateError('No matching USB serial device found.');
      }

      final port = await matches.first.create();
      if (port == null) {
        throw StateError('Could not create USB serial port.');
      }

      _port = port;
      final opened = await port.open();
      if (!opened) {
        throw StateError(
          'USB port did not open. Permission may have been denied.',
        );
      }

      await port.setPortParameters(
        baudRate,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );

      _inputSubscription = port.inputStream?.listen(
        (data) {
          if (!_bytesController.isClosed) {
            _bytesController.add(Uint8List.fromList(data));
          }
        },
        onError: (Object error, StackTrace stack) {
          _setState(UsbManagerState.error);
          unawaited(disconnect());
        },
        onDone: () {
          unawaited(disconnect());
        },
        cancelOnError: false,
      );

      _setState(UsbManagerState.connected);
    } catch (_) {
      await _closePort();
      _setState(UsbManagerState.error);
      rethrow;
    }
  }

  Future<void> write(List<int> bytes) async {
    final port = _port;
    if (port == null || _state != UsbManagerState.connected) {
      throw StateError('USB device is not connected.');
    }
    await port.write(Uint8List.fromList(bytes));
  }

  Future<void> _closePort() async {
    await _inputSubscription?.cancel();
    _inputSubscription = null;

    final port = _port;
    _port = null;
    if (port != null) {
      try {
        await port.close();
      } catch (_) {
        // The peripheral may already have been physically removed.
      }
    }
  }

  Future<void> disconnect() async {
    await _closePort();
    _setState(UsbManagerState.disconnected);
  }

  Future<void> dispose() async {
    await disconnect();
    await _usbEventSubscription?.cancel();
    await _bytesController.close();
    await _stateController.close();
  }
}
