import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Displays the GreenSnap leaf logo with optional app title.
class GreenSnapLogo extends StatelessWidget {
  final double iconSize;
  final bool showTitle;
  final bool horizontal;
  final double titleFontSize;

  const GreenSnapLogo({
    super.key,
    this.iconSize = 56,
    this.showTitle = true,
    this.horizontal = false,
    this.titleFontSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor =
        isDark ? AppColors.darkTextPrimary : AppColors.darkGreen;

    final logoImage = Image.asset(
      AppAssets.leafLogo,
      width: iconSize,
      height: iconSize,
      fit: BoxFit.contain,
    );

    if (!showTitle) {
      return logoImage;
    }

    final titleWidget = Text(
      AppConstants.appName,
      style: TextStyle(
        fontSize: titleFontSize,
        fontWeight: FontWeight.w700,
        color: titleColor,
        letterSpacing: -0.3,
      ),
    );

    if (horizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          logoImage,
          const SizedBox(width: 8),
          titleWidget,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        logoImage,
        const SizedBox(height: 8),
        titleWidget,
      ],
    );
  }
}
