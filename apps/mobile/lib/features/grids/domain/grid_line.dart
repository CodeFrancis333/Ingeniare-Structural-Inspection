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
}
