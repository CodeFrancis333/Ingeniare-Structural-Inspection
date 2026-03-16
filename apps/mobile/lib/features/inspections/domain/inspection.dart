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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'element_id': elementId,
      'condition': condition,
      'severity': severity,
      'notes': notes,
      'photo_path': photoPath,
    };
  }
}
