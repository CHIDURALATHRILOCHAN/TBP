import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'results_screen.dart';

class CameraRecordingScreen extends StatefulWidget {
  final String testType;
  const CameraRecordingScreen({super.key, required this.testType});

  @override
  State<CameraRecordingScreen> createState() => _CameraRecordingScreenState();
}

class _CameraRecordingScreenState extends State<CameraRecordingScreen> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isRecording = false;
  int _counter = 0;
  String _feedback = "Position yourself: Head to Toe visible";

  // ── 45-second countdown ────────────────────────────────────────────────────
  // Duration varies per test type:
  //   Sit-up: 45s | Vertical Jump: 30s | Shuttle Run: 60s
  int get _testDuration {
    final t = widget.testType.toLowerCase();
    if (t.contains('jump'))   return 30;
    if (t.contains('shuttle') || t.contains('run')) return 60;
    return 45; // sit-up default
  }

  int _remainingSeconds = 45;
  Timer? _countdownTimer;

  // ── Rep / Lap / Jump counting state ──────────────────────────────────
  bool _isUp = false;              // sit-up: in up position
  DateTime? _lastRepTime;          // cooldown between counts
  double? _baselineHipY;           // vertical jump: standing hip Y
  bool _inAir = false;             // vertical jump: currently airborne
  double? _lastHipX;               // shuttle: previous hip X
  bool _movingRight = false;       // shuttle: direction tracking
  bool _directionSet = false;      // shuttle: initial direction established

  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      model: PoseDetectionModel.accurate,
    ),
  );
  bool _isBusy = false;
  List<Pose> _poses = [];
  bool _isDown = false;
  Size? _imageSize;
  InputImageRotation _imageRotation = InputImageRotation.rotation90deg;
  int _skeletonRotationOffset = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera({CameraDescription? specificCamera}) async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    // Use specific camera if provided (for flipping), otherwise favor Front
    final targetCamera = specificCamera ?? cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      targetCamera,
      ResolutionPreset.medium, // Medium is better for real-time mobile tracking
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      _controller!.startImageStream(_processImage);
      if (mounted) {
        setState(() => _isCameraInitialized = true);
      }
    } catch (e) {
      debugPrint("Camera Error: $e");
    }
  }

  Future<void> _toggleCamera() async {
    final cameras = await availableCameras();
    if (cameras.length < 2) return;

    final currentLens = _controller!.description.lensDirection;
    final nextLens = currentLens == CameraLensDirection.front 
        ? CameraLensDirection.back 
        : CameraLensDirection.front;

    final nextCamera = cameras.firstWhere((cam) => cam.lensDirection == nextLens);
    
    await _controller?.stopImageStream();
    await _controller?.dispose();
    
    _initializeCamera(specificCamera: nextCamera);
  }

  void _rotateSkeleton() {
    setState(() {
      _skeletonRotationOffset = (_skeletonRotationOffset + 90) % 360;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Symmetry Check: $_skeletonRotationOffset°'), duration: const Duration(milliseconds: 500)),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _controller?.stopImageStream();
    _controller?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  // ── Start 45-second countdown ──────────────────────────────────────────────
  void _startCountdown() {
    _remainingSeconds = _testDuration;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      setState(() => _remainingSeconds--);
      if (_remainingSeconds <= 0) {
        timer.cancel();
        _finishTest();
      }
    });
  }

  // ── Auto-finish when timer ends ────────────────────────────────────────────
  void _finishTest() {
    if (!_isRecording) return;
    _countdownTimer?.cancel();
    setState(() => _isRecording = false);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsScreen(
            testType: widget.testType,
            score: _counter.toDouble(),
          ),
        ),
      );
    }
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isBusy) return;
    _isBusy = true;

    try {
      final inputImage = _processCameraImage(image);
      if (inputImage == null) return;

      final poses = await _poseDetector.processImage(inputImage);
      
      if (mounted) {
        final rotation = InputImageRotationValue.fromRawValue(
          _controller!.description.sensorOrientation,
        ) ?? InputImageRotation.rotation90deg;

        if (poses.isNotEmpty) {
          final t = widget.testType.toLowerCase();
          if (t.contains('jump')) {
            _analyzeVerticalJump(poses.first);
          } else if (t.contains('shuttle') || t.contains('run')) {
            _analyzeShuttleRun(poses.first);
          } else {
            _analyzeSitupPose(poses.first); // default: sit-up
          }
        } else {
          // No person detected at all
          if (_isRecording) {
            setState(() {
              _feedback = "⚠️ Body lost! Step back & stand straight";
            });
          } else {
            setState(() {
              _feedback = "Stand 2-3 metres away, full body visible";
            });
          }
        }

        setState(() {
          _poses = poses;
          _imageSize = Size(image.width.toDouble(), image.height.toDouble());
          _imageRotation = rotation;
        });
      }
    } catch (e) {
      debugPrint("Error processing image: $e");
    } finally {
      _isBusy = false;
    }
  }

  void _analyzeSitupPose(Pose pose) {
    // ── Check landmark visibility ───────────────────────────────────────
    final leftShoulder  = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftHip       = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee      = pose.landmarks[PoseLandmarkType.leftKnee];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightHip      = pose.landmarks[PoseLandmarkType.rightHip];
    final rightKnee     = pose.landmarks[PoseLandmarkType.rightKnee];
    final nose          = pose.landmarks[PoseLandmarkType.nose];
    final leftAnkle     = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle    = pose.landmarks[PoseLandmarkType.rightAnkle];

    final bool headVisible  = nose != null && nose.likelihood > 0.4;
    final bool upperVisible = (leftShoulder != null && leftShoulder.likelihood > 0.4) ||
                              (rightShoulder != null && rightShoulder.likelihood > 0.4);
    final bool hipVisible   = (leftHip != null && leftHip.likelihood > 0.4) ||
                              (rightHip != null && rightHip.likelihood > 0.4);
    final bool feetVisible  = (leftAnkle != null && leftAnkle.likelihood > 0.4) ||
                              (rightAnkle != null && rightAnkle.likelihood > 0.4);

    if (!_isRecording) {
      if (!headVisible && !upperVisible) {
        setState(() => _feedback = "Step BACK — head & shoulders not visible");
        return;
      } else if (!feetVisible) {
        setState(() => _feedback = "Step BACK — feet not in frame");
        return;
      } else if (!hipVisible) {
        setState(() => _feedback = "Step BACK — hips not visible");
        return;
      } else if (headVisible && upperVisible && hipVisible && feetVisible) {
        setState(() => _feedback = "✅ Perfect position! Press record to start");
        return;
      } else {
        setState(() => _feedback = "Adjust position — lie down, face camera");
        return;
      }
    }

    // ── Pick best side to track ────────────────────────────────────────
    PoseLandmark? s, h, k;
    final rightConf = ((rightShoulder?.likelihood ?? 0) +
        (rightHip?.likelihood ?? 0) + (rightKnee?.likelihood ?? 0)) / 3;
    final leftConf  = ((leftShoulder?.likelihood ?? 0) +
        (leftHip?.likelihood ?? 0) + (leftKnee?.likelihood ?? 0)) / 3;

    if (rightConf > leftConf &&
        rightShoulder != null && rightHip != null && rightKnee != null) {
      s = rightShoulder; h = rightHip; k = rightKnee;
    } else if (leftShoulder != null && leftHip != null && leftKnee != null) {
      s = leftShoulder; h = leftHip; k = leftKnee;
    }

    if (s != null && h != null && k != null) {
      final double angle = _calculateAngle(s, h, k);

      // ── RELAXED thresholds — easier to trigger both states ─────────
      // Lying flat (down): angle > 145° (was 150°)
      // Sitting up (up):   angle < 120° (was 80° — far too strict!)
      const double downThreshold = 145.0;
      const double upThreshold   = 120.0;

      if (!_isUp && angle < upThreshold) {
        // Reached UP position
        _isUp = true;
        setState(() => _feedback = "Good! Go down ↓");
      } else if (_isUp && angle > downThreshold) {
        // Returned to DOWN position — count the rep
        final now = DateTime.now();
        final cooldownOk = _lastRepTime == null ||
            now.difference(_lastRepTime!).inMilliseconds > 400;
        if (cooldownOk) {
          _lastRepTime = now;
          setState(() {
            _counter++;
            _feedback = "Rep $_counter ✔ Keep going!";
          });
        }
        _isUp = false;
      } else {
        if (!_isUp) {
          setState(() => _feedback = "Sit up fully ↑ (angle: ${angle.toInt()}°)");
        }
      }
    } else {
      if (!upperVisible) {
        setState(() => _feedback = "⚠️ Show upper body!");
      } else if (!feetVisible) {
        setState(() => _feedback = "⚠️ Show feet — move back!");
      } else {
        setState(() => _feedback = "⚠️ Stay in frame");
      }
    }
  }

  // ───────────────────────────────────────────────────────────────
  // VERTICAL JUMP ANALYSIS
  // Detects: ankle lifts off ground (hip/ankle Y rises), counts each jump.
  // Timer: 30s — best 3 attempts counted.
  // ───────────────────────────────────────────────────────────────
  void _analyzeVerticalJump(Pose pose) {
    final leftAnkle  = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];
    final leftHip    = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip   = pose.landmarks[PoseLandmarkType.rightHip];

    final ankleY = ((leftAnkle?.y ?? 0) + (rightAnkle?.y ?? 0)) / 2;
    final hipY   = ((leftHip?.y   ?? 0) + (rightHip?.y   ?? 0)) / 2;

    if (ankleY == 0 || hipY == 0) {
      setState(() => _feedback = "Step back — full body must be visible");
      return;
    }

    if (!_isRecording) {
      _baselineHipY = hipY; // Keep updating baseline until recording starts
      setState(() => _feedback = "✅ Ready! Stand still and JUMP!");
      return;
    }

    // Initialize baseline if somehow null
    _baselineHipY ??= hipY;

    // Threshold: 5% rise is enough to detect a jump (was 8% - too strict)
    const double jumpThreshold = 0.05;
    final normalizedRise = (_baselineHipY! - hipY) / _imageSize!.height;

    if (!_inAir && normalizedRise > jumpThreshold) {
      _inAir = true;
      setState(() => _feedback = "★ Airborne! (${(normalizedRise * 100).toInt()}%)");
    } else if (_inAir && (normalizedRise < jumpThreshold / 2)) {
      final now = DateTime.now();
      final cooldownOk = _lastRepTime == null ||
          now.difference(_lastRepTime!).inMilliseconds > 800;

      if (cooldownOk) {
        _lastRepTime = now;
        setState(() {
          _counter++;
          _feedback = "Jump $_counter ✔ Nice! Try higher!";
        });
      }
      _inAir = false;
      _baselineHipY = hipY; // Re-calibrate baseline on landing
    } else if (!_inAir) {
      // Small movements help user know the AI is watching
      if (normalizedRise > 0.01) {
        setState(() => _feedback = "Prepping... jump now!");
      } else {
        setState(() => _feedback = "↑ Jump as HIGH as you can!");
      }
    }
  }

  // ───────────────────────────────────────────────────────────────
  // SHUTTLE RUN ANALYSIS
  // Detects: person running left↔right. Each direction reversal = 1 lap.
  // Timer: 60s.
  // ───────────────────────────────────────────────────────────────
  void _analyzeShuttleRun(Pose pose) {
    final leftHip   = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip  = pose.landmarks[PoseLandmarkType.rightHip];

    if (leftHip == null || rightHip == null) {
      setState(() => _feedback = "Step back — full body must be visible");
      return;
    }

    if (!_isRecording) {
      setState(() => _feedback = "✅ Ready! Press record and RUN!");
      return;
    }

    final hipX = (leftHip.x + rightHip.x) / 2;

    if (_lastHipX == null) {
      _lastHipX = hipX;
      return;
    }

    final dx = hipX - _lastHipX!;
    _lastHipX = hipX;

    // Ignore tiny movements (noise) — only count deliberate direction changes
    const double minMotion = 0.015; // 1.5% of frame width
    if (dx.abs() < minMotion) return;

    final nowMovingRight = dx > 0;

    if (!_directionSet) {
      _movingRight = nowMovingRight;
      _directionSet = true;
      setState(() => _feedback = "Go! Run to the other end!");
      return;
    }

    // Direction reversal = one lap completed
    if (nowMovingRight != _movingRight) {
      final now = DateTime.now();
      final cooldownOk = _lastRepTime == null ||
          now.difference(_lastRepTime!).inMilliseconds > 1200;
      if (cooldownOk) {
        _lastRepTime = now;
        _movingRight = nowMovingRight;
        setState(() {
          _counter++;
          _feedback = "Lap $_counter ✔ Turn and run back!";
        });
      }
    } else {
      setState(() => _feedback = nowMovingRight
          ? "➡ Running RIGHT — turn at the cone!"
          : "⬅ Running LEFT — turn at the cone!");
    }
  }

  double _calculateAngle(PoseLandmark p1, PoseLandmark p2, PoseLandmark p3) {
    final v1 = [p1.x - p2.x, p1.y - p2.y];
    final v2 = [p3.x - p2.x, p3.y - p2.y];
    
    final dotProduct = v1[0] * v2[0] + v1[1] * v2[1];
    final mag1 = math.sqrt(v1[0] * v1[0] + v1[1] * v1[1]);
    final mag2 = math.sqrt(v2[0] * v2[0] + v2[1] * v2[1]);
    
    if (mag1 == 0 || mag2 == 0) return 180.0;
    
    double angle = math.acos((dotProduct / (mag1 * mag2)).clamp(-1.0, 1.0));
    return angle * 180.0 / math.pi;
  }

  InputImage? _processCameraImage(CameraImage image) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final rotation = InputImageRotationValue.fromRawValue(_controller!.description.sensorOrientation) ?? InputImageRotation.rotation90deg;
    final format = InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.yuv420;

    final metadata = InputImageMetadata(
      size: imageSize,
      rotation: rotation,
      format: format,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: metadata);
  }

  void _showGuide() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E2128),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HOW TO PERFORM', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF39FF14))),
            const SizedBox(height: 20),
            _buildGuideItem("1. Place phone 2-3 meters away on floor level."),
            _buildGuideItem("2. Ensure your full body is visible in the frame."),
            _buildGuideItem("3. Perform reps at a controlled pace."),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF39FF14), foregroundColor: Colors.black),
                child: const Text('GOT IT', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timerColor = _remainingSeconds <= 10
        ? Colors.red
        : (_remainingSeconds <= 20 ? Colors.orange : const Color(0xFF39FF14));

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera feed
          if (_isCameraInitialized)
            SizedBox.expand(child: CameraPreview(_controller!))
          else
            const Center(child: CircularProgressIndicator(color: Color(0xFF39FF14))),

          // Skeleton overlay
          if (_isCameraInitialized && _imageSize != null)
            CustomPaint(
              painter: PosePainter(
                poses: _poses,
                imageSize: _imageSize!,
                rotation: _imageRotation,
                lensDirection: _controller!.description.lensDirection,
              ),
              size: Size.infinite,
            ),

          // Feedback bar (top)
          Positioned(
            top: 60,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: (_isRecording ? Colors.red : const Color(0xFF39FF14)).withOpacity(0.9),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: (_isRecording ? Colors.red : const Color(0xFF39FF14)).withOpacity(0.3),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    _isRecording ? Icons.fiber_manual_record : Icons.check_circle_outline,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isRecording ? _feedback : _feedback,
                      style: GoogleFonts.outfit(
                          fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 45-second countdown timer ──────────────────────────────
          if (_isRecording)
            Positioned(
              top: 140,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: timerColor.withOpacity(0.6), width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined, color: timerColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '$_remainingSeconds s',
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: timerColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Flip camera button
          Positioned(
            top: 130,
            right: 25,
            child: FloatingActionButton.small(
              onPressed: _isRecording ? null : _toggleCamera,
              backgroundColor: Colors.white.withOpacity(0.1),
              heroTag: 'flip',
              child: const Icon(Icons.flip_camera_ios, color: Colors.white),
            ),
          ),

          // Rep / Jump / Lap counter
          Positioned(
            bottom: 160,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  _getCounterLabel(),
                  style: GoogleFonts.outfit(
                      fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white60),
                ),
                Text(
                  '$_counter',
                  style: GoogleFonts.outfit(
                      fontSize: 120, fontWeight: FontWeight.w900, color: const Color(0xFF39FF14)),
                ),
              ],
            ),
          ),

          // Controls
          Positioned(
            bottom: 60,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlButton(Icons.close, "Cancel", () => Navigator.pop(context)),
                _buildRecordingButton(),
                _buildControlButton(Icons.help_outline, "Guide", _showGuide),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getCounterLabel() {
    final t = widget.testType.toLowerCase();
    if (t.contains('jump'))   return 'JUMPS';
    if (t.contains('shuttle') || t.contains('run')) return 'LAPS';
    return 'REPS';
  }

  Widget _buildControlButton(IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: Colors.white),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.1),
            padding: const EdgeInsets.all(15),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70)),
      ],
    );
  }

  Widget _buildRecordingButton() {
    final hasLock = _poses.isNotEmpty;
    return GestureDetector(
      onTap: () {
        if (!hasLock && !_isRecording) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Wait for AI to detect your body...'),
              duration: Duration(seconds: 1),
            ),
          );
          return;
        }
        if (_isRecording) {
          _finishTest(); // manual stop
        } else {
          setState(() {
            _isRecording = true;
            _counter = 0;
            _isUp = false;
            _lastRepTime = null;
            // Reset test-specific state
            _baselineHipY = null;
            _inAir = false;
            _lastHipX = null;
            _directionSet = false;
            _movingRight = false;
          });
          _startCountdown();
        }
      },
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        padding: const EdgeInsets.all(10),
        child: Container(
          decoration: BoxDecoration(
            color: !_isRecording && !hasLock
                ? Colors.grey
                : (_isRecording ? Colors.red : const Color(0xFF39FF14)),
            borderRadius: BorderRadius.circular(_isRecording ? 10 : 50),
          ),
        ),
      ),
    );
  }
}

