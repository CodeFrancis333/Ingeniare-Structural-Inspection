import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/grid_store.dart';
import '../domain/grid_line.dart';

final gridLinesProvider = StateNotifierProvider.family<GridStore, List<GridLine>, String>((ref, projectId) {
  return GridStore(seed: <GridLine>[
    const GridLine(id: 'g1', axisType: GridAxisType.horizontal, label: 'A', position: 0.0),
    const GridLine(id: 'g2', axisType: GridAxisType.vertical, label: '1', position: 0.0),
  ]);
});
