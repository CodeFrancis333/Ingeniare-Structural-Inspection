import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/view_mode.dart';

final viewModeProvider = StateProvider<ViewMode>((ref) => ViewMode.plan2d);
