import 'package:flutter_riverpod/flutter_riverpod.dart';

class SelectionState {
  final String? nodeId;
  final String? elementId;

  const SelectionState({this.nodeId, this.elementId});

  const SelectionState.none() : nodeId = null, elementId = null;

  bool get isEmpty => nodeId == null && elementId == null;
}

class SelectionController extends StateNotifier<SelectionState> {
  SelectionController() : super(const SelectionState.none());

  void selectNode(String id) {
    state = SelectionState(nodeId: id, elementId: null);
  }

  void selectElement(String id) {
    state = SelectionState(nodeId: null, elementId: id);
  }

  void clear() {
    state = const SelectionState.none();
  }
}

final selectionProvider = StateNotifierProvider<SelectionController, SelectionState>((ref) {
  return SelectionController();
});
