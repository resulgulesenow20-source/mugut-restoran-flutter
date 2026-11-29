import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Clean, Modern "Gelsin Restoran" Brand Logo (Mor & Sarı)
class GelsinLogo extends StatelessWidget {
  final double fontSize;
  final bool inPill;
  final bool onDark;
  final bool showRestoranBadge;
  final String suffixText;
  final bool allPurple;

  const GelsinLogo({
    super.key,
    this.fontSize = 20,
    this.inPill = false,
    this.onDark = false,
    this.showRestoranBadge = true,
    this.suffixText = 'sargyt',
    this.allPurple = false,
  });

  static const Color brandPurple = Color(0xFF531ABF);
  static const Color brandYellow = Color(0xFFFFD500);

  @override
  Widget build(BuildContext context) {
    final bool useDarkTheme = onDark || inPill;

    final Color gelsinColor = allPurple ? brandPurple : (useDarkTheme ? brandYellow : brandPurple);
    final Color restoranColor = allPurple ? brandPurple : brandYellow;

    final logoWidget = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'gelsin',
          style: GoogleFonts.nunito(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: gelsinColor,
            letterSpacing: -0.5,
          ),
        ),
        if (showRestoranBadge) ...[
          SizedBox(width: fontSize * 0.22),
          Text(
            suffixText,
            style: GoogleFonts.nunito(
              fontSize: fontSize * 0.94,
              fontWeight: FontWeight.w900,
              color: restoranColor,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ],
    );

    if (inPill) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize * 0.8,
          vertical: fontSize * 0.4,
        ),
        decoration: BoxDecoration(
          color: brandPurple,
          borderRadius: BorderRadius.circular(fontSize * 1.2),
          boxShadow: [
            BoxShadow(
              color: brandPurple.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: logoWidget,
      );
    }

    return logoWidget;
  }
}

// Alias for backwards compatibility
typedef MugtGelsinLogo = GelsinLogo;
