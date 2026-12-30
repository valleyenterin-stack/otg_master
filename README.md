# Flutter USB OTG Serial Monitor

A Clean Architecture starter project for Android USB OTG serial communication.

## Important compatibility notes

- Generic USB Host / OTG serial communication is supported here on Android.
- This is not a generic USB serial solution for iOS. Use a supported BLE, Wi-Fi,
  or manufacturer-supported accessory interface for iOS.
- The parser uses an illustrative frame protocol. It MUST be changed to match
  the actual device protocol before connecting real hardware.
- `usb_serial` versions and native Android compatibility can change. Check the
  package's current pub.dev documentation before upgrading dependencies.

## Example protocol used by the parser

`AA 55 | LEN_H LEN_L | TYPE | PAYLOAD... | XOR_CHECKSUM`

- Header: `AA 55`
- Payload length: 2-byte big-endian
- Type: 1 byte
- Payload: variable length
- Checksum: XOR of type and payload bytes

## Setup

1. Install Flutter and Android SDK.
2. From this directory run:

   ```bash
   flutter create --platforms=android .
   flutter pub get
   flutter analyze
   flutter test
   ```

3. Connect a USB serial device using a data-capable OTG adapter.
4. Run on an Android phone that supports USB Host mode:

   ```bash
   flutter run
   ```

5. Tap **Connect device** and approve Android's USB permission dialog.

## Android USB permission

There is no normal manifest permission named `USB_PERMISSION`. Android grants
per-device access through its USB Host API. The `usb_serial` plugin handles
the permission request as part of opening the selected USB port. If access is
denied, `open()` fails and the app reports an error.

The manifest declares the USB Host feature. No Bluetooth permissions are needed
for USB serial communication.

## Hardware configuration

The starter uses 115200 baud, 8 data bits, 1 stop bit, no parity. Change these
to match the hardware documentation. For reliable device selection, supply the
correct VID and PID to `UsbManager.connect()` rather than selecting the first
USB device.

## Before production

- Confirm exact VID/PID, baud rate, parity, stop bits and flow-control needs.
- Replace the example parser with the real framing and checksum rules.
- Add a maximum frame timeout and device-specific validation.
- Test detach/re-attach, permission denial, malformed frames and power loss.
- Confirm the chosen serial plugin supports your USB chipset and Android version.

## Notes

The app is a starter codebase, not a guarantee of compatibility with every USB
serial chipset. Native plugin APIs should be checked against the exact package
version resolved in `pubspec.lock`.
