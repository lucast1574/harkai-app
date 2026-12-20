import 'package:flutter/material.dart';
import '../core/theme.dart';

class HarkaiWordmark extends StatelessWidget {
  final double size;
  const HarkaiWordmark({super.key, required this.size});

  @override
  Widget build(BuildContext context) => Text.rich(
    const TextSpan(
      text: 'harkai',
      children: [
        TextSpan(
          text: '.',
          style: TextStyle(color: green),
        ),
      ],
    ),
    style: TextStyle(
      color: brandText,
      fontSize: size,
      height: 1,
      letterSpacing: -.04 * size,
      fontWeight: FontWeight.w700,
    ),
  );
}
