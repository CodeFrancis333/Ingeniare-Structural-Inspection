import 'package:flutter_riverpod/flutter_riverpod.dart';

final activeLevelIdProvider = StateProvider.family<String?, String>((ref, projectId) => null);
