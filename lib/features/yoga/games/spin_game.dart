// ignore_for_file: library_private_types_in_public_api

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/core/api_end_points/uri_constants.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import '../../../app/core/http_client_interface/request_from_uri.dart';
import 'package:get/get.dart';
import '../../../styles/themes/app_colors.dart';
import '../../yoga_practice/yoga/yoga_practice_screen.dart';
import '../../../widgets/app_loader/app_loading_overlay.dart';
import '../widgets/yoga_loader_scenario.dart';

class SpinYogaGamePage extends StatelessWidget {
  SpinYogaGamePage({super.key});

  final _SpinYogaGameController c = Get.put(_SpinYogaGameController());

  void _showYogaDialog(BuildContext context, Map<String, String> selectedYoga) {
    final imageUrl = selectedYoga['image']!;
    final metValue = double.tryParse(selectedYoga['met_value'] ?? '3.0') ?? 3.0;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Yoga Result',
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (context, animation, _, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
          child: AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: AppColors.white,
            contentPadding: EdgeInsets.zero,
            content: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [
                    AppColors.teal50,
                    AppColors.white,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryColor, AppColors.teal600],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          color: AppColors.white,
                          size: 40,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          selectedYoga['title']!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.1),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.network(
                              imageUrl,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 200,
                                color: AppColors.grey200,
                                child: const Icon(Icons.broken_image,
                                    size: 60, color: AppColors.grey400),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              Get.to(
                                YogaPracticeScreen(
                                  title: selectedYoga['title']!,
                                  imgPath: imageUrl,
                                  metValue: metValue,
                                  allYogaNames:
                                      c.spinYogaList.map((e) => e['title']!).toList(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryColor,
                              foregroundColor: AppColors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              elevation: 4,
                              shadowColor:
                                  AppColors.primaryColor.withValues(alpha: 0.4),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.self_improvement, size: 22),
                                const SizedBox(width: 8),
                                Text(
                                  "Start Practice",
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: Text('Spin the Wheel',
            style: GoogleFonts.poppins(
                color: AppColors.white, fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primaryColor,
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryColor, AppColors.teal600],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
      ),
      body: c.spinYogaList.isEmpty
          ? AppFullScreenLoader(
              message: YogaLoaderScenario.spinPoses.headline,
              statusLines: YogaLoaderScenario.spinPoses.statusLines,
            )
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.teal50.withValues(alpha: 0.3),
                    AppColors.white,
                    AppColors.teal50.withValues(alpha: 0.2),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryColor, AppColors.teal600],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color:
                                AppColors.primaryColor.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.self_improvement,
                              color: AppColors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Discover Your Pose",
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  "Spin to find today's yoga challenge",
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color:
                                        AppColors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Positioned(
                            top: 10,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryColor
                                        .withValues(alpha: 0.3),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.arrow_drop_down,
                                  size: 80, color: AppColors.primaryColor),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                                top: 60, right: 16, left: 16, bottom: 16),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.black.withValues(alpha: 0.15),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: FortuneWheel(
                                selected: c.selected.stream,
                                animateFirst: false,
                                rotationCount: 10,
                                indicators: const [],
                                items: [
                                  for (int i = 0; i < c.spinYogaList.length; i++)
                                    FortuneItem(
                                      style: FortuneItemStyle(
                                        borderColor: AppColors.white,
                                        borderWidth: 3,
                                        color: i.isEven
                                            ? AppColors.teal100
                                            : AppColors.teal200,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12.0, vertical: 12.0),
                                        child: Text(
                                          c.spinYogaList[i]['title']!,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: AppColors.teal900,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                    )
                                ],
                                onAnimationEnd: () {
                                  _showYogaDialog(
                                      context, c.spinYogaList[c.selectedIndex.value]);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            c.generateSpinOptions();
                            Future.delayed(const Duration(milliseconds: 100),
                                () {
                              c.spinWheel();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            textStyle: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            elevation: 8,
                            shadowColor:
                                AppColors.primaryColor.withValues(alpha: 0.5),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.casino, size: 26),
                              const SizedBox(width: 12),
                              Text(
                                "SPIN THE WHEEL",
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    ));
  }
}

class _SpinYogaGameController extends GetxController {
  final StreamController<int> selected = StreamController<int>();
  final RxList<Map<String, String>> fullYogaList = <Map<String, String>>[].obs;
  final RxList<Map<String, String>> spinYogaList = <Map<String, String>>[].obs;
  final RxInt selectedIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchYogaData();
  }

  @override
  void onClose() {
    selected.close();
    super.onClose();
  }

  Future<void> fetchYogaData() async {
    try {
      final data = await resolveApiClient().get(
        const RequestObject(
          uri: URIConstants.yogaMain,
          timeout: Duration(seconds: 10),
        ),
      );
      if (data is! Map) return;
      final List<dynamic> items = data['data'];
      fullYogaList.assignAll(
        items
            .map((item) => {
                  "title": item["title"].toString(),
                  "image":
                      "https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/${item["imagePath"]}",
                  "met_value": item["met_value"].toString(),
                })
            .cast<Map<String, String>>()
            .toList(),
      );
      generateSpinOptions();
    } catch (e) {
      debugPrint('Error fetching yoga data: $e');
    }
  }

  void generateSpinOptions() {
    if (fullYogaList.length < 5) {
      spinYogaList.assignAll(fullYogaList);
    } else {
      final temp = List<Map<String, String>>.from(fullYogaList)..shuffle();
      spinYogaList.assignAll(temp.sublist(0, 5));
    }
  }

  void spinWheel() {
    if (spinYogaList.isEmpty) return;
    selectedIndex.value = Random().nextInt(spinYogaList.length);
    selected.add(selectedIndex.value);
  }
}
