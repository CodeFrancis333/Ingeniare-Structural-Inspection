import '../../../core/undo/undo_command.dart';
import '../../elements/data/element_repository.dart';
import '../../elements/domain/element.dart';
import '../../nodes/data/node_repository.dart';
import '../../nodes/domain/node.dart';

class AddNodeCommand implements UndoCommand {
  AddNodeCommand(this.repo, this.projectId, this.node);

  final NodeRepository repo;
  final String projectId;
  final Node node;

  @override
  Future<void> execute() => repo.create(node, projectId);

  @override
  Future<void> undo() => repo.delete(node.id, projectId);
}

class MoveNodeCommand implements UndoCommand {
  MoveNodeCommand(this.repo, this.projectId, this.from, this.to);

  final NodeRepository repo;
  final String projectId;
  final Node from;
  final Node to;

  @override
  Future<void> execute() => repo.update(to, projectId);

  @override
  Future<void> undo() => repo.update(from, projectId);
}

class AddElementCommand implements UndoCommand {
  AddElementCommand(this.repo, this.projectId, this.element);

  final ElementRepository repo;
  final String projectId;
  final Element element;

  @override
  Future<void> execute() => repo.create(element, projectId);

  @override
  Future<void> undo() => repo.delete(element.id, projectId);
}

class DeleteElementCommand implements UndoCommand {
  DeleteElementCommand(this.repo, this.projectId, this.element);

  final ElementRepository repo;
  final String projectId;
  final Element element;

  @override
  Future<void> execute() => repo.delete(element.id, projectId);

  @override
  Future<void> undo() => repo.create(element, projectId);
}
