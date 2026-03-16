import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/inspection.dart';

class InspectionQuery {
  final String projectId;
  final String elementId;

  const InspectionQuery({required this.projectId, required this.elementId});
}

final inspectionsProvider = StreamProvider.family<List<Inspection>, InspectionQuery>((ref, query) {
  return ref.watch(inspectionRepositoryProvider).watchInspections(query.projectId, query.elementId);
});
