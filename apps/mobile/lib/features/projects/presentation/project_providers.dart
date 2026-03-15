import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/project.dart';

final projectByIdProvider = Provider.family<AsyncValue<Project?>, String>((ref, id) {
  final projectsAsync = ref.watch(projectsProvider);
  return projectsAsync.whenData((projects) {
    for (final project in projects) {
      if (project.id == id) return project;
    }
    return null;
  });
});
