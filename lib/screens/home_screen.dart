import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_formatters.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/order_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/category_card.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/product_card.dart';
import '../widgets/rentify_search_bar.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateToCatalog,
    required this.onNavigateToOrders,
  });

  final ValueChanged<String?> onNavigateToCatalog;
  final VoidCallback onNavigateToOrders;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openProductDetail(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  void _openNotificationsSheet() {
    final orders = context.read<OrderProvider>();
    final reminders = orders.returnReminders;
    final reminderEnabled = context.read<AuthProvider>().reminderEnabled;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Notifikasi & Pengingat',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (!reminderEnabled)
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.notifications_off_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: Text('Pengingat pengembalian sedang nonaktif'),
                    subtitle: Text(
                      'Aktifkan kembali melalui halaman Profil.',
                    ),
                  )
                else if (reminders.isEmpty)
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.emerald,
                    ),
                    title: Text('Tidak ada jadwal pengembalian mendesak'),
                    subtitle: Text(
                      'Semua alat sewaan masih aman dalam masa sewa.',
                    ),
                  )
                else
                  ...reminders.map(
                    (order) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.orangeSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.alarm_rounded,
                          color: AppColors.orange,
                        ),
                      ),
                      title: Text(
                        'Pesanan ${order.orderCode}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        order.daysUntilReturn < 0
                            ? 'Terlambat ${order.daysUntilReturn.abs()} hari • Jatuh tempo ${AppFormatters.shortDate(order.endDate)}'
                            : 'Batas pengembalian ${AppFormatters.shortDate(order.endDate)}',
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onNavigateToOrders();
                        },
                        child: const Text('Lihat'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final cart = context.watch<CartProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final orders = context.watch<OrderProvider>();
    final auth = context.watch<AuthProvider>();

    final products = catalog.featuredProducts;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryDark,
        onRefresh: catalog.loadProducts,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: HomeHeader(
                cartCount: cart.totalUnitCount,
                hasReminder:
                    auth.reminderEnabled && orders.returnReminders.isNotEmpty,
                onCartTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CartScreen(),
                    ),
                  );
                },
                onNotificationTap: _openNotificationsSheet,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: RentifySearchBar(
                  controller: _searchController,
                  onChanged: catalog.setSearchQuery,
                  onSubmitted: (value) {
                    catalog.setSearchQuery(value);
                    widget.onNavigateToCatalog(null);
                  },
                  onClear: () => catalog.setSearchQuery(''),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: HeroBanner(
                  onStartRent: () => widget.onNavigateToCatalog('Semua'),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: Text(
                  'Kategori',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (int i = 0; i < CatalogProvider.categories.length; i++) ...[
                      Expanded(
                        child: CategoryCard(
                          category: CatalogProvider.categories[i],
                          onTap: () => widget.onNavigateToCatalog(
                            CatalogProvider.categories[i].name,
                          ),
                        ),
                      ),
                      if (i < CatalogProvider.categories.length - 1)
                        const SizedBox(width: 12),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pilihan untukmu',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => widget.onNavigateToCatalog('Semua'),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          'Lihat semua',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (catalog.isLoading && products.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              )
            else if (products.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 28,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 38,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Alat tidak ditemukan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Coba kata kunci lain seperti tenda, carrier, atau paket.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final gridSpec = ResponsiveProductGridSpec.fromWidth(
                      constraints.crossAxisExtent + 40,
                    );
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridSpec.crossAxisCount,
                        crossAxisSpacing: gridSpec.spacing,
                        mainAxisSpacing: gridSpec.spacing,
                        childAspectRatio: gridSpec.childAspectRatio,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = products[index];
                          return ProductCard(
                            product: product,
                            isWishlisted: wishlist.isWishlisted(product.id),
                            onToggleWishlist: () => wishlist.toggle(
                              product.id,
                              userId: auth.currentUserId,
                            ),
                            onTap: () => _openProductDetail(product),
                          );
                        },
                        childCount: products.length,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
