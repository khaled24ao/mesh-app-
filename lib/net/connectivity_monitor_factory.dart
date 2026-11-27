import 'connectivity_monitor.dart';
import 'connectivity_monitor_factory_web.dart'
    if (dart.library.io) 'connectivity_monitor_factory_io.dart' as impl;

ConnectivityMonitor createPlatformConnectivityMonitor() =>
    impl.createPlatformConnectivityMonitor();
