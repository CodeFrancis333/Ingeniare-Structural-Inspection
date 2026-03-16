import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/material.dart';

final materialsProvider = StreamProvider.family<List<Material>, String>((ref, projectId) {
  return ref.watch(materialRepositoryProvider).watchMaterials(projectId);
});
