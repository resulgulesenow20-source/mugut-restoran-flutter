import 'package:flutter/material.dart';

class MugtGelsinLogo extends StatelessWidget {
  final double fontSize;
  final bool inPill;
  final bool onDark;
  final bool showRestoranBadge;

  const MugtGelsinLogo({
    super.key,
    this.fontSize = 18,
    this.inPill = true,
    this.onDark = false,
    this.showRestoranBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        RichText(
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
              TextSpan(
                text: 'gelsin',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFFFD500), // Vibrant Brand Yellow
                  letterSpacing: -0.5,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
        if (showRestoranBadge) ...[
          SizedBox(width: fontSize * 0.35),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: fontSize * 0.32,
              vertical: fontSize * 0.15,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD500),
              borderRadius: BorderRadius.circular(fontSize * 0.3),
            ),
            child: Text(
              'RESTORAN',
              style: TextStyle(
                fontSize: fontSize * 0.46,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF2B0F6B),
                letterSpacing: 0.6,
                height: 1.0,
              ),
            ),
          ),
        ],
      ],
    );

    if (inPill) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize * 0.7,
          vertical: fontSize * 0.35,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF2B0F6B), // Deep Brand Purple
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
