abstract class UndoCommand {
  Future<void> execute();
  Future<void> undo();
}

class CompositeUndoCommand implements UndoCommand {
  CompositeUndoCommand(this.commands);

  final List<UndoCommand> commands;

  @override
  Future<void> execute() async {
    for (final command in commands) {
      await command.execute();
    }
  }

  @override
  Future<void> undo() async {
    for (final command in commands.reversed) {
      await command.undo();
    }
  }
}

class HistoryController {
  final List<UndoCommand> _undo = <UndoCommand>[];
  final List<UndoCommand> _redo = <UndoCommand>[];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  Future<void> execute(UndoCommand command) async {
    await command.execute();
    _undo.add(command);
    _redo.clear();
  }

  void record(UndoCommand command) {
    _undo.add(command);
    _redo.clear();
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    final command = _undo.removeLast();
    await command.undo();
    _redo.add(command);
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    final command = _redo.removeLast();
    await command.execute();
    _undo.add(command);
  }
}
