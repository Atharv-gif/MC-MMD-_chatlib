class ChiefComplaint {
  final String id;
  final String name;
  final String description;
  String duration = '';
  String severity = '';
  String frequency = '';

  ChiefComplaint({
    required this.id,
    required this.name,
    this.description = '',
    this.duration = '',
    this.severity = '',
    this.frequency = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'duration': duration,
      'severity': severity,
      'frequency': frequency,
    };
  }

  factory ChiefComplaint.fromJson(Map<String, dynamic> json) {
    return ChiefComplaint(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      duration: json['duration'] ?? '',
      severity: json['severity'] ?? '',
      frequency: json['frequency'] ?? '',
    );
  }
} 