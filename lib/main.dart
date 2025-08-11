import 'package:flutter/material.dart';

import 'tesseract_ocr_screen.dart';


void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bangla OCR (On-device)',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: TesseractOCRScreen(),
    );
  }
}




