import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/device/presentation/screens/device_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: UsbOtgApp()));
}

class UsbOtgApp extends StatelessWidget {
  const UsbOtgApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'USB OTG Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const DeviceScreen(),
    );
  }
}
