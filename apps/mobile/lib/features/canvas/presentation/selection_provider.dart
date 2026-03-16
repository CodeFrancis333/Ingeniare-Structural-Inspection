import 'package:flutter_riverpod/flutter_riverpod.dart';

class SelectionState {
  final Set<String> nodeIds;
  final Set<String> elementIds;

  const SelectionState({required this.nodeIds, required this.elementIds});

  const SelectionState.none() : nodeIds = const <String>{}, elementIds = const <String>{};

  bool get isEmpty => nodeIds.isEmpty && elementIds.isEmpty;
  bool get hasSingleNode => nodeIds.length == 1 && elementIds.isEmpty;
  bool get hasSingleElement => elementIds.length == 1 && nodeIds.isEmpty;
  String? get singleNodeId => hasSingleNode ? nodeIds.first : null;
  String? get singleElementId => hasSingleElement ? elementIds.first : null;
}

class SelectionController extends StateNotifier<SelectionState> {
  SelectionController() : super(const SelectionState.none());

  void selectNode(String id) {
    state = SelectionState(nodeIds: {id}, elementIds: const <String>{});
  }

  void selectElement(String id) {
    state = SelectionState(nodeIds: const <String>{}, elementIds: {id});
  }

  void toggleElement(String id) {
    final next = Set<String>.from(state.elementIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = SelectionState(nodeIds: const <String>{}, elementIds: next);
  }

  void clear() {
    state = const SelectionState.none();
  }
}

final selectionProvider = StateNotifierProvider<SelectionController, SelectionState>((ref) {
  return SelectionController();
});
