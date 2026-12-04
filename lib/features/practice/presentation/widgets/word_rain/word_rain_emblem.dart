import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';

/// Word Rain artwork: a sky-to-grass tile with falling drops and letters.
/// Drawn in code, so it scales from the Practice tile to the start page.
class WordRainEmblem extends StatelessWidget {
  static const sky = Color(0xFF38BDF8);
  static const skyLight = Color(0xFFE0F2FE);

  final double size;

  const WordRainEmblem({super.key, this.size = 56});

  Widget drop(double left, double top, double scale, double alpha) => Positioned(
      left: size * left,
      top: size * top,
      child: Icon(Icons.water_drop_rounded,
          size: size * scale, color: Colors.white.withValues(alpha: alpha)));

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [sky, AppColors.primary]),
          boxShadow: [
            BoxShadow(
                color: sky.withValues(alpha: 0.28),
                blurRadius: size * 0.2,
                offset: Offset(0, size * 0.06))
          ],
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            drop(0.14, 0.12, 0.22, 0.75),
            drop(0.62, 0.06, 0.18, 0.6),
            drop(0.42, 0.3, 0.16, 0.5),
            Positioned(
              left: 0,
              right: 0,
              bottom: size * 0.12,
              child: Text('Aa',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: size * 0.34,
                      fontWeight: FontWeight.w800,
                      height: 1)),
            ),
          ],
        ),
      );
}
