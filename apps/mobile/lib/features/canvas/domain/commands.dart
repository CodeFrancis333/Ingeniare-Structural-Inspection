import '../../../core/undo/undo_command.dart';
import '../../elements/data/element_repository.dart';
import '../../elements/domain/element.dart';
import '../../grids/data/grid_repository.dart';
import '../../grids/domain/grid_line.dart';
import '../../inspections/data/inspection_repository.dart';
import '../../inspections/domain/inspection.dart';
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

class DuplicateNodeCommand implements UndoCommand {
  DuplicateNodeCommand(this.repo, this.projectId, this.node);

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

class DeleteNodeCommand implements UndoCommand {
  DeleteNodeCommand(
    this.nodeRepo,
    this.elementRepo,
    this.projectId,
    this.node,
    this.connectedElements,
  );

  final NodeRepository nodeRepo;
  final ElementRepository elementRepo;
  final String projectId;
  final Node node;
  final List<Element> connectedElements;

  @override
  Future<void> execute() async {
    for (final element in connectedElements) {
      await elementRepo.delete(element.id, projectId);
    }
    await nodeRepo.delete(node.id, projectId);
  }

  @override
  Future<void> undo() async {
    await nodeRepo.create(node, projectId);
    for (final element in connectedElements) {
      await elementRepo.create(element, projectId);
    }
  }
}

class AddGridLineCommand implements UndoCommand {
  AddGridLineCommand(this.repo, this.projectId, this.line);

  final GridRepository repo;
  final String projectId;
  final GridLine line;

  @override
  Future<void> execute() => repo.create(line, projectId);

  @override
  Future<void> undo() => repo.delete(line.id, projectId);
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

class UpdateElementCommand implements UndoCommand {
  UpdateElementCommand(this.repo, this.projectId, this.from, this.to);

  final ElementRepository repo;
  final String projectId;
  final Element from;
  final Element to;

  @override
  Future<void> execute() => repo.update(to, projectId);

  @override
  Future<void> undo() => repo.update(from, projectId);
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

class UpsertInspectionCommand implements UndoCommand {
  UpsertInspectionCommand(
    this.repo,
    this.projectId,
    this.after, {
    this.before,
  });

  final InspectionRepository repo;
  final String projectId;
  final Inspection? before;
  final Inspection after;

  @override
  Future<void> execute() => repo.upsert(after, projectId);

  @override
  Future<void> undo() async {
    if (before == null) {
      await repo.delete(after.id, projectId);
      return;
    }
    await repo.upsert(before!, projectId);
  }
}
