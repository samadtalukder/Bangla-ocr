import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tesseract_ocr/android_ios.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class TesseractMixedOCRScreen extends StatefulWidget {
  @override
  _TesseractMixedOCRScreenState createState() => _TesseractMixedOCRScreenState();
}

class _TesseractMixedOCRScreenState extends State<TesseractMixedOCRScreen> {
  File? _image;
  String _extractedText = '';
  bool _isProcessing = false;
  bool _isInitialized = false;
  String _status = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _initializeTesseract();
  }

  Future<void> _initializeTesseract() async {
    try {
      setState(() {
        _status = 'Downloading language data...';
      });

      // Download Bengali and English language data
      await _downloadLanguageData();

      setState(() {
        _isInitialized = true;
        _status = 'Ready to scan!';
      });
    } catch (e) {
      setState(() {
        _status = 'Initialization failed: $e';
      });
    }
  }

  Future<void> _downloadLanguageData() async {
    try {
      // Get the application documents directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String tessDataPath = '${appDocDir.path}/tessdata';

      // Create tessdata directory
      await Directory(tessDataPath).create(recursive: true);

      // Download Bengali language data if not exists
      final String benFile = '$tessDataPath/ben.traineddata';
      if (!await File(benFile).exists()) {
        setState(() {
          _status = 'Downloading Bengali language data...';
        });
        await _downloadFile(
            'https://github.com/tesseract-ocr/tessdata/raw/master/ben.traineddata',
            benFile
        );
      }

      // Download English language data if not exists
      final String engFile = '$tessDataPath/eng.traineddata';
      if (!await File(engFile).exists()) {
        setState(() {
          _status = 'Downloading English language data...';
        });
        await _downloadFile(
            'https://github.com/tesseract-ocr/tessdata/raw/master/eng.traineddata',
            engFile
        );
      }

    } catch (e) {
      throw Exception('Failed to download language data: $e');
    }
  }

  Future<void> _downloadFile(String url, String filePath) async {
    final HttpClient client = HttpClient();
    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(url));
      final HttpClientResponse response = await request.close();
      final File file = File(filePath);
      final IOSink sink = file.openWrite();
      await response.pipe(sink);
      await sink.close();
    } finally {
      client.close();
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!_isInitialized) {
      _showError('OCR is not initialized yet');
      return;
    }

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
    if (_image == null || !_isInitialized) return;

    setState(() {
      _isProcessing = true;
      _status = 'Extracting text...';
    });

    try {

      String extractedText = await FlutterTesseractOcr.extractText(
          _image!.path,
          language: 'ben+eng', // Bengali + English
          args: {
            "psm": "6", // Uniform block of text
            "preserve_interword_spaces": "1",
          }
      );

      if (extractedText.trim().isEmpty) {
        extractedText = await FlutterTesseractOcr.extractText(
            _image!.path,
            language: 'eng',
            args: {
              "psm": "6",
              "preserve_interword_spaces": "1",
            }
        );
      }

      if (extractedText.trim().isEmpty) {
        extractedText = await FlutterTesseractOcr.extractText(
            _image!.path,
            language: 'ben',
            args: {
              "psm": "6",
              "preserve_interword_spaces": "1",
            }
        );
      }

      setState(() {
        _extractedText = extractedText.trim();
        _isProcessing = false;
        _status = 'Text extraction completed';
      });

      if (_extractedText.isEmpty) {
        _showError('No text found in the image');
      }

    } catch (e) {
      setState(() {
        _isProcessing = false;
        _status = 'Ready to scan!';
      });
      _showError('Error extracting text: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bangla OCR (On-device)'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _isInitialized ? () => _pickImage(ImageSource.camera) : null,
                  icon: Icon(Icons.camera_alt),
                  label: Text('Camera'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isInitialized ? () => _pickImage(ImageSource.gallery) : null,
                  icon: Icon(Icons.photo_library),
                  label: Text('Gallery'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey,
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
              CircularProgressIndicator(color: Colors.deepPurple),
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
          ],
        ),
      ),
    );
  }
}