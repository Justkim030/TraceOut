import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants/app_strings.dart';

class BrandLogo extends StatelessWidget {
  final bool isVertical;
  final bool showTagline;
  final double? fontSize;
  final double iconSize;

  const BrandLogo({
    super.key,
    this.isVertical = false,
    this.showTagline = false,
    this.fontSize,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    return isVertical
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: _buildLogoContent(context),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: _buildLogoContent(context),
          );
  }

  List<Widget> _buildLogoContent(BuildContext context) {
    return [
      Icon(Icons.house_siding, color: const Color(0xFF00BFFF), size: iconSize),
      const SizedBox(width: 8),
      Flexible(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Stay',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: fontSize ?? 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(
                text: 'Nest',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF00BFFF),
                  fontSize: fontSize ?? 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
      if (showTagline) ...[
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            AppStrings.tagline,
            style: GoogleFonts.poppins(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ),
      ],
    ];
  }
}