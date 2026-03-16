enum GridAxisType { horizontal, vertical }

class GridLine {
  final String id;
  final GridAxisType axisType;
  final String label;
  final double position;
  final String? levelId;

  const GridLine({
    required this.id,
    required this.axisType,
    required this.label,
    required this.position,
    required this.levelId,
  });

  GridLine copyWith({
    GridAxisType? axisType,
    String? label,
    double? position,
    String? levelId,
  }) {
    return GridLine(
      id: id,
      axisType: axisType ?? this.axisType,
      label: label ?? this.label,
      position: position ?? this.position,
      levelId: levelId ?? this.levelId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'axis_type': axisType.name,
      'label': label,
      'position': position,
      'level_id': levelId,
    };
  }
}
