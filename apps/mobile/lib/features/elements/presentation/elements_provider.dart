import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/element.dart';

class ElementQuery {
  final String projectId;
  final String levelId;

  const ElementQuery({required this.projectId, required this.levelId});
}

final elementsProvider = StreamProvider.family<List<Element>, ElementQuery>((ref, query) {
  return ref.watch(elementRepositoryProvider).watchElements(query.projectId, query.levelId);
});
