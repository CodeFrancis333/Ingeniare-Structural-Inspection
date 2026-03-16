import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/section.dart';

final sectionsProvider = StreamProvider.family<List<Section>, String>((ref, projectId) {
  return ref.watch(sectionRepositoryProvider).watchSections(projectId);
});
