import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/level.dart';

class LevelStore extends StateNotifier<List<Level>> {
  LevelStore({List<Level>? seed}) : super(List<Level>.from(seed ?? const []));

  void add(Level level) {
    final next = List<Level>.from(state)..add(level);
    next.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    state = next;
  }
}
