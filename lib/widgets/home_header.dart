import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'rentify_logo.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.cartCount,
    required this.hasReminder,
    required this.onCartTap,
    required this.onNotificationTap,
  });

  final int cartCount;
  final bool hasReminder;
  final VoidCallback onCartTap;
  final VoidCallback onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          const Expanded(child: RentifyLogo()),
          _CircleActionButton(
            icon: Icons.shopping_cart_outlined,
            tooltip: 'Keranjang',
            badgeCount: cartCount,
            onTap: onCartTap,
          ),
          const SizedBox(width: 10),
          _CircleActionButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifikasi',
            showDot: hasReminder,
            onTap: onNotificationTap,
          ),
        ],
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
    this.showDot = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.surfaceMuted,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 42,
              height: 42,
              child: Tooltip(
                message: tooltip,
                child: Icon(
                  icon,
                  color: AppColors.textPrimary,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            top: -2,
            right: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              decoration: const BoxDecoration(
                color: AppColors.orange,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
          )
        else if (showDot)
          Positioned(
            top: 8,
            right: 9,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.orange,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surfaceMuted, width: 1.4),
              ),
            ),
          ),
      ],
    );
  }
}
