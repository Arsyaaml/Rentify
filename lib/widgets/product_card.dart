import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../models/product.dart';

class ResponsiveProductGridSpec {
  const ResponsiveProductGridSpec({
    required this.crossAxisCount,
    required this.childAspectRatio,
    required this.spacing,
  });

  final int crossAxisCount;
  final double childAspectRatio;
  final double spacing;

  static const double maxContentWidth = 1120;

  static ResponsiveProductGridSpec fromWidth(double width) {
    if (width >= 960) {
      return const ResponsiveProductGridSpec(
        crossAxisCount: 4,
        childAspectRatio: 0.80,
        spacing: 16,
      );
    }
    if (width >= 600) {
      return const ResponsiveProductGridSpec(
        crossAxisCount: 3,
        childAspectRatio: 0.78,
        spacing: 14,
      );
    }
    return const ResponsiveProductGridSpec(
      crossAxisCount: 2,
      childAspectRatio: 0.76,
      spacing: 12,
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.isWishlisted,
    required this.onToggleWishlist,
    required this.onTap,
  });

  final Product product;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(17),
                      ),
                      child: ProductImageView(
                        product: product,
                        padding: const EdgeInsets.all(2),
                      ),
                    ),
                    if (product.isPackage)
                      Positioned(
                        top: 9,
                        left: 9,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.teal,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Paket',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        elevation: 1,
                        shadowColor: Colors.black12,
                        child: InkWell(
                          onTap: onToggleWishlist,
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(6.5),
                            child: Icon(
                              isWishlisted
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 17,
                              color: isWishlisted
                                  ? AppColors.danger
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 33,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.star,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          product.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          ' (${product.reviewCount})',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: product.stock > 0
                                ? AppColors.emeraldSoft
                                : AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            product.stock > 0
                                ? 'Stok ${product.stock}'
                                : 'Habis',
                            style: TextStyle(
                              color: product.stock > 0
                                  ? AppColors.primaryDark
                                  : AppColors.danger,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: AppFormatters.rupiah(product.pricePerDay),
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const TextSpan(
                            text: '/hari',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductImageView extends StatelessWidget {
  const ProductImageView({
    super.key,
    required this.product,
    this.fallbackIconSize = 52,
    this.padding = const EdgeInsets.all(2),
    this.backgroundColor = AppColors.productImageBg,
  });

  final Product product;
  final double fallbackIconSize;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final assetPath = product.assetImage;
    final url = product.imageUrl;

    if (assetPath != null && assetPath.isNotEmpty) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        color: backgroundColor,
        padding: padding,
        child: SizedBox.expand(
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            alignment: Alignment.center,
            errorBuilder: (_, _, _) => _networkOrFallback(url),
          ),
        ),
      );
    }

    return _networkOrFallback(url);
  }

  Widget _networkOrFallback(String? url) {
    if (url != null && url.isNotEmpty) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        color: backgroundColor,
        padding: padding,
        child: SizedBox.expand(
          child: Image.network(
            url,
            fit: BoxFit.contain,
            alignment: Alignment.center,
            errorBuilder: (_, _, _) => ProductGearIllustration(
              product: product,
              iconSize: fallbackIconSize,
            ),
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return ProductGearIllustration(
                product: product,
                iconSize: fallbackIconSize,
              );
            },
          ),
        ),
      );
    }
    return ProductGearIllustration(
      product: product,
      iconSize: fallbackIconSize,
    );
  }
}

class ProductGearIllustration extends StatelessWidget {
  const ProductGearIllustration({
    super.key,
    required this.product,
    this.iconSize = 52,
  });

  final Product product;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color tint, Color bg) = switch (product.gearType) {
      'pole' => (
        Icons.hiking_rounded,
        const Color(0xFF263238),
        const Color(0xFFECEFE8),
      ),
      'tent' => (
        Icons.holiday_village_rounded,
        AppColors.orange,
        const Color(0xFFFDF2E9),
      ),
      'carrier' => (
        Icons.backpack_rounded,
        AppColors.primaryDark,
        const Color(0xFFE9F2EC),
      ),
      'sleeping' => (
        Icons.bedtime_rounded,
        const Color(0xFF1F6E5C),
        const Color(0xFFE9F3F0),
      ),
      'cook' => (
        Icons.local_fire_department_rounded,
        const Color(0xFFD97706),
        const Color(0xFFFEF6E7),
      ),
      'package' => (
        Icons.inventory_2_rounded,
        AppColors.teal,
        const Color(0xFFE6F4F5),
      ),
      'lamp' => (
        Icons.flashlight_on_rounded,
        const Color(0xFF334155),
        const Color(0xFFEDF0F3),
      ),
      _ => (
        Icons.terrain_rounded,
        AppColors.emerald,
        AppColors.productImageBg,
      ),
    };

    return Container(
      color: bg,
      child: Center(
        child: Container(
          width: iconSize + 28,
          height: iconSize + 28,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: iconSize, color: tint),
        ),
      ),
    );
  }
}
