import 'package:flutter_riverpod/flutter_riverpod.dart';

class SelectionState {
  final Set<String> nodeIds;
  final Set<String> elementIds;

  const SelectionState({required this.nodeIds, required this.elementIds});

  const SelectionState.none() : nodeIds = const <String>{}, elementIds = const <String>{};

  bool get isEmpty => nodeIds.isEmpty && elementIds.isEmpty;
  bool get hasSingleNode => nodeIds.length == 1 && elementIds.isEmpty;
  bool get hasSingleElement => elementIds.length == 1 && nodeIds.isEmpty;
  bool get hasMultipleNodes => nodeIds.length > 1 && elementIds.isEmpty;
  String? get singleNodeId => hasSingleNode ? nodeIds.first : null;
  String? get singleElementId => hasSingleElement ? elementIds.first : null;
}

class SelectionController extends StateNotifier<SelectionState> {
  SelectionController() : super(const SelectionState.none());

  void selectNode(String id) {
    state = SelectionState(nodeIds: {id}, elementIds: const <String>{});
  }

  void selectNodeOnly(String id) => selectNode(id);

  void toggleNode(String id) {
    final next = Set<String>.from(state.nodeIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = SelectionState(nodeIds: next, elementIds: const <String>{});
  }

  void toggleNodePreserve(String id) {
    final next = Set<String>.from(state.nodeIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = SelectionState(nodeIds: next, elementIds: state.elementIds);
  }

  void selectElement(String id) {
    state = SelectionState(nodeIds: const <String>{}, elementIds: {id});
  }

  void selectElementOnly(String id) => selectElement(id);

  void toggleElement(String id) {
    final next = Set<String>.from(state.elementIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = SelectionState(nodeIds: const <String>{}, elementIds: next);
  }

  void toggleElementPreserve(String id) {
    final next = Set<String>.from(state.elementIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = SelectionState(nodeIds: state.nodeIds, elementIds: next);
  }

  void replace({
    Set<String>? nodeIds,
    Set<String>? elementIds,
  }) {
    state = SelectionState(
      nodeIds: nodeIds ?? const <String>{},
      elementIds: elementIds ?? const <String>{},
    );
  }

  void add({
    Set<String>? nodeIds,
    Set<String>? elementIds,
  }) {
    state = SelectionState(
      nodeIds: {...state.nodeIds, ...?nodeIds},
      elementIds: {...state.elementIds, ...?elementIds},
    );
  }

  void clear() {
    state = const SelectionState.none();
  }
}

final selectionProvider = StateNotifierProvider<SelectionController, SelectionState>((ref) {
  return SelectionController();
});

final additiveSelectionProvider = StateProvider<bool>((ref) => false);
