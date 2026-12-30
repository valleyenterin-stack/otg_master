import 'package:flutter_test/flutter_test.dart';
import 'package:usb_otg_flutter/features/device/data/parsers/device_protocol_parser.dart';

void main() {
  group('DeviceProtocolParser', () {
    test('parses a complete example frame', () {
      final parser = DeviceProtocolParser();

      // AA 55 | 00 03 | 01 | 10 20 30 | 00
      // XOR checksum: 01 ^ 10 ^ 20 ^ 30 = 01 (hex).
      final frames = parser.addBytes([
        0xAA, 0x55, 0x00, 0x03, 0x01, 0x10, 0x20, 0x30, 0x01,
      ]);

      expect(frames, hasLength(1));
      expect(frames.single.messageType, 0x01);
      expect(frames.single.payload, [0x10, 0x20, 0x30]);
    });

    test('reassembles a frame split across chunks', () {
      final parser = DeviceProtocolParser();

      expect(parser.addBytes([0xAA, 0x55, 0x00]), isEmpty);
      expect(
        parser.addBytes([0x01, 0x02, 0x10, 0x11, 0x03]),
        hasLength(1),
      );
    });
  });
}
