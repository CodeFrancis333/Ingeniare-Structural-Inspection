const Object _inspectionNoChange = Object();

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

  Inspection copyWith({
    String? id,
    String? elementId,
    String? condition,
    String? severity,
    String? notes,
    Object? photoPath = _inspectionNoChange,
  }) {
    return Inspection(
      id: id ?? this.id,
      elementId: elementId ?? this.elementId,
      condition: condition ?? this.condition,
      severity: severity ?? this.severity,
      notes: notes ?? this.notes,
      photoPath: identical(photoPath, _inspectionNoChange) ? this.photoPath : photoPath as String?,
    );
  }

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
