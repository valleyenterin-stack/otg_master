import '../../domain/entities/device_data.dart';

/// Example frame format (replace with your device's actual specification):
/// AA 55 | payload length (2-byte big endian) | type (1 byte)
/// | payload (N bytes) | XOR checksum (type XOR all payload bytes).
class DeviceProtocolParser {
  static const int _headerA = 0xAA;
  static const int _headerB = 0x55;
  static const int maxPayloadLength = 1024;

  final List<int> _buffer = <int>[];

  List<DeviceData> addBytes(List<int> bytes) {
    _buffer.addAll(bytes);
    final frames = <DeviceData>[];

    while (true) {
      final headerIndex = _findHeader();

      if (headerIndex < 0) {
        // Keep a trailing AA in case the next chunk begins with 55.
        final keepHeaderA = _buffer.isNotEmpty && _buffer.last == _headerA;
        _buffer
          ..clear();
        if (keepHeaderA) _buffer.add(_headerA);
        break;
      }

      if (headerIndex > 0) {
        _buffer.removeRange(0, headerIndex);
      }

      // Header + 2-byte length + type.
      if (_buffer.length < 5) break;

      final payloadLength = (_buffer[2] << 8) | _buffer[3];
      if (payloadLength > maxPayloadLength) {
        _buffer.removeAt(0);
        continue;
      }

      final totalLength = 2 + 2 + 1 + payloadLength + 1;
      if (_buffer.length < totalLength) break;

      final messageType = _buffer[4];
      final payload = List<int>.unmodifiable(
        _buffer.sublist(5, 5 + payloadLength),
      );
      final receivedChecksum = _buffer[totalLength - 1];
      final expectedChecksum = _checksum(messageType, payload);

      if (receivedChecksum != expectedChecksum) {
        // Move forward one byte and search for the next frame header.
        _buffer.removeAt(0);
        continue;
      }

      frames.add(DeviceData(
        messageType: messageType,
        payload: payload,
        receivedAt: DateTime.now(),
      ));
      _buffer.removeRange(0, totalLength);
    }

    return frames;
  }

  int _findHeader() {
    for (var i = 0; i < _buffer.length - 1; i++) {
      if (_buffer[i] == _headerA && _buffer[i + 1] == _headerB) {
        return i;
      }
    }
    return -1;
  }

  int _checksum(int type, List<int> payload) {
    var value = type;
    for (final byte in payload) {
      value ^= byte;
    }
    return value & 0xFF;
  }

  void reset() => _buffer.clear();
}
