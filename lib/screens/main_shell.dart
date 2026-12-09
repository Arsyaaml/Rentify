import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/supabase_config.dart';
import '../providers/auth_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/cost_model_provider.dart';
import '../providers/order_provider.dart';
import '../providers/wishlist_provider.dart';
import 'catalog_screen.dart';
import 'home_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'reset_password_screen.dart';
import 'wishlist_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  String? _syncedUserId;
  bool _openedRecoveryScreen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final userId = auth.currentUserId;
    if (_syncedUserId != userId) {
      _syncedUserId = userId;
      final isLoggedIn = auth.isLoggedIn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<OrderProvider>().loadOrders(userId);
        context.read<WishlistProvider>().load(userId: userId);
        final costModel = CostModelProvider.maybeRead(context);
        if (costModel == null) return;
        if (SupabaseConfig.isConfigured && !isLoggedIn) {
          costModel.resetUnauthenticated();
        } else {
          costModel.loadAndTrain();
        }
      });
    }

    if (auth.isPasswordRecovery && !_openedRecoveryScreen) {
      _openedRecoveryScreen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ResetPasswordScreen(),
          ),
        );
        if (mounted) {
          _openedRecoveryScreen = false;
        }
      });
    } else if (!auth.isPasswordRecovery) {
      _openedRecoveryScreen = false;
    }
  }

  void _openCatalog({String? category}) {
    if (category != null) {
      context.read<CatalogProvider>().selectCategory(category);
    }
    setState(() => _currentIndex = 1);
  }

  void _openOrders() {
    setState(() => _currentIndex = 2);
  }

  @override
  Widget build(BuildContext context) {
    final activeOrderCount = context.watch<OrderProvider>().activeOrderCount;

    final pages = [
      HomeScreen(
        onNavigateToCatalog: (category) => _openCatalog(category: category),
        onNavigateToOrders: _openOrders,
      ),
      const CatalogScreen(),
      const OrdersScreen(),
      WishlistScreen(onBrowseCatalog: () => _openCatalog(category: 'Semua')),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          elevation: 0,
          selectedItemColor: AppColors.emerald,
          unselectedItemColor: AppColors.textMuted,
          selectedFontSize: 11.5,
          unselectedFontSize: 11.5,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.search_rounded),
              activeIcon: Icon(Icons.search_rounded),
              label: 'Katalog',
            ),
            BottomNavigationBarItem(
              icon: _OrdersNavIcon(
                active: false,
                count: activeOrderCount,
              ),
              activeIcon: _OrdersNavIcon(
                active: true,
                count: activeOrderCount,
              ),
              label: 'Pesanan',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border_rounded),
              activeIcon: Icon(Icons.favorite_rounded),
              label: 'Wishlist',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersNavIcon extends StatelessWidget {
  const _OrdersNavIcon({
    required this.active,
    required this.count,
  });

  final bool active;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          active ? Icons.assignment_rounded : Icons.assignment_outlined,
        ),
        if (count > 0)
          Positioned(
            top: -5,
            right: -8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: const BoxDecoration(
                color: AppColors.orange,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  count > 9 ? '9+' : '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
