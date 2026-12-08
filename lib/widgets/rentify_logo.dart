import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class RentifyLogo extends StatelessWidget {
  const RentifyLogo({
    super.key,
    this.showTagline = true,
    this.iconSize = 40,
  });

  final bool showTagline;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: EdgeInsets.all(iconSize * 0.23),
          child: CustomPaint(
            painter: _MountainPeakPainter(color: Colors.white),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Rentify',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.05,
              ),
            ),
            if (showTagline) ...[
              const SizedBox(height: 2),
              const Text(
                'Sewa alat outdoor',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _MountainPeakPainter extends CustomPainter {
  const _MountainPeakPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.82)
      ..lineTo(size.width * 0.36, size.height * 0.22)
      ..lineTo(size.width * 0.56, size.height * 0.62)
      ..lineTo(size.width * 0.72, size.height * 0.34)
      ..lineTo(size.width * 0.92, size.height * 0.82)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MountainPeakPainter oldDelegate) =>
      oldDelegate.color != color;
}
