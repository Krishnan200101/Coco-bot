import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization_service.dart';
import 'detection_screen.dart';
import 'chat_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    // Listen to language changes globally to rebuild the app
    LocalizationService.languageNotifier.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    LocalizationService.languageNotifier.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildScreen(int index) {
    // Don't cache settings screen so it always rebuilds when language changes
    final Widget screen = switch (index) {
      0 => _HomeTab(
          onLanguageChanged: () => setState(() {}),
          onNavigate: (i) => setState(() => _selectedIndex = i),
        ),
      1 => const DetectionScreen(),
      2 => const ChatScreen(),
      3 => const HistoryScreen(),
      4 => const SettingsScreen(),
      _ => _HomeTab(onLanguageChanged: () => setState(() {}), onNavigate: (i) => setState(() => _selectedIndex = i)),
    };

    return screen;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1F10),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildScreen(0),
          _buildScreen(1),
          _buildScreen(2),
          _buildScreen(3),
          _buildScreen(4),
        ],
      ),
      bottomNavigationBar: _buildNavBar(),
    );
  }

  Widget _buildNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A2E1B),
        border: Border(
          top: BorderSide(color: const Color(0xFF4CAF50).withOpacity(0.2), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(child: _NavItem(icon: Icons.home_rounded, label: Strings.navHome, index: 0, selected: _selectedIndex, onTap: _onTap)),
              Expanded(child: _NavItem(icon: Icons.camera_alt_rounded, label: Strings.navDetect, index: 1, selected: _selectedIndex, onTap: _onTap)),
              Expanded(child: _NavItem(icon: Icons.chat_bubble_rounded, label: Strings.navChat, index: 2, selected: _selectedIndex, onTap: _onTap)),
              Expanded(child: _NavItem(icon: Icons.history_rounded, label: Strings.navHistory, index: 3, selected: _selectedIndex, onTap: _onTap)),
              Expanded(child: _NavItem(icon: Icons.settings_rounded, label: Strings.settings, index: 4, selected: _selectedIndex, onTap: _onTap)),
            ],
          ),
        ),
      ),
    );
  }

  void _onTap(int index) => setState(() => _selectedIndex = index);
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int selected;
  final void Function(int) onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSelected = index == selected;
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4CAF50).withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? const Color(0xFF69F0AE) : const Color(0xFF558B2F),
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 9,
                color: isSelected ? const Color(0xFF69F0AE) : const Color(0xFF558B2F),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Language Button ─────────────────────────────────────────────────────────
class _LanguageButton extends StatelessWidget {
  final VoidCallback onChanged;

  const _LanguageButton({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showLanguageMenu(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF4CAF50).withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF4CAF50).withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language, size: 16, color: Color(0xFF69F0AE)),
            const SizedBox(height: 2),
            Text(
              LocalizationService.currentLanguage.code.toUpperCase(),
              style: GoogleFonts.outfit(
                fontSize: 8,
                color: const Color(0xFF69F0AE),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A2E1B),
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Strings.selectLanguage,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF69F0AE),
              ),
            ),
            const SizedBox(height: 16),
            ...[AppLanguage.english, AppLanguage.sinhala, AppLanguage.tamil].map((lang) {
              final isSelected = LocalizationService.currentLanguage == lang;
              return GestureDetector(
                onTap: () async {
                  await LocalizationService.setLanguage(lang);
                  if (context.mounted) {
                    Navigator.pop(context);
                    onChanged();
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF4CAF50).withOpacity(0.3) : const Color(0xFF1B3A1C),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF4CAF50) : const Color(0xFF4CAF50).withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        lang.name,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          color: isSelected ? const Color(0xFF69F0AE) : const Color(0xFF81C784),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                      if (isSelected) const Icon(Icons.check_circle, color: Color(0xFF69F0AE)),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ─── Home Tab ────────────────────────────────────────────────────────────────
class _HomeTab extends StatelessWidget {
  final VoidCallback onLanguageChanged;
  final void Function(int) onNavigate;

  const _HomeTab({required this.onLanguageChanged, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          backgroundColor: const Color(0xFF0F1F10),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1B5E20), Color(0xFF0F1F10)],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4CAF50).withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(Icons.eco_rounded, color: Color(0xFF69F0AE), size: 24),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        Strings.appTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.outfit(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        Strings.homeSubtitle,
                                        maxLines: 3,
                                        softWrap: true,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.outfit(
                                          fontSize: 11,
                                          color: const Color(0xFF81C784),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 50,
                            child: _LanguageButton(onChanged: onLanguageChanged),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.circle, color: Color(0xFF69F0AE), size: 8),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                Strings.modelReadyStatus,
                                maxLines: 2,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: const Color(0xFF69F0AE),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                Strings.homeQuestion,
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.1),

              const SizedBox(height: 16),

              _QuickActionCard(
                icon: Icons.camera_alt_rounded,
                title: Strings.scanLeaf,
                subtitle: Strings.scanLeafSubtitle,
                gradient: const [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                glowColor: const Color(0xFF4CAF50),
                onTap: () => onNavigate(1),
              ).animate(delay: 300.ms).fadeIn().slideY(begin: 0.1),

              const SizedBox(height: 12),

              _QuickActionCard(
                icon: Icons.chat_bubble_rounded,
                title: Strings.askCocoBot,
                subtitle: Strings.askCocoBotSubtitle,
                gradient: const [Color(0xFF1565C0), Color(0xFF0D47A1)],
                glowColor: const Color(0xFF42A5F5),
                onTap: () => onNavigate(2),
              ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.1),

              const SizedBox(height: 12),

              _QuickActionCard(
                icon: Icons.history_rounded,
                title: Strings.viewHistory,
                subtitle: Strings.viewHistorySubtitle,
                gradient: const [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                glowColor: const Color(0xFFCE93D8),
                onTap: () => onNavigate(3),
              ).animate(delay: 500.ms).fadeIn().slideY(begin: 0.1),

              const SizedBox(height: 24),

              Text(
                Strings.diseaseClasses,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ).animate(delay: 600.ms).fadeIn(),

              const SizedBox(height: 12),

              _DiseaseChipRow().animate(delay: 700.ms).fadeIn(),

              const SizedBox(height: 24),

              _InfoCard().animate(delay: 800.ms).fadeIn(),

              const SizedBox(height: 20),
            ]),
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final Color glowColor;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.glowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: glowColor.withOpacity(0.25),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 5,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.white.withOpacity(0.6), size: 16),
          ],
        ),
      ),
    );
  }
}

class _DiseaseChipRow extends StatelessWidget {
  final List<Map<String, dynamic>> diseases = const [
    {'name': 'Black Weevil', 'color': Color(0xFF8B0000)},
    {'name': 'Caterpillar',  'color': Color(0xFF795548)},
    {'name': 'Red Weevil',   'color': Color(0xFFB71C1C)},
    {'name': 'White Fly',    'color': Color(0xFFF57F17)},
    {'name': 'Healthy',      'color': Color(0xFF2E7D32)},
    {'name': 'Others',       'color': Color(0xFF607D8B)},
  ];

  const _DiseaseChipRow();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: diseases.map((d) {
        final color = d['color'] as Color;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Text(
            Strings.diseaseName(d['name'] as String),
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: color.withOpacity(0.9),
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2E1B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFF69F0AE), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              Strings.infoCardText,
              maxLines: 4,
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
    );
  }
}
