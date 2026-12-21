import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../widgets/custom_appbar.dart';
import '../widgets/meditation_technique_grid_card.dart';
import '../model/meditation_technique_entry.dart';

class MeditationProgramTechniquesPage extends StatelessWidget {
  const MeditationProgramTechniquesPage({
    super.key,
    required this.programTitle,
    required this.entries,
    required this.isUnlocked,
    required this.onEntryTap,
  });

  final String programTitle;
  final List<MeditationTechniqueEntry> entries;
  final bool Function(MeditationTechniqueEntry entry) isUnlocked;
  final void Function(MeditationTechniqueEntry entry) onEntryTap;

  @override
  Widget build(BuildContext context) {
    final rowCount = (entries.length / 2).ceil();
    const aspectRatio = 0.78;
    final gridH = rowCount * ((MediaQuery.sizeOf(context).width - 52) / 2 / aspectRatio) +
        (rowCount - 1) * 12;

    return Scaffold(
      backgroundColor: HomeScreenTheme.pageBackground(context),
      appBar: CustomAppBar(
        imagePath: 'assets/app_logo.png',
        showBrandTitle: false,
        showBackButton: true,
        title: programTitle,
        showMenu: false,
        showHomeButton: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            'Choose a session',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: HomeScreenTheme.mutedText(context),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: gridH,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: aspectRatio,
              ),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final e = entries[index];
                return MeditationTechniqueGridCard(
                  title: e.title,
                  subtitle: e.subtitle,
                  thumbnailPath: e.thumbnailPath,
                  accentColor: e.color,
                  isUnlocked: isUnlocked(e),
                  onTap: () => onEntryTap(e),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}