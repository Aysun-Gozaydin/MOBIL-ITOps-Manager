import 'package:flutter/material.dart';

/// Kameranın yerine geçer; test kodu [onCode] ile "okutur".
class FakeCodeReader extends StatelessWidget {
  const FakeCodeReader({super.key, required this.onCode});

  final ValueChanged<String> onCode;

  @override
  Widget build(BuildContext context) => const Placeholder();
}
