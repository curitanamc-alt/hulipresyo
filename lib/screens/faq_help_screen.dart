import 'package:flutter/material.dart';
import '../widgets/huli_ui.dart';

class FaqHelpScreen extends StatelessWidget {
  const FaqHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HuliAppBarTitle('FAQ & Help Center')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: const [
          ExpansionTile(
            title: Text('What is Suggested Retail Price (SRP)?', style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('SRP is the reference price per kilo for fish species like bangus, tilapia, and galunggong.'),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('How do I report unfair fish pricing?', style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Go to the Report tab, fill out the fish stall details, fish name, observed price, and attach a photo of the receipt or price tag.'),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('Are my personal details confidential?', style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Yes, your personal details are kept private under data privacy guidelines.'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
