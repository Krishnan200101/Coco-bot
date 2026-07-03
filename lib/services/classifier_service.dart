import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/prediction_result.dart';

/// Singleton service that runs the TFLite model on-device.
class ClassifierService {
  ClassifierService._();
  static final ClassifierService instance = ClassifierService._();

  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _initialized = false;
  int _inputSize = 224;

  // ── Built-in disease info (same as backend) ────────────────────────────────
  static const Map<String, Map<String, dynamic>> _diseaseInfo = {
    'Black Veevil': {
      'severity': 'High',
      'color': '#8B0000',
      'description':
          'The Rhinoceros Beetle (Black Weevil) bores into the crown of coconut palms, causing V-shaped cuts in fronds and weakening the tree severely.',
      'symptoms': [
        'V-shaped cuts in young fronds',
        'Holes in leaf base',
        'Wilting of central shoot',
        'Dark tunnels in trunk',
      ],
      'treatment': [
        'Apply Naphthalene balls (5–6 per palm) into the crown region',
        'Use Carbaryl 50% WP dust (50g/palm) into leaf axils',
        'Remove and destroy heavily infested palms',
        'Apply Chlorpyrifos 0.05% solution into bore holes',
        'Set up light traps to monitor adult beetles',
      ],
      'prevention': [
        'Keep farm clean — remove dead wood and decaying matter',
        'Apply sand + Sevidol mixture into crown as preventive',
        'Regular inspection every 2–3 months',
      ],
    },
    'Caterpillar': {
      'severity': 'Medium',
      'color': '#795548',
      'description':
          'Caterpillar infestations cause skeletonized fronds by feeding on leaf tissue, reducing photosynthesis and yield.',
      'symptoms': [
        'Skeletonized and dried fronds',
        'Webbing on leaf underside',
        'Brown papery leaves',
        'Visible caterpillars and pupae',
      ],
      'treatment': [
        'Spray Monocrotophos 1.6ml/L or Quinalphos 2ml/L on affected fronds',
        'Apply Bacillus thuringiensis (Bt) biological insecticide',
        'Release Goniozus nephantidis (biological control agent)',
        'Remove and burn heavily infested fronds',
      ],
      'prevention': [
        'Regular monitoring during dry seasons',
        'Maintain field hygiene',
        'Encourage natural predators (birds, parasitoids)',
      ],
    },
    'Red Veevil': {
      'severity': 'Critical',
      'color': '#CC0000',
      'description':
          'The Red Palm Weevil is the most destructive coconut pest — it bores into the stem, causing internal rotting and palm death.',
      'symptoms': [
        'Crown wilting and drooping',
        'Foul smell from trunk',
        'Liquid oozing from stem',
        'Tunnels visible when cut',
      ],
      'treatment': [
        'Trunk injection with Monocrotophos 10ml + water 100ml',
        'Apply Chlorpyrifos 20 EC at 5ml/L into bore holes',
        'Use pheromone traps (Ferrugineol) for mass trapping',
        'Remove and destroy severely infested palms immediately',
      ],
      'prevention': [
        'Apply Chlorpyrifos paste on pruning wounds immediately',
        'Set up pheromone traps (1 per 4 hectares)',
        'Avoid injuring the palm trunk',
      ],
    },
    'White Fly': {
      'severity': 'Low',
      'color': '#B8860B',
      'description':
          'Whiteflies suck sap from leaves, causing yellowing, sooty mould growth, and reduced photosynthesis.',
      'symptoms': [
        'Yellowing and chlorotic leaves',
        'Tiny white insects on leaf underside',
        'Sticky honeydew deposits',
        'Black sooty mould on leaves',
      ],
      'treatment': [
        'Spray Neem oil (5ml/L) on leaf undersides',
        'Apply Imidacloprid 0.3ml/L as a foliar spray',
        'Use Yellow sticky traps to monitor and trap adults',
      ],
      'prevention': [
        'Avoid excess nitrogen fertilizer',
        'Maintain adequate spacing for air circulation',
        'Introduce Encarsia formosa (biological control)',
      ],
    },
    'Good Leaves': {
      'severity': 'None',
      'color': '#2E7D32',
      'description': 'The coconut palm appears healthy with no signs of disease or pest infestation.',
      'symptoms': ['Green and vigorous fronds', 'No visible damage', 'Normal growth pattern'],
      'treatment': ['Continue regular fertilization', 'Maintain proper irrigation', 'Inspect periodically'],
      'prevention': ['Apply NPK fertilizer as recommended', 'Ensure proper drainage', 'Regular crown cleaning'],
    },
    'Others': {
      'severity': 'Low',
      'color': '#607D8B',
      'description': 'The image shows a leaf or object that is not a coconut leaf or does not match any known diseases.',
      'symptoms': ['Unrecognized features', 'Non-coconut shapes', 'Soil, grass, or background objects'],
      'treatment': [
        'Ensure the image contains a clear close-up of a coconut leaf',
        'Try scanning again with better lighting and focus'
      ],
      'prevention': [
        'Maintain crop monitoring',
        'Consult agricultural extension services if symptoms look unusual'
      ],
    },
  };

