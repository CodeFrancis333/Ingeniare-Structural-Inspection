import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../elements/domain/element.dart';

final elementFilterProvider = StateProvider<Set<ElementType>>(
  (ref) => {
    ElementType.beam,
    ElementType.column,
    ElementType.wall,
    ElementType.brace,
    ElementType.footing,
  },
);