// ── Official Google ML Kit coordinate translation (Android) ─────────────────
// Source: github.com/flutter-ml/google_ml_kit_flutter
double _translateX(
  double x,
  Size canvasSize,
  Size imageSize,
  InputImageRotation rotation,
  CameraLensDirection cameraLensDirection,
) {
  switch (rotation) {
    case InputImageRotation.rotation90deg:
      return x * canvasSize.width / imageSize.height;
    case InputImageRotation.rotation270deg:
      return canvasSize.width - x * canvasSize.width / imageSize.height;
    case InputImageRotation.rotation0deg:
    case InputImageRotation.rotation180deg:
      switch (cameraLensDirection) {
        case CameraLensDirection.back:
          return x * canvasSize.width / imageSize.width;
        default:
          return canvasSize.width - x * canvasSize.width / imageSize.width;
      }
  }
}

double _translateY(
  double y,
  Size canvasSize,
  Size imageSize,
  InputImageRotation rotation,
  CameraLensDirection cameraLensDirection,
) {
  switch (rotation) {
    case InputImageRotation.rotation90deg:
    case InputImageRotation.rotation270deg:
      return y * canvasSize.height / imageSize.width;
    case InputImageRotation.rotation0deg:
    case InputImageRotation.rotation180deg:
      return y * canvasSize.height / imageSize.height;
  }
}

class PosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection lensDirection;

  PosePainter({
    required this.poses,
    required this.imageSize,
    required this.rotation,
    required this.lensDirection,
  });

  @override
  void paint(Canvas canvas, Size screenSize) {
    if (poses.isEmpty) return;

    // Official Google ML Kit coordinate translation
    Offset transform(PoseLandmark lm) {
      final x = _translateX(lm.x, screenSize, imageSize, rotation, lensDirection);
      final y = _translateY(lm.y, screenSize, imageSize, rotation, lensDirection);
      return Offset(x, y);
    }

    final bonePaint = Paint()
      ..color = const Color(0xFF39FF14).withOpacity(0.9)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF39FF14)
      ..style = PaintingStyle.fill;

    for (final pose in poses) {
      // Draw joints
      for (final landmark in pose.landmarks.values) {
        if (landmark.likelihood > 0.5) {
          canvas.drawCircle(transform(landmark), 7, dotPaint);
        }
      }

      // Draw bones
      void bone(PoseLandmarkType a, PoseLandmarkType b) {
        final la = pose.landmarks[a];
        final lb = pose.landmarks[b];
        if (la != null && lb != null && la.likelihood > 0.5 && lb.likelihood > 0.5) {
          canvas.drawLine(transform(la), transform(lb), bonePaint);
        }
      }

      bone(PoseLandmarkType.leftShoulder,  PoseLandmarkType.rightShoulder);
      bone(PoseLandmarkType.leftShoulder,  PoseLandmarkType.leftHip);
      bone(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip);
      bone(PoseLandmarkType.leftHip,       PoseLandmarkType.rightHip);
      bone(PoseLandmarkType.leftHip,       PoseLandmarkType.leftKnee);
      bone(PoseLandmarkType.rightHip,      PoseLandmarkType.rightKnee);
      bone(PoseLandmarkType.leftKnee,      PoseLandmarkType.leftAnkle);
      bone(PoseLandmarkType.rightKnee,     PoseLandmarkType.rightAnkle);
      bone(PoseLandmarkType.leftShoulder,  PoseLandmarkType.leftElbow);
      bone(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
      bone(PoseLandmarkType.leftElbow,     PoseLandmarkType.leftWrist);
      bone(PoseLandmarkType.rightElbow,    PoseLandmarkType.rightWrist);
      bone(PoseLandmarkType.nose,          PoseLandmarkType.leftEye);
      bone(PoseLandmarkType.nose,          PoseLandmarkType.rightEye);
    }
  }

  @override
  bool shouldRepaint(PosePainter old) => true;
}
