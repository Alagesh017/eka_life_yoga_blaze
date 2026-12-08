// ignore_for_file: deprecated_member_use
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'yoga_share_card.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../widgets/yoga_loader_scenario.dart';
import '../../widgets/yoga_elegant_loader.dart';

/// Call this from the share button. Opens a bottom sheet with a live
/// preview of the post design and Share / Download actions.
///
/// Pass `gender` straight from
/// `Globals.sharedPreferences.getString('gender')` ("Male"/"Female")
/// so the card shows the matching animated mascot.
Future<void> showYogaShareSheet(
  BuildContext context, {
  required String dateLabel,
  required String calories,
  required String sessions,
  required String duration,
  required List<PoseAccuracy> topPoses,
  String userName = 'My',
  String? gender,
}) async {
  final repaintKey = GlobalKey();

  await showAppModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BottomSheetSafeBody(
      child: _ShareSheetContent(
      repaintKey: repaintKey,
      dateLabel: dateLabel,
      calories: calories,
      sessions: sessions,
      duration: duration,
      topPoses: topPoses,
      userName: userName,
      gender: gender,
    ),
    ),
  );
}

class _ShareSheetContent extends StatefulWidget {
  final GlobalKey repaintKey;
  final String dateLabel, calories, sessions, duration, userName;
  final String? gender;
  final List<PoseAccuracy> topPoses;

  const _ShareSheetContent({
    required this.repaintKey,
    required this.dateLabel,
    required this.calories,
    required this.sessions,
    required this.duration,
    required this.topPoses,
    required this.userName,
    this.gender,
  });

  @override
  State<_ShareSheetContent> createState() => _ShareSheetContentState();
}

class _ShareSheetContentState extends State<_ShareSheetContent> {
  bool _preparing = false;
  File? _cachedFile;

  /// Renders the off-screen RepaintBoundary at high resolution and
  /// writes it to a temp PNG. Cached so tapping Share/Download twice
  /// doesn't re-render every time.
  Future<File?> _capture() async {
    if (_cachedFile != null) return _cachedFile;
    setState(() => _preparing = true);
    try {
      final boundary = widget.repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/yoga_progress_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);
      _cachedFile = file;
      return file;
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  /// Opens the native OS share sheet with the captured image
  /// pre-attached. iOS/Android populate that sheet with whichever
  /// social apps are installed, so picking WhatsApp/Instagram/etc.
  /// there is what actually "redirects" into the app. There's no
  /// supported Flutter API to skip straight to one app with an image
  /// attached without writing native platform code.
  Future<void> _shareTo(String platformLabel) async {
    final file = await _capture();
    if (file == null || !mounted) return;
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Check out my yoga progress! 🧘‍♀️ #YogaJourney',
      subject: 'My Yoga Progress',
    );
  }

  /// Saves the captured image to the app's documents directory and
  /// shows a success/failure snackbar.
  Future<void> _download() async {
    final file = await _capture();
    if (file == null || !mounted) return;

    try {
      final dir = await getApplicationDocumentsDirectory();
      final savePath =
          '${dir.path}/yoga_progress_${DateTime.now().millisecondsSinceEpoch}.png';
      await file.copy(savePath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Text('Image saved to Documents!', style: GoogleFonts.poppins()),
              ],
            ),
            backgroundColor: AppColors.greenBright,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save image.', style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.96,
      minChildSize: 0.55,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 30,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.tealStart.withOpacity(0.5),
                      AppColors.greenBright.withOpacity(0.5),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 20, color: AppColors.primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    'Share Your Progress',
                    style: GoogleFonts.poppins(
                        fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'A ready-to-post card, styled just for you',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.grey600,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          color: AppColors.grey100,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.18),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: AspectRatio(
                            aspectRatio: 1080 / 1350,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: 1080,
                                height: 1350,
                                child: YogaShareCard(
                                  repaintKey: widget.repaintKey,
                                  dateLabel: widget.dateLabel,
                                  calories: widget.calories,
                                  sessions: widget.sessions,
                                  duration: widget.duration,
                                  topPoses: widget.topPoses,
                                  userName: widget.userName,
                                  gender: widget.gender,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                child: _preparing
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: YogaLoaderPanel(
                          scenario: YogaLoaderScenario.preparingShare,
                          orbSize: 88,
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              label: 'Share',
                              icon: Icons.ios_share_rounded,
                              gradient: const [
                                AppColors.tealStart,
                                AppColors.primaryColor,
                              ],
                              onTap: () => _shareTo('Share'),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _ActionButton(
                              label: 'Download',
                              icon: Icons.download_rounded,
                              gradient: const [
                                AppColors.primaryColor,
                                AppColors.greenBright,
                              ],
                              onTap: _download,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradient),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: gradient.last.withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.white, size: 20),
              const SizedBox(width: 10),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}