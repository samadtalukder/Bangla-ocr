import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class TesseractOCR {
  static const _lang = 'ben';
  static const _assetPath = 'assets/tessdata/ben.traineddata';

  static Future<String> extractText(String imagePath) async {
    final tessDataDir = await _ensureTessData();
    return FlutterTesseractOcr.extractText(
      imagePath,
      language: _lang,
      args: {
        'psm': '3',
        'oem': '1',
        'tessdata': tessDataDir,
        'preserve_interword_spaces': '1',
      },
    );
  }

  static Future<String> _ensureTessData() async {
    final appDir = await getApplicationSupportDirectory();
    final tessDir = Directory('${appDir.path}/tessdata');
    if (!await tessDir.exists()) {
      await tessDir.create(recursive: true);
    }
    final trainedData = File('${tessDir.path}/ben.traineddata');
    if (!await trainedData.exists()) {
      final bytes = await rootBundle.load(_assetPath);
      await trainedData.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        flush: true,
      );
    }
    return tessDir.path;
  }
}

class TesseractOCRScreen extends StatefulWidget {
  const TesseractOCRScreen({super.key});

  @override
  _TesseractOCRScreenState createState() => _TesseractOCRScreenState();
}

class _TesseractOCRScreenState extends State<TesseractOCRScreen> {
  File? _image;
  String _extractedText = '';
  bool _isProcessing = false;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _extractedText = '';
        });
        await _extractText();
      }
    } catch (e) {
      _showError('Error picking image: $e');
    }
  }

  Future<void> _extractText() async {
    if (_image == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      String extractedText = await TesseractOCR.extractText(_image!.path);

      setState(() {
        _extractedText = extractedText.trim();
        _isProcessing = false;
      });

      if (_extractedText.isEmpty) {
        _showError('No text found in the image');
      }

    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      _showError('Error extracting text: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bangla OCR'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: Icon(Icons.camera_alt),
                  label: Text('Camera'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: Icon(Icons.photo_library),
                  label: Text('Gallery'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),

            SizedBox(height: 20),

            if (_image != null) ...[
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    _image!,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              SizedBox(height: 20),
            ],

            if (_isProcessing) ...[
              CircularProgressIndicator(),
              SizedBox(height: 10),
              Text('Processing image...'),
              SizedBox(height: 20),
            ],

            if (_extractedText.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey[50],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 10),
                    Container(
                      constraints: BoxConstraints(maxHeight: 300),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          _extractedText,
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
