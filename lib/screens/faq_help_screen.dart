import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class FaqHelpScreen extends StatelessWidget {
  const FaqHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ & Help Center')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: const [
          ExpansionTile(
            title: Text('What is Suggested Retail Price (SRP)?', style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('SRP is the price recommended by manufacturers or government agencies (like DTI) for basic necessities and prime commodities.'),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('How do I report a price violator?', style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Go to the Report tab, fill out the establishment details, commodity name, observed price, and attach a photo of the receipt or price tag.'),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('Are my personal details confidential?', style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Yes, DTI protects whistleblower and consumer identity under data privacy guidelines.'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
