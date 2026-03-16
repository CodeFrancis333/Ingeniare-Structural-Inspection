import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/tool_mode.dart';

final toolModeProvider = StateProvider<ToolMode>((ref) => ToolMode.select);
