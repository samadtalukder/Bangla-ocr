import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RawTextScreen extends StatelessWidget {
  final String recognizedText;

  const RawTextScreen({super.key, required this.recognizedText});

  void _copyToClipboard(BuildContext context) {
    if (recognizedText.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: recognizedText));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Raw text copied to clipboard'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: Column(
        children: [
          IconButton(
            onPressed: () => _copyToClipboard(context),
            icon: const Icon(Icons.copy),
            tooltip: 'Copy all text',
            color: Colors.blue,
          ),
          SingleChildScrollView(
            child: Text(
              recognizedText.isEmpty ? 'No text found' : recognizedText,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
