class Inspection {
  final String id;
  final String elementId;
  final String condition;
  final String severity;
  final String notes;
  final String? photoPath;

  const Inspection({
    required this.id,
    required this.elementId,
    required this.condition,
    required this.severity,
    required this.notes,
    required this.photoPath,
  });
}
