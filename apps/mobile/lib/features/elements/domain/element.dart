enum ElementType { beam }

class Element {
  final String id;
  final String levelId;
  final ElementType type;
  final String startNodeId;
  final String endNodeId;
  final String? tag;
  final String? remarks;
  final String? section;
  final String? material;

  const Element({
    required this.id,
    required this.levelId,
    required this.type,
    required this.startNodeId,
    required this.endNodeId,
    required this.tag,
    required this.remarks,
    required this.section,
    required this.material,
  });

  Element copyWith({
    String? tag,
    String? remarks,
    String? section,
    String? material,
  }) {
    return Element(
      id: id,
      levelId: levelId,
      type: type,
      startNodeId: startNodeId,
      endNodeId: endNodeId,
      tag: tag ?? this.tag,
      remarks: remarks ?? this.remarks,
      section: section ?? this.section,
      material: material ?? this.material,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'level_id': levelId,
      'type': type.name,
      'start_node_id': startNodeId,
      'end_node_id': endNodeId,
      'tag': tag,
      'remarks': remarks,
      'section': section,
      'material': material,
    };
  }
}
