import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/prediction_result.dart';
import '../services/history_service.dart';
import '../services/localization_service.dart';
import 'chat_screen.dart';

class ResultScreen extends StatefulWidget {
  final PredictionResult result;
  final File imageFile;

  const ResultScreen({
    super.key,
    required this.result,
    required this.imageFile,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _saveToHistory();
    LocalizationService.languageNotifier.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _saveToHistory() async {
    await HistoryService.save(widget.result, widget.imageFile.path);
    if (mounted) setState(() => _saved = true);
  }

  Color get _diseaseColor {
    switch (widget.result.disease) {
      case 'Black Weevil':
      case 'Black Veevil': return const Color(0xFF8B0000);
      case 'Caterpillar':  return const Color(0xFF795548);
      case 'Red Weevil':
      case 'Red Veevil':   return const Color(0xFFB71C1C);
      case 'White Fly':    return const Color(0xFFF57F17);
      case 'Others':       return const Color(0xFF607D8B);
      default:             return const Color(0xFF2E7D32);
    }
  }

  String get _severityEmoji {
    switch (widget.result.severity) {
      case 'Critical': return '🚨';
      case 'High':     return '⚠️';
      case 'Medium':   return '🟡';
      case 'Low':      return '🟢';
      default:         return '✅';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1F10),
      body: CustomScrollView(
        slivers: [
          _buildSliverHeader(),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (!widget.result.isConfident) _buildLowConfidenceBanner(),
                _buildResultCard(),
                const SizedBox(height: 16),
                _buildConfidenceBar(),
                const SizedBox(height: 16),
                _buildSymptomsCard(),
                const SizedBox(height: 16),
                _buildTreatmentCard(),
                const SizedBox(height: 16),
                _buildPreventionCard(),
                const SizedBox(height: 24),
                _buildActionButtons(context),
                const SizedBox(height: 30),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverHeader() {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: const Color(0xFF0F1F10),
      iconTheme: const IconThemeData(color: Colors.white),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(widget.imageFile, fit: BoxFit.cover),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.2),
                    const Color(0xFF0F1F10),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _diseaseColor.withOpacity(0.3),
            _diseaseColor.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _diseaseColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _diseaseColor.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _diseaseColor.withOpacity(0.6)),
                ),
                child: Text(
                  '$_severityEmoji ${widget.result.severity}',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              if (_saved)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 12, color: Color(0xFF69F0AE)),
                      const SizedBox(width: 4),
                      Text('Saved', style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF69F0AE))),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Detected Disease',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            Strings.diseaseName(widget.result.disease),
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.result.description,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.white70,
              height: 1.5,
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.1);
  }

  Widget _buildConfidenceBar() {
    final confidence = widget.result.confidence / 100;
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Confidence Score',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF81C784),
                ),
              ),
              Text(
                '${widget.result.confidence.toStringAsFixed(1)}%',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: confidence),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOut,
            builder: (_, value, __) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 12,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(
                  confidence > 0.85
                      ? const Color(0xFF4CAF50)
                      : confidence > 0.6
                          ? const Color(0xFFFFA726)
                          : const Color(0xFFEF5350),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Per-class probabilities sorted descending
          ...(() {
            final sortedEntries = widget.result.classProbabilities.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            return sortedEntries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        e.key,
                        style: GoogleFonts.outfit(fontSize: 11, color: Colors.white54),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: e.value / 100),
                        duration: const Duration(milliseconds: 800),
                        builder: (_, v, __) => ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: v,
                            minHeight: 6,
                            backgroundColor: Colors.white10,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              e.key == widget.result.disease
                                  ? _diseaseColor
                                  : Colors.white24,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${e.value.toStringAsFixed(1)}%',
                      style: GoogleFonts.outfit(fontSize: 11, color: Colors.white54),
                    ),
                  ],
                ),
              );
            });
          }()),
        ],
      ),
    ).animate(delay: 200.ms).fadeIn();
  }

  Widget _buildLowConfidenceBanner() {
    final text = widget.result.message ??
      'The uploaded image does not closely match the diseases this model was trained on. Trained classes: ${Strings.diseaseName('Black Weevil')}, ${Strings.diseaseName('Caterpillar')}, ${Strings.diseaseName('Red Weevil')}, ${Strings.diseaseName('White Fly')}.';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF422F1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFA726).withOpacity(0.6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.report_problem_rounded, color: Color(0xFFFFA726)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildSymptomsCard() {
    return _InfoSection(
      title: Strings.symptoms,
      icon: Icons.warning_amber_rounded,
      iconColor: const Color(0xFFFFA726),
      items: widget.result.symptoms,
      delay: 300,
    );
  }

  Widget _buildTreatmentCard() {
    return _InfoSection(
      title: Strings.recommendedTreatment,
      icon: Icons.medical_services_rounded,
      iconColor: const Color(0xFF42A5F5),
      items: widget.result.treatment,
      delay: 400,
    );
  }

  Widget _buildPreventionCard() {
    return _InfoSection(
      title: Strings.preventionTips,
      icon: Icons.shield_rounded,
      iconColor: const Color(0xFF69F0AE),
      items: widget.result.prevention,
      delay: 500,
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(initialDisease: widget.result.disease),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_rounded),
            label: Text(
              Strings.askCocoBotHelp,
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.camera_alt_rounded, color: Color(0xFF81C784)),
            label: Text(
              Strings.scanAnotherLeaf,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: const Color(0xFF81C784),
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF4CAF50), width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
      ],
    ).animate(delay: 600.ms).fadeIn().slideY(begin: 0.1);
  }

  @override
  void dispose() {
    LocalizationService.languageNotifier.removeListener(_onLanguageChanged);
    super.dispose();
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<String> items;
  final int delay;

  const _InfoSection({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.items,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: iconColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: Colors.white70,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    ).animate(delay: Duration(milliseconds: delay)).fadeIn().slideY(begin: 0.05);
  }
}
