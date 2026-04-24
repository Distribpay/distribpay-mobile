import 'package:flutter/material.dart';

class ReplaceCardScreen extends StatelessWidget {
  const ReplaceCardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Remplacer la carte'),
      ),
      body: const Center(
        child: Text(
          'Écran Remplacement de carte',
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
