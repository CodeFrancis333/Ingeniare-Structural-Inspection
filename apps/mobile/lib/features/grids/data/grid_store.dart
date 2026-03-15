import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/grid_line.dart';

class GridStore extends StateNotifier<List<GridLine>> {
  GridStore({List<GridLine>? seed}) : super(List<GridLine>.from(seed ?? const []));

  void add(GridLine line) {
    final next = List<GridLine>.from(state)..add(line);
    state = next;
  }
}
