import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/localization_service.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/classifier_service.dart';
import '../services/api_service.dart';
import '../models/prediction_result.dart';
import 'result_screen.dart';

class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen>
    with SingleTickerProviderStateMixin {
  File? _selectedImage;
  bool _isAnalysing = false;
  String _statusMessage = '';
  final ImagePicker _picker = ImagePicker();
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    LocalizationService.languageNotifier.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LocalizationService.languageNotifier.removeListener(_onLanguageChanged);
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      // Request required permissions first
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          _showError('Camera permission denied');
          return;
        }
      } else {
        // Gallery access: try photos (Android 13+) and storage (older Android)
        if (Platform.isAndroid) {
          final statuses = await [Permission.photos, Permission.storage].request();
          final photosGranted = statuses[Permission.photos]?.isGranted ?? false;
          final storageGranted = statuses[Permission.storage]?.isGranted ?? false;
          if (!photosGranted && !storageGranted) {
            _showError('Storage permission denied');
            return;
          }
        } else {
          final status = await Permission.photos.request();
          if (!status.isGranted) {
            _showError('Photos permission denied');
            return;
          }
        }
      }

      final file = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file != null && mounted) {
        setState(() {
          _selectedImage = File(file.path);
          _statusMessage = '';
        });
      }
    } catch (e) {
      if (mounted) {
        _showError('Could not access ${source == ImageSource.camera ? "camera" : "gallery"}: $e');
      }
    }
  }

  Future<void> _analyseImage() async {
    if (_selectedImage == null) return;
    setState(() {
      _isAnalysing = true;
      _statusMessage = Strings.analyzing;
    });

    try {
      PredictionResult? result;

      // Check if server is available first to leverage server-side Gemini validation & advanced features
      bool isServerActive = false;
      try {
        isServerActive = await ApiService.isServerAvailable();
      } catch (_) {
        isServerActive = false;
      }

      if (isServerActive) {
        try {
          setState(() => _statusMessage = 'Connecting to server...');
          result = await ApiService.predict(_selectedImage!);
          setState(() => _statusMessage = 'Server detection complete');
        } catch (e) {
          // If server fails during prediction, fallback to on-device TFLite
          setState(() => _statusMessage = 'Server prediction failed. Running on-device model...');
          result = await ClassifierService.instance.classify(_selectedImage!);
          setState(() => _statusMessage = 'On-device detection complete');
        }
      } else {
        // Run on-device directly if backend server is offline
        try {
          setState(() => _statusMessage = 'Running on-device model...');
          result = await ClassifierService.instance.classify(_selectedImage!);
          setState(() => _statusMessage = 'On-device detection complete');
        } catch (e) {
          // If both fail, raise exception to outer block
          rethrow;
        }
      }

      if (mounted && result != null) {
        await Future.delayed(const Duration(milliseconds: 500));
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => ResultScreen(
              result: result!,
              imageFile: _selectedImage!,
            ),
            transitionDuration: const Duration(milliseconds: 400),
            transitionsBuilder: (_, anim, __, child) => SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: anim, curve: Curves.easeInOut)),
              child: child,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) _showError('Analysis failed: $e');
    } finally {
      if (mounted) setState(() => _isAnalysing = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.outfit()),
        backgroundColor: const Color(0xFFB71C1C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1F10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1F10),
        title: Text(
          Strings.detectionTitle,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_selectedImage != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF81C784)),
              onPressed: () => setState(() {
                _selectedImage = null;
                _statusMessage = '';
              }),
              tooltip: 'Clear image',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Image preview / placeholder
            _buildImageArea(),

            const SizedBox(height: 24),

            // Source buttons
            Row(
              children: [
                Expanded(
                  child: _SourceButton(
                    icon: Icons.camera_alt_rounded,
                    label: Strings.takePhoto,
                    onTap: _isAnalysing ? null : () => _pickImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceButton(
                    icon: Icons.photo_library_rounded,
                    label: Strings.chooseFromGallery,
                    onTap: _isAnalysing ? null : () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 20),

            // Analyse button
            if (_selectedImage != null)
              _buildAnalyseButton().animate().fadeIn().slideY(begin: 0.2),

            if (_statusMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  _statusMessage,
                  style: GoogleFonts.outfit(
                    color: const Color(0xFF81C784),
                    fontSize: 14,
                  ),
                ).animate(onPlay: (c) => c.repeat()).shimmer(
                  duration: 1500.ms,
                  color: const Color(0xFF69F0AE),
                ),
              ),

            const SizedBox(height: 24),

            _buildTipsCard().animate(delay: 400.ms).fadeIn(),
          ],
        ),
      ),
    );
  }

  Widget _buildImageArea() {
    return Container(
      width: double.infinity,
      height: 300,
      decoration: BoxDecoration(
        color: const Color(0xFF1A2E1B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _selectedImage != null
              ? const Color(0xFF4CAF50).withOpacity(0.6)
              : const Color(0xFF4CAF50).withOpacity(0.2),
          width: 2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: _selectedImage != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(_selectedImage!, fit: BoxFit.cover),
                  if (_isAnalysing)
                    Container(
                      color: Colors.black.withOpacity(0.6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (_, __) => Container(
                              width: 80 + _pulseController.value * 20,
                              height: 80 + _pulseController.value * 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF69F0AE).withOpacity(
                                    0.5 + _pulseController.value * 0.5,
                                  ),
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.search_rounded,
                                color: Color(0xFF69F0AE),
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Analysing...',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              )
                  : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, __) => Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 64,
                      color: Color.lerp(
                        const Color(0xFF4CAF50).withOpacity(0.4),
                        const Color(0xFF4CAF50).withOpacity(0.8),
                        _pulseController.value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    Strings.selectLeafImage,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF81C784),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Strings.selectLeafSubtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: const Color(0xFF558B2F),
                    ),
                  ),
                ],
              ),
      ),
    ).animate().fadeIn();
  }

  Widget _buildAnalyseButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isAnalysing ? null : _analyseImage,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4CAF50),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF4CAF50).withOpacity(0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: _isAnalysing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.biotech_rounded, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Analyse Leaf',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2E1B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFF69F0AE), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  Strings.tipsTitle,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF69F0AE),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...Strings.tipsList.map((tip) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, size: 14, color: Color(0xFF4CAF50)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tip,
                        maxLines: 3,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: const Color(0xFF81C784),
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _SourceButton({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A2E1B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF69F0AE), size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF81C784),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
