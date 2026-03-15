import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/level_store.dart';
import '../domain/level.dart';

final levelsProvider = StateNotifierProvider.family<LevelStore, List<Level>, String>((ref, projectId) {
  return LevelStore(seed: <Level>[
    const Level(id: 'lvl-0', name: 'Ground', elevation: 0.0, sortOrder: 0),
  ]);
});
