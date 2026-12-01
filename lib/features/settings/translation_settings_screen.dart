import 'package:flutter/material.dart';

class TranslationSettingsScreen extends StatelessWidget {
  const TranslationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Translation settings')),
    body: ListView(padding: const EdgeInsets.all(20), children: const [
      Icon(Icons.translate_rounded, color: Color(0xFF19C37D), size: 44),
      SizedBox(height: 14),
      Text('Free Sinhala translation',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      SizedBox(height: 8),
      Text(
        'Caption Mode uses the MyMemory translation service for English to Sinhala translation. No Google Cloud account, API key or payment card is required. An internet connection is required.',
        style: TextStyle(color: Colors.white70, height: 1.5)),
      SizedBox(height: 18),
      Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.check_circle, color: Color(0xFF19C37D)),
              SizedBox(width: 8),
              Text('No API key required',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ]),
            SizedBox(height: 8),
            Text('Free anonymous usage is limited to about 5,000 characters per day. Translation quality and availability can vary.'),
          ]),
        ),
      ),
      SizedBox(height: 12),
      Text(
        'Source language currently defaults to English. The translation service needs internet access and may apply daily usage limits.',
        style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
    ]),
  );
}
