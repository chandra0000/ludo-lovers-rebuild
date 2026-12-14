import '../domain/persistence/local_dice_state.dart';

/// A draw advances only after its authoritative roll command is accepted.
class LocalDiceSequence {
  LocalDiceSequence(LocalDiceState state) : _state = state;
  LocalDiceState _state;
  (LocalDiceState, int)? _pending;
  LocalDiceState get state => _state;
  int get peek => (_pending ??= _state.next()).$2;

  void commit() {
    final pending = _pending;
    if (pending == null) throw StateError('No local dice draw to commit');
    _state = pending.$1;
    _pending = null;
  }
}