  /// Initialise interpreter and labels. Safe to call multiple times.
  Future<void> init() async {
    if (_initialized) return;
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/coconut_model.tflite');
      final inputShape = _interpreter!.getInputTensor(0).shape; // [1, H, W, 3]
      _inputSize = inputShape[1];

      final labelData = await rootBundle.loadString('assets/models/labels.txt');
      _labels = labelData.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
      _initialized = true;
    } catch (e) {
      _initialized = false;
      rethrow;
    }
  }

  /// Classify the given image file and return a [PredictionResult].
  Future<PredictionResult> classify(File imageFile) async {
    await init();
    if (_interpreter == null) throw Exception('Classifier not initialised');

    // Load and preprocess image
    final bytes = await imageFile.readAsBytes();
    final rawImage = img.decodeImage(Uint8List.fromList(bytes));
    if (rawImage == null) throw Exception('Could not decode image');

    final resized = img.copyResize(rawImage, width: _inputSize, height: _inputSize);

    // Build input tensor [1, size, size, 3] in range [0, 255] (model has built-in normalization)
    final input = List.generate(
      1,
      (_) => List.generate(
        _inputSize,
        (y) => List.generate(
          _inputSize,
          (x) {
            final pixel = resized.getPixel(x, y);
            return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
          },
        ),
      ),
    );

    // Output [1, numClasses]
    final output = List.generate(1, (_) => List.filled(_labels.length, 0.0));
    _interpreter!.run(input, output);

    final probs = output[0];
    int maxIdx = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[maxIdx]) maxIdx = i;
    }

    String disease = maxIdx < _labels.length ? _labels[maxIdx] : 'Unknown';
    final info = _diseaseInfo[disease] ?? _diseaseInfo['Good Leaves']!;

    // Build per-class probabilities
    final classProbs = {
      for (int i = 0; i < _labels.length; i++) _labels[i]: probs[i] * 100.0,
    };

    // Dynamically detect model activation function (Softmax outputs sum to 1.0)
    final double sum = probs.reduce((a, b) => a + b);
    final bool isSigmoid = (sum - 1.0).abs() > 0.02;

    final double confidence = probs[maxIdx] * 100;
    bool isConfident = true;
    String? message;

    if (isSigmoid) {
      // For sigmoid, each class probability is independent. We check if the best class is above 70% threshold.
      isConfident = probs[maxIdx] >= 0.70;
    } else {
      // For softmax, we enforce the relative margin check
      final sortedProbs = List<double>.from(probs)..sort((a, b) => b.compareTo(a));
      final double secondBest = sortedProbs.length > 1 ? sortedProbs[1] : 0.0;
      isConfident = probs[maxIdx] >= 0.70 && (probs[maxIdx] - secondBest) >= 0.12;
    }

    if (!isConfident) {
      message = "The uploaded image does not closely match the diseases this model was trained on. "
          "Trained classes: ${_labels.join(', ')}. Please upload a clearer image focusing on the affected area or consult your local agricultural extension officer.";
      // If the maximum confidence is extremely low (under 50%), classify as Unrelated Image
      if (probs[maxIdx] < 0.50) {
        disease = "Unrelated Image";
      }
    }

    final isUnrelated = disease == "Unrelated Image";

    return PredictionResult(
      disease: disease,
      confidence: confidence,
      isConfident: isConfident,
      message: message,
      severity: isUnrelated ? 'None' : info['severity'] as String,
      color: isUnrelated ? '#607D8B' : info['color'] as String,
      description: isUnrelated ? 'The uploaded image does not appear to be a leaf.' : info['description'] as String,
      symptoms: isUnrelated ? [] : List<String>.from(info['symptoms'] as List),
      treatment: isUnrelated ? [] : List<String>.from(info['treatment'] as List),
      prevention: isUnrelated ? [] : List<String>.from(info['prevention'] as List),
      classProbabilities: classProbs,
    );
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _initialized = false;
  }
}
