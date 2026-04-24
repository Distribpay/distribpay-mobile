import 'package:flutter/material.dart';

class ProfileTitle extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const ProfileTitle(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(left: 4, bottom: 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.70),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
