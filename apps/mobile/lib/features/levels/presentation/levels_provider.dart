import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/level.dart';

final levelsProvider = StreamProvider.family<List<Level>, String>((ref, projectId) {
  return ref.watch(levelRepositoryProvider).watchLevels(projectId);
});
