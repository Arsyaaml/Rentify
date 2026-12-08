import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/category_item.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.category,
    required this.onTap,
    this.isSelected = false,
  });

  final CategoryItem category;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? category.color : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: category.color,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(11),
                child: _buildCategoryIcon(category.kind),
              ),
              const SizedBox(height: 10),
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryIcon(CategoryKind kind) {
    switch (kind) {
      case CategoryKind.muncak:
        return CustomPaint(painter: _MuncakIconPainter());
      case CategoryKind.camping:
        return CustomPaint(painter: _CampingTentPainter());
      case CategoryKind.paketHemat:
        return const Icon(
          Icons.view_in_ar_rounded,
          color: Colors.white,
          size: 24,
        );
    }
  }
}

class _MuncakIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CampingTentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Crossed top poles + A-frame tent matching screenshot
    final outer = Path()
      ..moveTo(size.width * 0.42, size.height * 0.14)
      ..lineTo(size.width * 0.88, size.height * 0.84)
      ..lineTo(size.width * 0.12, size.height * 0.84)
      ..lineTo(size.width * 0.58, size.height * 0.14);
    canvas.drawPath(outer, paint);

    final door = Path()
      ..moveTo(size.width * 0.38, size.height * 0.84)
      ..lineTo(size.width * 0.50, size.height * 0.54)
      ..lineTo(size.width * 0.62, size.height * 0.84);
    canvas.drawPath(door, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
