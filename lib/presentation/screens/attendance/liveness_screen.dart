import 'dart:io'; // ADDED: To check for Android vs iOS
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

class LivenessScreen extends StatefulWidget {
  final String courseId;
  final String courseName;

  const LivenessScreen({super.key, required this.courseId, required this.courseName});

  @override
  State<LivenessScreen> createState() => _LivenessScreenState();
}

class _LivenessScreenState extends State<LivenessScreen> {
  CameraController? _cameraController;
  late FaceDetector _faceDetector;
  
  bool _isBusy = false;
  bool _isCameraInitialized = false;
  String _instructionText = 'Position your face in the camera';
  
  // Debug Data so you can see what ML Kit sees!
  int _facesFound = 0;
  double _leftEyeOpen = 0.0;
  double _rightEyeOpen = 0.0;

  // 0: Waiting for eyes to open, 1: Eyes are closed, 2: Blink successful!
  int _blinkState = 0; 

  @override
  void initState() {
    super.initState();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true, 
        enableTracking: true,
        performanceMode: FaceDetectorMode.fast, // ADDED: Forces real-time processing
      ),
    );
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front);

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      // FIX: Android needs nv21, iOS needs bgra8888 to prevent corrupted frames
      imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
    );

    await _cameraController!.initialize();
    if (!mounted) return;

    setState(() => _isCameraInitialized = true);
    _cameraController!.startImageStream(_processCameraFrame);
  }

  Future<void> _processCameraFrame(CameraImage image) async {
    if (_isBusy || _blinkState == 3) return;
    _isBusy = true;

    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) return;

      final faces = await _faceDetector.processImage(inputImage);

      if (mounted) {
        setState(() {
          _facesFound = faces.length;
        });
      }

      if (faces.isEmpty) {
        if (mounted) setState(() => _instructionText = 'No face detected. Look at the camera.');
      } else {
        final face = faces.first;
        
        if (face.leftEyeOpenProbability != null && face.rightEyeOpenProbability != null) {
          final leftEye = face.leftEyeOpenProbability!;
          final rightEye = face.rightEyeOpenProbability!;

          if (mounted) {
            setState(() {
              _leftEyeOpen = leftEye;
              _rightEyeOpen = rightEye;
            });
          }

          // THE BLINK ALGORITHM (Slightly loosened math for easier testing)
          if (_blinkState == 0 && leftEye > 0.7 && rightEye > 0.7) {
            if (mounted) setState(() => _instructionText = 'Blink your eyes to verify!');
            _blinkState = 1; 
          } 
          else if (_blinkState == 1 && leftEye < 0.3 && rightEye < 0.3) {
            _blinkState = 2; 
          } 
          else if (_blinkState == 2 && leftEye > 0.7 && rightEye > 0.7) {
            _blinkState = 3;
            _markAttendanceAndFinish();
          }
        }
      }
    } catch (e) {
      print('ML Kit Error: $e');
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _markAttendanceAndFinish() async {
    await _cameraController?.stopImageStream();
    if (mounted) setState(() => _instructionText = 'Verifying Identity... Success!');

    try {
      final currentUserId = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('attendance').add({
        'studentId': currentUserId,
        'courseId': widget.courseId,
        'course': widget.courseName,
        'status': 'present',
        'date': DateTime.now().toString().split(' ')[0],
        'time': TimeOfDay.now().format(context),
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.pop(context, true); 
    } catch (e) {
      if (mounted) setState(() => _instructionText = 'Database Error. Try again.');
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // The Camera Feed
          CameraPreview(_cameraController!),
          
          // The UI Overlay
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Bar: Back Button & Debug Info
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 32),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    // THE X-RAY DEBUGGER
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Faces: $_facesFound', style: const TextStyle(color: Colors.white)),
                          Text('L-Eye: ${(_leftEyeOpen * 100).toInt()}%', style: const TextStyle(color: Colors.white)),
                          Text('R-Eye: ${(_rightEyeOpen * 100).toInt()}%', style: const TextStyle(color: Colors.white)),
                        ],
                      ),
                    )
                  ],
                ),
                
                // Instructions Box
                Container(
                  margin: const EdgeInsets.only(bottom: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: _blinkState == 3 ? Colors.green : Colors.blue.shade800,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    _instructionText,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BOILERPLATE: Convert Flutter Camera Image to ML Kit Input Image
  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final camera = _cameraController!.description;
    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (sensorOrientation == 90) rotation = InputImageRotation.rotation90deg;
    else if (sensorOrientation == 270) rotation = InputImageRotation.rotation270deg;
    else if (sensorOrientation == 0) rotation = InputImageRotation.rotation0deg;
    else if (sensorOrientation == 180) rotation = InputImageRotation.rotation180deg;
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || (format != InputImageFormat.nv21 && format != InputImageFormat.bgra8888)) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes[0].bytesPerRow,
      ),
    );
  }
}