import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga/pose_detection/pose_image_rotation.dart';
import 'package:eka_life_yoga/features/yoga_blaze/coordinate/coordinate_pipeline_parity.dart';
import 'package:eka_life_yoga/features/yoga_blaze/coordinate/pose_overlay_coordinate_mapper.dart';
import 'package:eka_life_yoga/features/yoga_blaze/yoga/yoga_angle_input.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_inference_frame.dart';

import 'coordinate_fixtures.dart';

void main() {
  final landmarks = CoordinateFixtures.symmetricBody();
  const canvas = CoordinateFixtures.canvas;
  const buffer = CoordinateFixtures.buffer;

  group('Blaze vs legacy translator parity', () {
    void expectParity({
      required CameraLensDirection lens,
      required int rotationDeg,
    }) {
      final meta = CoordinateFixtures.metadata(
        lens: lens,
        rotationDegrees: rotationDeg,
      );
      final oriented = meta.orientedPixelSize;
      final rotation = PoseImageRotationDegrees.fromDegrees(rotationDeg);
      final xb = List<int>.filled(33, 0);
      final yb = List<int>.filled(33, 0);
      final xl = List<int>.filled(33, 0);
      final yl = List<int>.filled(33, 0);

      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: oriented,
        canvasSize: canvas,
        rotation: rotation,
        lens: lens,
        xOut: xb,
        yOut: yb,
        visibilityThreshold: 0,
      );
      CoordinatePipelineParity.fillLegacyTranslatorAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: oriented,
        canvasSize: canvas,
        rotation: rotation,
        lens: lens,
        xOut: xl,
        yOut: yl,
        visibilityThreshold: 0,
      );

      expect(xb, xl, reason: 'lens=$lens rot=$rotationDeg');
      expect(yb, yl, reason: 'lens=$lens rot=$rotationDeg');
    }

    test('portrait back 0°', () {
      expectParity(lens: CameraLensDirection.back, rotationDeg: 0);
    });

    test('portrait front 0°', () {
      expectParity(lens: CameraLensDirection.front, rotationDeg: 0);
    });

    test('portrait back 90°', () {
      expectParity(lens: CameraLensDirection.back, rotationDeg: 90);
    });

    test('portrait front 90°', () {
      expectParity(lens: CameraLensDirection.front, rotationDeg: 90);
    });

    test('portrait back 270°', () {
      expectParity(lens: CameraLensDirection.back, rotationDeg: 270);
    });

    test('landscape-oriented buffer 90° swaps dimensions', () {
      final meta = CoordinateFixtures.metadata(
        lens: CameraLensDirection.back,
        rotationDegrees: 90,
      );
      expect(meta.orientedPixelSize.width, buffer.height);
      expect(meta.orientedPixelSize.height, buffer.width);
    });
  });

  group('Golden screen axes (non-iOS / Android desktop test host)', () {
    test('back camera left shoulder is left of right on canvas', () {
      final meta = CoordinateFixtures.metadata(lens: CameraLensDirection.back);
      final input = YogaAngleInput.fromMediaPipeWithMlKitMapping(
        landmarks: landmarks,
        frame: meta,
        canvasSize: canvas,
        visibilityThreshold: 0,
      );
      final x = List<int>.filled(33, 0);
      final y = List<int>.filled(33, 0);
      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: meta.orientedPixelSize,
        canvasSize: canvas,
        rotation: meta.rotation,
        lens: meta.lensDirection,
        xOut: x,
        yOut: y,
        visibilityThreshold: 0,
      );
      expect(x[11], lessThan(x[12]));
      expect(input.hipKneeAnkleLeft, greaterThan(0));
      expect(input.hipKneeAnkleRight, greaterThan(0));
    });

    test('front camera mirrors horizontal axis', () {
      final back = CoordinateFixtures.metadata(lens: CameraLensDirection.back);
      final front = CoordinateFixtures.metadata(lens: CameraLensDirection.front);
      final xBack = List<int>.filled(33, 0);
      final xFront = List<int>.filled(33, 0);
      final y = List<int>.filled(33, 0);
      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: back.orientedPixelSize,
        canvasSize: canvas,
        rotation: back.rotation,
        lens: CameraLensDirection.back,
        xOut: xBack,
        yOut: y,
        visibilityThreshold: 0,
      );
      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: front.orientedPixelSize,
        canvasSize: canvas,
        rotation: front.rotation,
        lens: CameraLensDirection.front,
        xOut: xFront,
        yOut: y,
        visibilityThreshold: 0,
      );
      expect(xFront[11], greaterThan(xFront[12]));
      expect(xBack[11] + xFront[11], closeTo(canvas.width.toInt(), 2));
    });

    test('back golden translate for left shoulder', () {
      final meta = CoordinateFixtures.metadata(lens: CameraLensDirection.back);
      final x = List<int>.filled(33, 0);
      final y = List<int>.filled(33, 0);
      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: meta.orientedPixelSize,
        canvasSize: canvas,
        rotation: meta.rotation,
        lens: meta.lensDirection,
        xOut: x,
        yOut: y,
        visibilityThreshold: 0,
      );
      // norm (0.35, 0.32) on 1280×720 → px 448, 230.4
      expect(x[11], 126);
      expect(y[11], closeTo(161, 1));
    });

    test('rotation 90 uses swapped scale divisors', () {
      if (Platform.isIOS) return;
      final meta = CoordinateFixtures.metadata(
        lens: CameraLensDirection.back,
        rotationDegrees: 90,
      );
      final x = List<int>.filled(33, 0);
      final y = List<int>.filled(33, 0);
      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: meta.orientedPixelSize,
        canvasSize: canvas,
        rotation: meta.rotation,
        lens: meta.lensDirection,
        xOut: x,
        yOut: y,
        visibilityThreshold: 0,
      );
      expect(x[11], closeTo(126, 1));
      expect(y[11], closeTo(161, 1));
    });
  });

  group('Overlay mapper', () {
    test('mirror flips horizontal canvas position', () {
      const size = Size(480, 640);
      const aspect = 480 / 640;
      final plain = PoseOverlayCoordinateMapper.normalizedToCanvas(
        normalizedX: 0.25,
        normalizedY: 0.5,
        canvasSize: size,
        imageAspect: aspect,
      );
      final mirrored = PoseOverlayCoordinateMapper.normalizedToCanvas(
        normalizedX: 0.25,
        normalizedY: 0.5,
        canvasSize: size,
        imageAspect: aspect,
        mirrorHorizontal: true,
      );
      expect(mirrored.dx, closeTo(size.width - plain.dx, 0.01));
      expect(mirrored.dy, plain.dy);
    });

    test('center landmark stays fixed under mirror', () {
      const size = Size(400, 400);
      final c = PoseOverlayCoordinateMapper.normalizedToCanvas(
        normalizedX: 0.5,
        normalizedY: 0.5,
        canvasSize: size,
        imageAspect: 1,
        mirrorHorizontal: true,
      );
      expect(c.dx, closeTo(200, 0.01));
    });
  });

  group('Angle consistency across lens transforms', () {
    test('symmetric body front vs back yields equal angles', () {
      final back = YogaAngleInput.fromMediaPipeWithMlKitMapping(
        landmarks: landmarks,
        frame: CoordinateFixtures.metadata(lens: CameraLensDirection.back),
        canvasSize: canvas,
        visibilityThreshold: 0,
      );
      final front = YogaAngleInput.fromMediaPipeWithMlKitMapping(
        landmarks: landmarks,
        frame: CoordinateFixtures.metadata(lens: CameraLensDirection.front),
        canvasSize: canvas,
        visibilityThreshold: 0,
      );
      void expectAngle(int a, int b) => expect((a - b).abs(), lessThan(2));
      expectAngle(back.hipKneeAnkleLeft, front.hipKneeAnkleLeft);
      expectAngle(back.hipKneeAnkleRight, front.hipKneeAnkleRight);
      expectAngle(back.shoulderElbowWristLeft, front.shoulderElbowWristLeft);
      expectAngle(back.shoulderElbowWristRight, front.shoulderElbowWristRight);
      expectAngle(back.shoulderHipShoulder, front.shoulderHipShoulder);
    });
  });

  group('Regression guards', () {
    test('inverted mirror breaks front shoulder ordering', () {
      final x = List<int>.filled(33, 0);
      final y = List<int>.filled(33, 0);
      final meta = CoordinateFixtures.metadata(lens: CameraLensDirection.front);
      CoordinatePipelineParity.fillBlazeAxes(
        landmarks: landmarks,
        bufferSize: buffer,
        orientedSize: meta.orientedPixelSize,
        canvasSize: canvas,
        rotation: meta.rotation,
        lens: CameraLensDirection.back,
        xOut: x,
        yOut: y,
        visibilityThreshold: 0,
      );
      expect(x[11], lessThan(x[12]));
    });
  });
}