import 'package:flutter_test/flutter_test.dart';

import 'package:inspection_app/features/canvas/domain/topology_actions.dart';
import 'package:inspection_app/core/undo/undo_command.dart';
import 'package:inspection_app/features/elements/data/element_repository.dart';
import 'package:inspection_app/features/elements/domain/element.dart';
import 'package:inspection_app/features/grids/data/grid_repository.dart';
import 'package:inspection_app/features/grids/domain/grid_line.dart';
import 'package:inspection_app/features/levels/domain/level.dart';
import 'package:inspection_app/features/nodes/data/node_repository.dart';
import 'package:inspection_app/features/nodes/domain/node.dart';

void main() {
  group('topology actions', () {
    test('buildAutoGridCommandsForNodes only creates missing base-level grids', () async {
      final gridRepo = _FakeGridRepository([
        const GridLine(id: 'x0', axisType: GridAxisType.vertical, label: 'A', position: 0, levelId: null),
      ]);
      final commands = buildAutoGridCommandsForNodes(
        nodes: const [
          Node(id: 'n1', levelId: 'lvl0', x: 1000, y: 1000),
          Node(id: 'n2', levelId: 'lvl0', x: 1100, y: 1000),
        ],
        level: const Level(id: 'lvl0', name: 'Ground', elevation: 0, sortOrder: 0),
        existingLines: gridRepo.lines,
        gridRepo: gridRepo,
        projectId: 'p1',
      );

      expect(commands, hasLength(2));
      await _executeAll(commands);
      expect(gridRepo.lines.where((line) => line.axisType == GridAxisType.horizontal), hasLength(1));
      expect(gridRepo.lines.where((line) => line.axisType == GridAxisType.vertical), hasLength(2));
    });

    test('buildSplitCommandsForMovedNodes splits a beam crossing the moved node', () async {
      final elementRepo = _FakeElementRepository([
        const Element(
          id: 'e1',
          levelId: 'lvl0',
          type: ElementType.beam,
          startNodeId: 'a',
          endNodeId: 'b',
          tag: 'B1',
          remarks: null,
          section: null,
          material: null,
          width: null,
          height: null,
          thickness: null,
          betaAngle: null,
        ),
      ]);

      final commands = buildSplitCommandsForMovedNodes(
        movedNodes: const [
          Node(id: 'moved', levelId: 'lvl0', x: 1050, y: 1000),
        ],
        elements: elementRepo.elements,
        nodes: const [
          Node(id: 'a', levelId: 'lvl0', x: 1000, y: 1000),
          Node(id: 'b', levelId: 'lvl0', x: 1100, y: 1000),
        ],
        elementRepo: elementRepo,
        projectId: 'p1',
      );

      expect(commands, hasLength(3));
      await _executeAll(commands);
      expect(elementRepo.elements, hasLength(2));
      expect(elementRepo.elements.every((element) => element.startNodeId == 'moved' || element.endNodeId == 'moved'), isTrue);
    });

    test('buildDeleteNodeCommands merges compatible collinear beam segments', () async {
      final nodeRepo = _FakeNodeRepository(const [
        Node(id: 'a', levelId: 'lvl0', x: 1000, y: 1000),
        Node(id: 'mid', levelId: 'lvl0', x: 1050, y: 1000),
        Node(id: 'b', levelId: 'lvl0', x: 1100, y: 1000),
      ]);
      final elementRepo = _FakeElementRepository(const [
        Element(
          id: 'e1',
          levelId: 'lvl0',
          type: ElementType.beam,
          startNodeId: 'a',
          endNodeId: 'mid',
          tag: 'B1',
          remarks: null,
          section: 's1',
          material: 'm1',
          width: 0.3,
          height: 0.5,
          thickness: null,
          betaAngle: 0,
        ),
        Element(
          id: 'e2',
          levelId: 'lvl0',
          type: ElementType.beam,
          startNodeId: 'mid',
          endNodeId: 'b',
          tag: 'B1',
          remarks: null,
          section: 's1',
          material: 'm1',
          width: 0.3,
          height: 0.5,
          thickness: null,
          betaAngle: 0,
        ),
      ]);

      final commands = buildDeleteNodeCommands(
        nodesToDelete: [nodeRepo.nodes.firstWhere((node) => node.id == 'mid')],
        elements: elementRepo.elements,
        nodeRepo: nodeRepo,
        elementRepo: elementRepo,
        projectId: 'p1',
        nodes: nodeRepo.nodes,
      );

      await _executeAll(commands);
      expect(nodeRepo.nodes.any((node) => node.id == 'mid'), isFalse);
      expect(elementRepo.elements, hasLength(1));
      expect(elementRepo.elements.single.startNodeId, 'a');
      expect(elementRepo.elements.single.endNodeId, 'b');
    });
  });
}

Future<void> _executeAll(List<UndoCommand> commands) async {
  for (final command in commands) {
    await command.execute();
  }
}

class _FakeNodeRepository implements NodeRepository {
  _FakeNodeRepository(List<Node> seed) : nodes = List<Node>.from(seed);

  final List<Node> nodes;

  @override
  Future<void> create(Node node, String projectId) async {
    nodes.add(node);
  }

  @override
  Future<void> delete(String id, String projectId) async {
    nodes.removeWhere((node) => node.id == id);
  }

  @override
  Future<void> update(Node node, String projectId) async {
    final index = nodes.indexWhere((entry) => entry.id == node.id);
    if (index >= 0) {
      nodes[index] = node;
    }
  }

  @override
  Stream<List<Node>> watchNodes(String projectId, String levelId) {
    return Stream<List<Node>>.value(nodes.where((node) => node.levelId == levelId).toList(growable: false));
  }
}

class _FakeElementRepository implements ElementRepository {
  _FakeElementRepository(List<Element> seed) : elements = List<Element>.from(seed);

  final List<Element> elements;

  @override
  Future<void> create(Element element, String projectId) async {
    elements.add(element);
  }

  @override
  Future<void> delete(String id, String projectId) async {
    elements.removeWhere((element) => element.id == id);
  }

  @override
  Future<void> update(Element element, String projectId) async {
    final index = elements.indexWhere((entry) => entry.id == element.id);
    if (index >= 0) {
      elements[index] = element;
    }
  }

  @override
  Stream<List<Element>> watchElements(String projectId, String levelId) {
    return Stream<List<Element>>.value(elements.where((element) => element.levelId == levelId).toList(growable: false));
  }
}

class _FakeGridRepository implements GridRepository {
  _FakeGridRepository(List<GridLine> seed) : lines = List<GridLine>.from(seed);

  final List<GridLine> lines;

  @override
  Future<void> create(GridLine line, String projectId) async {
    lines.add(line);
  }

  @override
  Future<void> delete(String id, String projectId) async {
    lines.removeWhere((line) => line.id == id);
  }

  @override
  Future<void> update(GridLine line, String projectId) async {
    final index = lines.indexWhere((entry) => entry.id == line.id);
    if (index >= 0) {
      lines[index] = line;
    }
  }

  @override
  Stream<List<GridLine>> watchGridLines(String projectId, String? levelId) {
    return Stream<List<GridLine>>.value(lines);
  }
}
