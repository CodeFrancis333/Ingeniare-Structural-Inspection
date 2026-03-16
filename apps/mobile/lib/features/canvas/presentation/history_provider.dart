import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/undo/undo_command.dart';

final historyProvider = Provider<HistoryController>((ref) {
  return HistoryController();
});
