import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../elements/domain/element.dart' as model;

class DrawMemberDraft {
  const DrawMemberDraft({
    required this.memberType,
    required this.sectionId,
    required this.betaAngle,
    required this.startNodeId,
    required this.endNodeId,
  });

  const DrawMemberDraft.initial()
      : memberType = model.ElementType.beam,
        sectionId = null,
        betaAngle = null,
        startNodeId = null,
        endNodeId = null;

  final model.ElementType memberType;
  final String? sectionId;
  final double? betaAngle;
  final String? startNodeId;
  final String? endNodeId;

  bool get hasNodePair => startNodeId != null && endNodeId != null;

  DrawMemberDraft copyWith({
    model.ElementType? memberType,
    Object? sectionId = _drawMemberNoChange,
    Object? betaAngle = _drawMemberNoChange,
    Object? startNodeId = _drawMemberNoChange,
    Object? endNodeId = _drawMemberNoChange,
  }) {
    return DrawMemberDraft(
      memberType: memberType ?? this.memberType,
      sectionId: identical(sectionId, _drawMemberNoChange) ? this.sectionId : sectionId as String?,
      betaAngle: identical(betaAngle, _drawMemberNoChange) ? this.betaAngle : betaAngle as double?,
      startNodeId: identical(startNodeId, _drawMemberNoChange) ? this.startNodeId : startNodeId as String?,
      endNodeId: identical(endNodeId, _drawMemberNoChange) ? this.endNodeId : endNodeId as String?,
    );
  }
}

const Object _drawMemberNoChange = Object();

class DrawMemberDraftController extends StateNotifier<DrawMemberDraft> {
  DrawMemberDraftController() : super(const DrawMemberDraft.initial());

  void setMemberType(model.ElementType type) {
    state = state.copyWith(memberType: type, sectionId: null);
  }

  void setSection(String? sectionId) {
    state = state.copyWith(sectionId: sectionId);
  }

  void setBetaAngle(double? betaAngle) {
    state = state.copyWith(betaAngle: betaAngle);
  }

  void setNodePair({String? startNodeId, String? endNodeId}) {
    state = state.copyWith(startNodeId: startNodeId, endNodeId: endNodeId);
  }

  void pickNode(String nodeId) {
    if (state.startNodeId == null || (state.startNodeId != null && state.endNodeId != null)) {
      state = state.copyWith(startNodeId: nodeId, endNodeId: null);
      return;
    }
    if (state.startNodeId == nodeId) {
      state = state.copyWith(startNodeId: null, endNodeId: null);
      return;
    }
    state = state.copyWith(endNodeId: nodeId);
  }

  void clearNodes() {
    state = state.copyWith(startNodeId: null, endNodeId: null);
  }

  void reset() {
    state = const DrawMemberDraft.initial();
  }
}

final drawMemberDraftProvider =
    StateNotifierProvider<DrawMemberDraftController, DrawMemberDraft>((ref) {
  return DrawMemberDraftController();
});
