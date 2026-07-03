class PredictionResult {
  final String disease;
  final double confidence;
  final bool isConfident;
  final String severity;
  final String description;
  final List<String> symptoms;
  final List<String> treatment;
  final List<String> prevention;
  final Map<String, double> classProbabilities;
  final String color;
  final String? message;

  const PredictionResult({
    required this.disease,
    required this.confidence,
    this.isConfident = true,
    required this.severity,
    required this.description,
    required this.symptoms,
    required this.treatment,
    required this.prevention,
    required this.classProbabilities,
    this.color = '#4CAF50',
    this.message,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    return PredictionResult(
      disease: json['disease'] as String? ?? 'Unknown',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      isConfident: (json['is_confident'] as bool?) ?? true,
      severity: json['severity'] as String? ?? 'Unknown',
      description: json['description'] as String? ?? '',
      symptoms: List<String>.from(json['symptoms'] as List? ?? []),
      treatment: List<String>.from(json['treatment'] as List? ?? []),
      prevention: List<String>.from(json['prevention'] as List? ?? []),
      classProbabilities: Map<String, double>.from(
        (json['class_probabilities'] as Map?)?.map(
              (k, v) => MapEntry(k as String, (v as num).toDouble()),
            ) ??
            {},
      ),
      color: json['color'] as String? ?? '#4CAF50',
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'disease': disease,
        'confidence': confidence,
      'is_confident': isConfident,
        'severity': severity,
        'description': description,
        'symptoms': symptoms,
        'treatment': treatment,
        'prevention': prevention,
        'class_probabilities': classProbabilities,
        'color': color,
      'message': message,
      };
}
