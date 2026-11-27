import 'dart:io';

import 'android_connectivity_monitor.dart';
import 'connectivity_monitor.dart';

ConnectivityMonitor createPlatformConnectivityMonitor() {
  if (Platform.isAndroid) {
    return AndroidConnectivityMonitor();
  }
  return MockConnectivityMonitor();
}
