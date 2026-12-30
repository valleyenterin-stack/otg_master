import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/device_provider.dart';

class DeviceScreen extends ConsumerWidget {
  const DeviceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(deviceProvider);
    final notifier = ref.read(deviceProvider.notifier);
    final connected = device.status == DeviceStatus.connected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('USB OTG Monitor'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.usb,
                  color: _statusColor(device.status),
                ),
                title: const Text('Connection'),
                subtitle: Text(device.status.name.toUpperCase()),
                trailing: device.status == DeviceStatus.connecting ||
                        device.status == DeviceStatus.reconnecting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: device.status == DeviceStatus.connecting
                  ? null
                  : connected
                      ? notifier.disconnect
                      : notifier.connect,
              icon: Icon(connected ? Icons.link_off : Icons.usb),
              label: Text(connected ? 'Disconnect' : 'Connect device'),
            ),
            if (device.status == DeviceStatus.reconnecting)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Reconnect attempt ${device.retryCount} of 5'),
              ),
            const SizedBox(height: 24),
            Text('Latest received frame',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: device.latestData == null
                      ? const Center(
                          child: Text('Waiting for device data…'),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Message type: ${device.latestData!.messageType}'),
                            const SizedBox(height: 12),
                            const Text('Payload (hex):'),
                            const SizedBox(height: 8),
                            SelectableText(device.latestData!.payloadHex),
                            const SizedBox(height: 12),
                            Text('Received: ${device.latestData!.receivedAt}'),
                          ],
                        ),
                ),
              ),
            ),
            if (device.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  device.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(DeviceStatus status) => switch (status) {
        DeviceStatus.connected => Colors.green,
        DeviceStatus.connecting || DeviceStatus.reconnecting => Colors.orange,
        DeviceStatus.disconnected || DeviceStatus.error => Colors.red,
      };
}
