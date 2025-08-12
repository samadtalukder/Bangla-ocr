import 'dart:io';
import 'package:flutter/material.dart';

class NIDImageCapture extends StatelessWidget {
  final File? image;
  final String placeholderText;

  const NIDImageCapture({
    super.key,
    required this.image,
    required this.placeholderText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300, width: 2),
        borderRadius: BorderRadius.circular(12),
        color: Colors.grey.shade100,
      ),
      child: image != null
          ? ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(image!, fit: BoxFit.cover),
      )
          : Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.credit_card, size: 60, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text(
            placeholderText,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
