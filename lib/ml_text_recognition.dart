import 'dart:io';

import 'package:bangla_ocr/raw_text_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class MLTextRecognitionScreen extends StatefulWidget {
  const MLTextRecognitionScreen({super.key});

  @override
  State<MLTextRecognitionScreen> createState() =>
      _MLTextRecognitionScreenState();
}

class _MLTextRecognitionScreenState extends State<MLTextRecognitionScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  late TextRecognizer _textRecognizer;

  // Parsed data fields
  String _nameBengali = '';
  String _nameEnglish = '';
  String _father = '';
  String _mother = '';
  String _dob = '';
  String _nid = '';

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

        // Process the image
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
        _parseNIDData(recognizedText.text);
      }
    } catch (e) {
      setState(() {
        _recognizedText = 'Error processing image: $e';
        _isProcessing = false;
      });
    }
  }

  void _parseNIDData(String text) {
    List<String> lines = text.split('\n').map((line) => line.trim()).toList();

    String nameBengali = '';
    String nameEnglish = '';
    String father = '';
    String mother = '';
    String dob = '';
    String nid = '';

    for (int i = 0; i < lines.length; i++) {
      String currentLine = lines[i];

      print(currentLine);

      if ((currentLine.contains('নাম') ||
          currentLine.contains('माম') ||
          currentLine.contains('নম') ||
          currentLine.contains('নাম:') ||
          RegExp(r'না+ম|नाम|माম|নম').hasMatch(currentLine)) &&
          i + 1 < lines.length) {
        String nextLine = lines[i + 1];

        print("nextLine: $nextLine");

        if (!RegExp(r'^[A-Z\s]+$').hasMatch(nextLine) &&
            nextLine.isNotEmpty &&
            !nextLine.toLowerCase().contains('name') &&
            !nextLine.contains('পিতা') &&
            !nextLine.contains('মাতা') &&
            !nextLine.toLowerCase().contains('date')) {
          nameBengali = nextLine;
        }
      }

      if (currentLine.toLowerCase().contains('name:')) {

        String namePart = currentLine.split(':').length > 1
            ? currentLine.split(':')[1].trim()
            : '';
        if (namePart.isNotEmpty && namePart.length > 2) {
          nameEnglish = namePart;
        }
      } else if (nameEnglish.isEmpty &&
          currentLine.toLowerCase().contains('name') &&
          i + 1 < lines.length) {
        String nextLine = lines[i + 1];

        if (nextLine.isNotEmpty && nextLine.length > 2) {
          nameEnglish = nextLine;
        }
      }

      if (currentLine.contains('পিতা')) {
        if (currentLine.contains('পিতা:')) {
          String fatherPart = currentLine.split(':').length > 1
              ? currentLine.split(':')[1].trim()
              : '';

          father = fatherPart;
        } else if (father.isEmpty && i + 1 < lines.length) {
          String nextLine = lines[i + 1];

          print("nextLine: $nextLine");

          father = nextLine;
        }
      }

      if (currentLine.contains('মাতা')) {
        if (currentLine.contains('মাতা:')) {
          String motherPart = currentLine.split(':').length > 1
              ? currentLine.split(':')[1].trim()
              : '';

          mother = motherPart;
        } else if (mother.isEmpty && i + 1 < lines.length) {
          String nextLine = lines[i + 1];

          mother = nextLine;
        }
      }

      if (currentLine.toLowerCase().contains('date of birth') ||
          currentLine.toLowerCase().contains('date of bith') ||
          currentLine.toLowerCase().contains('date')) {
        RegExp dateRegex = RegExp(r'\d{1,2}\s+\w+\s+\d{4}');
        Match? match = dateRegex.firstMatch(currentLine);

        if (match != null) {
          dob = match.group(0) ?? '';
        } else if (i + 1 < lines.length) {
          String nextLine = lines[i + 1];

          nextLine = nextLine.replaceAll(RegExp(r'^(Ce|ce)\s*'), '');
          match = dateRegex.firstMatch(nextLine);
          if (match != null) {
            dob = match.group(0) ?? '';
          }
        }
      } else if (currentLine.toLowerCase().startsWith('ce ') &&
          RegExp(r'\d{1,2}\s+\w+\s+\d{4}').hasMatch(currentLine)) {
        String cleanLine = currentLine.replaceAll(RegExp(r'^(Ce|ce)\s*'), '');
        RegExp dateRegex = RegExp(r'\d{1,2}\s+\w+\s+\d{4}');
        Match? match = dateRegex.firstMatch(cleanLine);
        if (match != null) {
          dob = match.group(0) ?? '';
        }
      }

      if (currentLine.toLowerCase().contains('id no') ||
          currentLine.toLowerCase().contains('nid no') ||
          currentLine.toLowerCase().contains('id no:') ||
          currentLine.toLowerCase().contains('nid no:')) {
        RegExp nidRegex = RegExp(
          r'(?:ID NO:|NID NO:)\s*(\d+(?:\s+\d+)*)',
          caseSensitive: false,
        );
        Match? match = nidRegex.firstMatch(currentLine);

        if (match != null) {
          String nidWithSpaces = match.group(1) ?? '';
          nid = nidWithSpaces.replaceAll(RegExp(r'\s+'), '');
        } else {
          RegExp digitPattern = RegExp(r'\d{3}\s*\d{3}\s*\d{4}|\d{10,17}');
          match = digitPattern.firstMatch(currentLine);

          if (match != null) {
            nid = match.group(0)?.replaceAll(RegExp(r'\s+'), '') ?? '';
          } else {
            if (i > 0) {
              match = digitPattern.firstMatch(lines[i - 1]);
              if (match != null) {
                nid = match.group(0)?.replaceAll(RegExp(r'\s+'), '') ?? '';
              }
            }
            if (nid.isEmpty && i + 1 < lines.length) {
              match = digitPattern.firstMatch(lines[i + 1]);
              if (match != null) {
                nid = match.group(0)?.replaceAll(RegExp(r'\s+'), '') ?? '';
              }
            }
          }
        }
      }
    }

    nameBengali = nameBengali.trim();
    nameEnglish = nameEnglish.trim();
    father = father.trim();
    mother = mother.trim();
    dob = dob.trim();
    nid = nid.trim();

    setState(() {
      _nameBengali = nameBengali;
      _nameEnglish = nameEnglish;
      _father = father;
      _mother = mother;
      _dob = dob;
      _nid = nid;
      _showParsedData = true;
    });
  }

  void _clearParsedData() {
    _nameBengali = '';
    _nameEnglish = '';
    _father = '';
    _mother = '';
    _dob = '';
    _nid = '';
    _showParsedData = false;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not found' : value,
                  style: TextStyle(
                    fontSize: 15,
                    color: value.isEmpty
                        ? Colors.grey.shade400
                        : Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NID Front Side'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [

          Container(
            height: 200,
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300, width: 2),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.shade100,
            ),
            child: _selectedImage != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(_selectedImage!, fit: BoxFit.cover),
            )
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.credit_card,
                  size: 60,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 8),
                Text(
                  'No NID image selected',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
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
            //RawTextScreen(recognizedText: _recognizedText),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _buildInfoRow(
                      label: 'নাম',
                      value: _nameBengali,
                    ),
                    _buildInfoRow(
                      label: 'Name',
                      value: _nameEnglish,
                    ),
                    _buildInfoRow(
                      label: 'Father\'s Name (পিতা)',
                      value: _father,
                    ),
                    _buildInfoRow(
                      label: 'Mother\'s Name (মাতা)',
                      value: _mother,
                    ),
                    _buildInfoRow(
                      label: 'Date of Birth',
                      value: _dob,
                    ),
                    _buildInfoRow(
                      label: 'NID Number',
                      value: _nid,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

          if (_isProcessing)
            Container(
              padding: const EdgeInsets.all(16),
              child: const CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}