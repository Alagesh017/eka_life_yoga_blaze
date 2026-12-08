// ignore_for_file: use_super_parameters, library_private_types_in_public_api

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';

class MemoryMatchGame extends StatelessWidget {
  MemoryMatchGame({Key? key}) : super(key: key);

  final _MemoryMatchController c = Get.put(_MemoryMatchController());

  void _showWinDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('🎉 Great Job!'),
        content: Text(
          'You completed the game in ${c.moves.value} moves and ${c.elapsedSeconds.value} seconds.',
          style: GoogleFonts.orbitron(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              c.startGame();
            },
            child: const Text('Play Again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.pop();
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final double gridSize = screenSize.width * 0.9;

    return Obx(
      () => Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(
          title: Text(
            '🧠 Memory Match',
            style: GoogleFonts.pressStart2p(
              fontSize: 10,
              color: AppColors.white,
            ),
          ),
          centerTitle: true,
          backgroundColor: AppColors.black60,
          iconTheme: const IconThemeData(color: AppColors.white),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              c.stopTimer();
              context.pop();
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: c.startGame,
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Close Game',
              onPressed: () {
                c.stopTimer();
                context.pop();
              },
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 12),
              Text(
                'Moves: ${c.moves.value}   |   Time: ${c.elapsedSeconds.value} s',
                style: GoogleFonts.orbitron(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.teal200,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: gridSize,
                height: gridSize,
                child: GridView.count(
                  crossAxisCount: c.gridSize,
                  children: c.cards
                      .map((card) => GestureDetector(
                            onTap: () => c.onCardTap(
                              card,
                              onWin: () => _showWinDialog(context),
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(scale: anim, child: child),
                              child: card.isRevealed || card.isMatched
                                  ? Container(
                                      key: ValueKey(card.imagePath),
                                      margin: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: AppColors.black60,
                                            blurRadius: 6,
                                            offset: Offset(2, 2),
                                          ),
                                        ],
                                        image: DecorationImage(
                                          image: AssetImage(card.imagePath),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      key: ValueKey(card.id),
                                      margin: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        color: AppColors.buyGoatColor,
                                        boxShadow: const [
                                          BoxShadow(
                                            color: AppColors.black60,
                                            blurRadius: 6,
                                            offset: Offset(2, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Center(
                                        child: Icon(Icons.help_outline,
                                            color: AppColors.white, size: 32),
                                      ),
                                    ),
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryMatchController extends GetxController {
  final int gridSize = 4;
  final RxList<_CardModel> cards = <_CardModel>[].obs;
  final RxInt moves = 0.obs;
  final RxInt matches = 0.obs;
  final RxInt elapsedSeconds = 0.obs;
  final RxBool canTap = true.obs;

  _CardModel? firstSelected;
  _CardModel? secondSelected;
  Timer? _gameTimer;

  final List<String> poseImages = [
    'assets/pose1.png',
    'assets/pose2.png',
    'assets/pose3.png',
    'assets/pose4.png',
    'assets/pose5.png',
    'assets/pose6.png',
    'assets/pose7.png',
    'assets/pose8.png',
  ];

  @override
  void onInit() {
    super.onInit();
    startGame();
  }

  @override
  void onClose() {
    _gameTimer?.cancel();
    super.onClose();
  }

  void stopTimer() => _gameTimer?.cancel();

  void startGame() {
    moves.value = 0;
    matches.value = 0;
    elapsedSeconds.value = 0;
    firstSelected = null;
    secondSelected = null;
    canTap.value = true;

    final images = [...poseImages, ...poseImages]..shuffle();
    cards.assignAll(
      List.generate(
        images.length,
        (index) => _CardModel(id: index, imagePath: images[index]),
      ),
    );
    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsedSeconds.value++;
    });
  }

  void onCardTap(_CardModel card, {VoidCallback? onWin}) {
    if (!canTap.value || card.isRevealed || card.isMatched) return;

    card.isRevealed = true;
    cards.refresh();
    if (firstSelected == null) {
      firstSelected = card;
      return;
    }
    if (secondSelected != null) return;

    secondSelected = card;
    canTap.value = false;
    moves.value++;

    Future.delayed(const Duration(milliseconds: 800), () {
      if (firstSelected == null || secondSelected == null) return;
      if (firstSelected!.imagePath == secondSelected!.imagePath) {
        firstSelected!.isMatched = true;
        secondSelected!.isMatched = true;
        matches.value++;

        if (matches.value == poseImages.length) {
          _gameTimer?.cancel();
          onWin?.call();
        }
      } else {
        firstSelected!.isRevealed = false;
        secondSelected!.isRevealed = false;
      }
      firstSelected = null;
      secondSelected = null;
      canTap.value = true;
      cards.refresh();
    });
  }
}

class _CardModel {
  final int id;
  final String imagePath;
  bool isRevealed = false;
  bool isMatched = false;

  _CardModel({
    required this.id,
    required this.imagePath,
  });
}
