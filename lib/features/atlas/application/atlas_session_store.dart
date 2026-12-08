import 'atlas_chat_controller.dart';
import '../data/atlas_repository.dart';

/// Owned by the authenticated account, not by a temporary chat sheet.
/// Each page entry resumes its own conversation until New conversation is used.
class AtlasSessionStore {
  AtlasSessionStore(this.repository);
  final AtlasRepository repository;
  final Map<String, AtlasChatController> _sessions = {};
  bool _disposed = false;

  AtlasChatController forPage(String key, {String? origin}) {
    if (_disposed) throw StateError('Atlas account session is closed');
    return _sessions.putIfAbsent(
      key,
      () => AtlasChatController(repository, origin: origin ?? key),
    );
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final session in _sessions.values) {
      session.dispose();
    }
    _sessions.clear();
  }
}
