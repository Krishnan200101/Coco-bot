import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/history_service.dart';
import '../services/localization_service.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<HistoryEntry> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    LocalizationService.languageNotifier.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadHistory() async {
    try {
      final history = await HistoryService.getAll();
      if (mounted) {
        setState(() {
          _history = history.reversed.toList();
          _loading = false;
        });
      }
    } catch (e) {
      // Handle any errors silently or log them
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A2E1B),
        title: Text(Strings.clearHistory, style: GoogleFonts.outfit(color: Colors.white)),
        content: Text(
          Strings.clearHistoryConfirmation,
          style: GoogleFonts.outfit(color: const Color(0xFF81C784)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(Strings.cancel, style: GoogleFonts.outfit(color: const Color(0xFF81C784))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(Strings.deleteAllHistory, style: GoogleFonts.outfit(color: const Color(0xFFEF5350))),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HistoryService.clear();
      _loadHistory();
    }
  }

  Color _diseaseColor(String disease) {
    switch (disease) {
      case 'Black Weevil': return const Color(0xFF8B0000);
      case 'Caterpillar':  return const Color(0xFF795548);
      case 'Red Weevil':   return const Color(0xFFB71C1C);
      case 'White Fly':    return const Color(0xFFF57F17);
      default:             return const Color(0xFF2E7D32);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1F10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1F10),
        title: Text(
          Strings.historyTitle,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: Color(0xFF81C784)),
              onPressed: _clearHistory,
              tooltip: Strings.clearAllHistoryTooltip,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50)))
          : _history.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadHistory,
                  color: const Color(0xFF4CAF50),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _history.length,
                    itemBuilder: (_, i) => _HistoryCard(
                      entry: _history[i],
                      color: _diseaseColor(_history[i].result.disease),
                      index: i,
                    ).animate(delay: Duration(milliseconds: i * 60)).fadeIn().slideY(begin: 0.05),
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.history_toggle_off_rounded,
            size: 72,
            color: const Color(0xFF2E7D32).withOpacity(0.4),
          ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          Text(
            Strings.noDetectionsYet,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF81C784),
            ),
          ).animate(delay: 200.ms).fadeIn(),
          const SizedBox(height: 8),
          Text(
            Strings.scanLeafPrompt,
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: const Color(0xFF558B2F),
            ),
          ).animate(delay: 300.ms).fadeIn(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    LocalizationService.languageNotifier.removeListener(_onLanguageChanged);
    super.dispose();
  }
}

class _HistoryCard extends StatelessWidget {
  final HistoryEntry entry;
  final Color color;
  final int index;

  const _HistoryCard({
    required this.entry,
    required this.color,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final imageFile = File(entry.imagePath);
    final formattedDate = DateFormat('MMM d, yyyy • HH:mm').format(entry.date);

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ResultScreen(
              result: entry.result,
              imageFile: imageFile,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2E1B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Image thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(17)),
              child: imageFile.existsSync()
                  ? Image.file(
                      imageFile,
                      width: 90,
                      height: 90,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 90,
                      height: 90,
                      color: color.withOpacity(0.2),
                      child: Icon(Icons.eco_rounded, color: color, size: 36),
                    ),
            ),

            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Strings.diseaseName(entry.result.disease),
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            entry.result.severity,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              color: color.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${entry.result.confidence.toStringAsFixed(1)}%',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: const Color(0xFF81C784),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formattedDate,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: Colors.white38,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right_rounded, color: Color(0xFF4CAF50), size: 22),
            ),
          ],
        ),
      ),
    );
  }
}
