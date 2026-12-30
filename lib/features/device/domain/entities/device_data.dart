class DeviceData {
  const DeviceData({
    required this.messageType,
    required this.payload,
    required this.receivedAt,
  });

  final int messageType;
  final List<int> payload;
  final DateTime receivedAt;

  String get payloadHex => payload
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join(' ')
      .toUpperCase();
}
