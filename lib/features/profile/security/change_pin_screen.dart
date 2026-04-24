import 'package:flutter/material.dart';

class ChangePinScreen extends StatelessWidget {
  const ChangePinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Changer le PIN'),
      ),
      body: const Center(
        child: Text(
          'Écran Changer le PIN',
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
