import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:distribpay/main.dart';

void main() {
  testWidgets(
    'DistribPay démarre sans erreur',
    (WidgetTester tester) async {
      // Lance l'application
      await tester.pumpWidget(const DistribPayApp());

      // Laisse Flutter terminer les animations
      await tester.pumpAndSettle();

      // Vérifie que l'application Material est bien chargée
      expect(find.byType(MaterialApp), findsOneWidget);
    },
  );
}
