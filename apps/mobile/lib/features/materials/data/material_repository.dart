import '../domain/material.dart';

abstract class MaterialRepository {
  Stream<List<Material>> watchMaterials(String projectId);
  Future<void> create(Material material, String projectId);
}
