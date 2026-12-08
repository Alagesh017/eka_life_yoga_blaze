import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../yoga/pose_detection/camera_pose_frame.dart';
import '../settings/pose_model_from_performance.dart';
import 'pose_inference_frame.dart';
import 'pose_landmark.dart';

/// Async MediaPipe pipeline (worker thread + event stream). Same pattern as the
/// reference [mediapipe_lbaze] app for lower UI lag.
class PoseLandmarkerService {
  static const MethodChannel _method = MethodChannel('com.dce.educer/pose');
  static const EventChannel _events = EventChannel('com.dce.educer/pose/events');

  Stream<PoseLandmarkFrame> get landmarkFrames =>
      _events.receiveBroadcastStream().map(PoseLandmark.decodeFrame);

  Stream<List<PoseLandmark>> get landmarks =>
      landmarkFrames.map((f) => f.landmarks);

  bool _frameBusy = false;
  String? _loadedAsset;

  Future<bool> requestCameraPermission() async =>
      (await _method.invokeMethod<bool>('requestCameraPermission')) ?? false;

  Future<void> initialize([PoseModelSelection? selection]) async {
    final model = selection ?? PoseModelSelection.current();
    if (_loadedAsset == model.assetPath) return;

    final path = await _materialize(model.assetPath);
    debugPrint(
      'PoseLandmarkerService: initialize asset=${model.assetPath} '
      'useGpu=${model.useGpu} materializedPath=$path',
    );
    await _method.invokeMethod('initialize', {
      'modelPath': path,
      'useGpu': model.useGpu,
    });
    _loadedAsset = model.assetPath;
  }

  Future<String> _materialize(String asset) async {
    final data = await rootBundle.load(asset);
    final dir = await getApplicationDocumentsDirectory();
    final name = asset.split('/').last;
    final file = File('${dir.path}/$name');
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    await file.writeAsBytes(bytes, flush: true);
    final exists = await file.exists();
    final length = exists ? await file.length() : 0;
    debugPrint(
      'PoseLandmarkerService: materialized asset=$asset bytes=${bytes.length} '
      'path=${file.path} exists=$exists length=$length',
    );
    return file.path;
  }

  Future<void> start() => _method.invokeMethod('start');
  Future<void> stop() => _method.invokeMethod('stop');
  Future<void> dispose() async {
    await _method.invokeMethod('dispose');
    _loadedAsset = null;
  }

  /// Submit a [CameraPoseFrame] from [CameraView] without blocking on detection.
  void processCameraPoseFrame(
    CameraPoseFrame frame, {
    required CameraLensDirection lensDirection,
  }) {
    if (_frameBusy) return;

    final width = frame.width;
    final height = frame.height;
    final rotation = frame.rotationDegrees;
    final planes = frame.planes;
    final format = frame.format;
    if (width == null ||
        height == null ||
        rotation == null ||
        planes == null ||
        planes.isEmpty ||
        format == null) {
      return;
    }

    _frameBusy = true;
    final timestampMs = DateTime.now().millisecondsSinceEpoch;
    PoseInferenceFrameRegistry.register(
      PoseFrameMetadata(
        timestampMs: timestampMs,
        bufferWidth: width,
        bufferHeight: height,
        rotationDegrees: rotation,
        lensDirection: lensDirection,
      ),
    );
    final args = <String, dynamic>{
      'width': width,
      'height': height,
      'rotation': rotation,
      'timestampMs': timestampMs,
    };

    if (format == 'bgra8888' && planes.length == 1) {
      args['format'] = 'bgra';
      args['bgra'] = planes.first['bytes'];
    } else if (planes.length >= 3) {
      args['format'] = 'yuv420';
      args['y'] = planes[0]['bytes'];
      args['u'] = planes[1]['bytes'];
      args['v'] = planes[2]['bytes'];
      args['yRowStride'] = planes[0]['yRowStride'] ?? width;
      args['uRowStride'] = planes[1]['uRowStride'] ?? width ~/ 2;
      args['vRowStride'] = planes[2]['vRowStride'] ?? width ~/ 2;
      args['yPixelStride'] = planes[0]['yPixelStride'] ?? 1;
      args['uPixelStride'] = planes[1]['uPixelStride'] ?? 1;
      args['vPixelStride'] = planes[2]['vPixelStride'] ?? 1;
    } else {
      _frameBusy = false;
      return;
    }

    _method.invokeMethod('processCameraFrame', args).whenComplete(() {
      _frameBusy = false;
    });
  }

  /// Camera plane memory is only valid for the duration of the frame callback.
  static Uint8List _copyBytes(Uint8List source) => Uint8List.fromList(source);

  void processCameraFrame(
    CameraImage image, {
    required int rotation,
    required bool isBgra,
    required CameraLensDirection lensDirection,
  }) {
    if (_frameBusy) return;
    _frameBusy = true;

    final timestampMs = DateTime.now().millisecondsSinceEpoch;
    PoseInferenceFrameRegistry.register(
      PoseFrameMetadata(
        timestampMs: timestampMs,
        bufferWidth: image.width,
        bufferHeight: image.height,
        rotationDegrees: rotation,
        lensDirection: lensDirection,
      ),
    );

    final args = <String, dynamic>{
      'width': image.width,
      'height': image.height,
      'rotation': rotation,
      'timestampMs': timestampMs,
    };

    if (isBgra && image.planes.length == 1) {
      args['format'] = 'bgra';
      args['bgra'] = _copyBytes(image.planes[0].bytes);
    } else if (image.planes.length >= 3) {
      args['format'] = 'yuv420';
      args['y'] = _copyBytes(image.planes[0].bytes);
      args['u'] = _copyBytes(image.planes[1].bytes);
      args['v'] = _copyBytes(image.planes[2].bytes);
      args['yRowStride'] = image.planes[0].bytesPerRow;
      args['uRowStride'] = image.planes[1].bytesPerRow;
      args['vRowStride'] = image.planes[2].bytesPerRow;
      args['yPixelStride'] = image.planes[0].bytesPerPixel ?? 1;
      args['uPixelStride'] = image.planes[1].bytesPerPixel ?? 1;
      args['vPixelStride'] = image.planes[2].bytesPerPixel ?? 1;
    } else {
      _frameBusy = false;
      return;
    }

    _method.invokeMethod('processCameraFrame', args).whenComplete(() {
      _frameBusy = false;
    });
  }

  static ImageFormatGroup get preferredImageFormat =>
      Platform.isAndroid ? ImageFormatGroup.yuv420 : ImageFormatGroup.bgra8888;
}