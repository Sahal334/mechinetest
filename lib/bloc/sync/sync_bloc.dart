import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/sync_engine.dart';
import 'sync_event.dart';
import 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final SyncEngine _syncEngine;

  SyncBloc({SyncEngine? syncEngine})
    : _syncEngine = syncEngine ?? SyncEngine(),
      super(SyncInitial()) {
    on<SyncRequested>(_onSyncRequested);
  }

  Future<void> _onSyncRequested(
    SyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    emit(SyncInProgress());
    try {
      final success = await _syncEngine.sync();
      if (success) {
        emit(SyncSuccess());
      } else {
        emit(const SyncFailure('Sync failed. Please try again.'));
      }
    } catch (e) {
      emit(SyncFailure(e.toString()));
    }
  }
}
