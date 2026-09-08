import 'package:flutter/material.dart';

class MugtGelsinLogo extends StatelessWidget {
  final double fontSize;
  final bool inPill;
  final bool onDark;
  final bool showRestoranBadge;

  const MugtGelsinLogo({
    super.key,
    this.fontSize = 20,
    this.inPill = false,
    this.onDark = false,
    this.showRestoranBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'mugt',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: (inPill || onDark) ? Colors.white : const Color(0xFF2B0F6B),
              letterSpacing: -0.5,
              height: 1.0,
            ),
          ),
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: SizedBox(width: 1),
          ),
          TextSpan(
            text: 'gelsin',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: (inPill || onDark) ? const Color(0xFFFFD500) : const Color(0xFFFFB800),
              letterSpacing: -0.5,
              height: 1.0,
            ),
          ),
        ],
      ),
    );

    if (inPill) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize * 0.7,
          vertical: fontSize * 0.35,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF2B0F6B),
          borderRadius: BorderRadius.circular(fontSize * 1.1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B0F6B).withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: textWidget,
      );
    }

    return textWidget;
  }
}
