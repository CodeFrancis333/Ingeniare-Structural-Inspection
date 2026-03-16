import 'dart:async';

import '../domain/material.dart';
import 'material_repository.dart';

class InMemoryMaterialRepository implements MaterialRepository {
  final List<_Row> _rows = <_Row>[];
  final StreamController<List<Material>> _controller = StreamController.broadcast();

  @override
  Stream<List<Material>> watchMaterials(String projectId) async* {
    yield _rows.where((r) => r.projectId == projectId).map((r) => r.material).toList(growable: false);
    yield* _controller.stream.map((items) {
      return items.where((m) => _rows.any((r) => r.projectId == projectId && r.material.id == m.id)).toList();
    });
  }

  @override
  Future<void> create(Material material, String projectId) async {
    _rows.add(_Row(projectId: projectId, material: material));
    _controller.add(_rows.map((r) => r.material).toList(growable: false));
  }
}

class _Row {
  _Row({required this.projectId, required this.material});

  final String projectId;
  final Material material;
}
