import 'local_db.dart';

class SyncError {
  const SyncError(this.outboxId, this.message);
  final int outboxId;
  final String message;
}

class SyncResult {
  const SyncResult({
    required this.isOnline,
    required this.waitingCount,
    required this.errors,
  });
  final bool isOnline;
  final int waitingCount;
  final List<SyncError> errors;
}

class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();
  final LocalDb _db = LocalDb.instance;

  Future<SyncResult> sync(String email, String password) async =>
      _offlineResult();

  Future<void> acknowledgeErrors(List<SyncError> errors) =>
      _db.deleteOutboxIds(errors.map((error) => error.outboxId).toList());

  Future<SyncResult> _offlineResult() async => SyncResult(
    isOnline: false,
    waitingCount: await _db.outboxCount(),
    errors: const [],
  );
}
