import 'store.dart';
import 'store_factory_web.dart'
    if (dart.library.io) 'store_factory_io.dart' as impl;

Store createPlatformStore() => impl.createStore();
