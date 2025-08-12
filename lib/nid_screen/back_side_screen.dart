import 'dart:io';

import 'package:bangla_ocr/raw_text_screen.dart';
import 'package:bangla_ocr/widget/item_info.dart';
import 'package:bangla_ocr/widget/nid_image_capture.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../liveness/face_detection_page.dart';
import '../widget/app_button.dart';

class BackSideScreen extends StatefulWidget {
  const BackSideScreen({super.key});

  @override
  State<BackSideScreen> createState() => _BackSideScreenState();
}

class _BackSideScreenState extends State<BackSideScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  late TextRecognizer _textRecognizer;

  String _address = '';
  String _bloodGroup = '';
  String _placeOfBirth = '';
  String _issueDate = '';

  File? _selectedImage;
  String _recognizedText = '';
  bool _isProcessing = false;
  bool _showParsedData = false;

  @override
  void initState() {
    super.initState();
    _initializeTextRecognizer();
  }

  void _initializeTextRecognizer() {
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.devanagiri);
  }

  @override
  void dispose() {
    _textRecognizer.close();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(source: source);

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _recognizedText = '';
          _clearParsedData();
        });

        await _processImage(pickedFile.path);
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    }
  }

  Future<void> _processImage(String imagePath) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _recognizedText = 'Processing...';
    });

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      setState(() {
        _recognizedText = recognizedText.text.isEmpty
            ? 'No text found in the image'
            : recognizedText.text;
        _isProcessing = false;
      });

      if (recognizedText.text.isNotEmpty) {
        print("recognizedText: ${recognizedText.text}");
        _extractBackSideData(recognizedText.text);
      }
    } catch (e) {
      setState(() {
        _recognizedText = 'Error processing image: $e';
        _isProcessing = false;
      });
    }
  }

  void _extractBackSideData(String text) {
    String cleanText = text.replaceAll(RegExp(r'<+'), '');
    List<String> lines = cleanText
        .split('\n')
        .map((line) => line.trim())
        .toList();

    String address = '';
    String bloodGroup = '';
    String placeOfBirth = '';
    String issueDate = '';

    for (int i = 0; i < lines.length; i++) {
      String currentLine = lines[i];

      if (currentLine.contains('ঠিকানা:')) {
        String addressPart = currentLine.split('ঠিকানা:').length > 1
            ? currentLine.split('ঠিকানা:')[1].trim()
            : '';

        String fullAddress = addressPart;

        for (int j = i + 1; j < lines.length && j < i + 4; j++) {
          String nextLine = lines[j];
          if (nextLine.isNotEmpty &&
              !nextLine.toLowerCase().contains('blood') &&
              !nextLine.toLowerCase().contains('group') &&
              !nextLine.toLowerCase().contains('place') &&
              !nextLine.toLowerCase().contains('birth') &&
              !nextLine.toLowerCase().contains('issue') &&
              !nextLine.toLowerCase().contains('date')) {
            fullAddress += ' $nextLine';
          } else {
            break;
          }
        }
        address = fullAddress.trim();
      }

      if (currentLine.toLowerCase().contains('blood') ||
          currentLine.toLowerCase().contains('group')) {
        print("currentLine: $currentLine");

        RegExp bloodGroupRegex = RegExp(
          r'\b(A|B|AB|O)[+-]\b',
          caseSensitive: false,
        );
        Match? match = bloodGroupRegex.firstMatch(currentLine);

        if (match != null) {
          bloodGroup = match.group(0) ?? '';
        } else {
          if (i + 1 < lines.length) {
            match = bloodGroupRegex.firstMatch(lines[i + 1]);
            if (match != null) {
              bloodGroup = match.group(0) ?? '';
            }
          }
        }
      }

      if (currentLine.toLowerCase().contains('place of birth')) {
        String birthPart =
            currentLine.toLowerCase().split('place of birth').length > 1
            ? currentLine
                  .split(RegExp(r'place of birth', caseSensitive: false))[1]
                  .trim()
            : '';

        if (birthPart.isNotEmpty) {
          placeOfBirth = birthPart;
        } else if (i + 1 < lines.length) {
          String nextLine = lines[i + 1];
          if (nextLine.isNotEmpty) {
            placeOfBirth = nextLine;
          }
        }
      }

      if (currentLine.toLowerCase().contains('issue date')) {
        String datePart =
            currentLine.toLowerCase().split('issue date').length > 1
            ? currentLine
                  .split(RegExp(r'issue date', caseSensitive: false))[1]
                  .trim()
            : '';

        if (datePart.isNotEmpty) {
          issueDate = datePart;
        } else if (i + 1 < lines.length) {
          String nextLine = lines[i + 1];
          // Look for date pattern
          RegExp dateRegex = RegExp(r'\d{1,2}\s+\w+\s+\d{4}');
          Match? match = dateRegex.firstMatch(nextLine);
          if (match != null) {
            issueDate = match.group(0) ?? '';
          } else if (nextLine.isNotEmpty) {
            issueDate = nextLine;
          }
        }
      }

      if (issueDate.isEmpty &&
          RegExp(r'\d{1,2}\s+\w+\s+\d{4}').hasMatch(currentLine)) {
        RegExp dateRegex = RegExp(r'\d{1,2}\s+\w+\s+\d{4}');
        Match? match = dateRegex.firstMatch(currentLine);
        if (match != null) {
          issueDate = match.group(0) ?? '';
        }
      }
    }

    setState(() {
      _address = address.trim();
      _bloodGroup = bloodGroup.trim();
      _placeOfBirth = placeOfBirth.trim();
      _issueDate = issueDate.trim();
      _showParsedData = true;
    });
  }

  void _clearParsedData() {
    _address = '';
    _bloodGroup = '';
    _placeOfBirth = '';
    _issueDate = '';
    _showParsedData = false;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NID Back Side'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          NIDImageCapture(
            image: _selectedImage,
            placeholderText: 'Capture Back Side Of Your NID',
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing
                        ? null
                        : () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Camera'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_showParsedData)
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ItemInfo(label: 'ঠিকানা', value: _address),
                    ItemInfo(label: 'Blood Group', value: _bloodGroup),
                    ItemInfo(label: 'Place of Birth', value: _placeOfBirth),
                    ItemInfo(label: 'Issue Date', value: _issueDate),
                    RawTextScreen(recognizedText: _recognizedText),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

          if (_showParsedData && !_isProcessing)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: AppButton.primary(
                label: 'Next',
                onPressed: _handleLiveness,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleLiveness() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      // Check camera permission
      final cameraStatus = await Permission.camera.request();

      if (!cameraStatus.isGranted) {
        _showPermissionDeniedDialog();
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showNoCameraDialog();
        return;
      }

      final result = await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const FaceDetectionPage()));

      if (result == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Face verification completed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Permission Required'),
          content: const Text(
            'Camera access is required for identity verification. Please grant camera permission to continue.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();

                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  void _showNoCameraDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Camera Not Available'),
          content: const Text(
            'No camera is available on this device. Please ensure your device has a working camera.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}
