import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../database/data_change_bus.dart';

/// Reloads a cubit whenever any of the given data scopes change, so every
/// screen reflects writes made elsewhere in the app immediately.
mixin BusRefresh<S> on Cubit<S> {
  StreamSubscription<void>? _busSubscription;

  void refreshOn(DataChangeBus bus, Set<DataScope> scopes, Future<void> Function() reload) {
    _busSubscription?.cancel();
    _busSubscription = bus.on(scopes).listen((_) {
      if (!isClosed) reload();
    });
  }

  @override
  Future<void> close() async {
    await _busSubscription?.cancel();
    return super.close();
  }
}
