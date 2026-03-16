import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../levels/presentation/active_level_provider.dart';
import '../domain/grid_line.dart';

final gridLinesProvider = StreamProvider.family<List<GridLine>, String>((ref, projectId) {
  final activeLevelId = ref.watch(activeLevelIdProvider(projectId));
  return ref.watch(gridRepositoryProvider).watchGridLines(projectId, activeLevelId);
});
