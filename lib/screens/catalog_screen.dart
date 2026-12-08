import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/rentify_search_bar.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const _filterLabels = ['Semua', 'Muncak', 'Camping', 'Paket Hemat'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final cart = context.watch<CartProvider>();
    final auth = context.watch<AuthProvider>();

    if (_searchController.text != catalog.searchQuery) {
      _searchController.value = TextEditingValue(
        text: catalog.searchQuery,
        selection: TextSelection.collapsed(offset: catalog.searchQuery.length),
      );
    }

    final products = catalog.filteredProducts;

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveProductGridSpec.maxContentWidth,
          ),
          child: Column(
            children: [
              Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Katalog Perlengkapan',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pilih alat sesuai kebutuhan petualanganmu',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Material(
                      color: AppColors.surfaceMuted,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CartScreen(),
                          ),
                        ),
                        customBorder: const CircleBorder(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.shopping_cart_outlined,
                            color: AppColors.textPrimary,
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                    if (cart.totalUnitCount > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.orange,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${cart.totalUnitCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: RentifySearchBar(
              controller: _searchController,
              onChanged: catalog.setSearchQuery,
              onClear: () => catalog.setSearchQuery(''),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: _filterLabels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final label = _filterLabels[index];
                final selected =
                    catalog.selectedCategory.toLowerCase() ==
                    label.toLowerCase();
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => catalog.selectCategory(label),
                  selectedColor: AppColors.primaryDark,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selected ? AppColors.primaryDark : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  showCheckmark: false,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
            child: Row(
              children: [
                Text(
                  '${products.length} perlengkapan tersedia',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                PopupMenuButton<ProductSort>(
                  initialValue: catalog.sort,
                  onSelected: catalog.setSort,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: ProductSort.recommended,
                      child: Text('Rekomendasi'),
                    ),
                    PopupMenuItem(
                      value: ProductSort.priceLow,
                      child: Text('Harga Terendah'),
                    ),
                    PopupMenuItem(
                      value: ProductSort.priceHigh,
                      child: Text('Harga Tertinggi'),
                    ),
                    PopupMenuItem(
                      value: ProductSort.rating,
                      child: Text('Rating Tertinggi'),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Urutkan',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryDark,
              onRefresh: catalog.loadProducts,
              child: products.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 80),
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 46,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(height: 10),
                        Center(
                          child: Text(
                            'Belum ada perlengkapan yang cocok',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final gridSpec = ResponsiveProductGridSpec.fromWidth(
                          constraints.maxWidth,
                        );
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: gridSpec.crossAxisCount,
                                crossAxisSpacing: gridSpec.spacing,
                                mainAxisSpacing: gridSpec.spacing,
                                childAspectRatio: gridSpec.childAspectRatio,
                              ),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final product = products[index];
                            return ProductCard(
                              product: product,
                              isWishlisted: wishlist.isWishlisted(product.id),
                              onToggleWishlist: () => wishlist.toggle(
                                product.id,
                                userId: auth.currentUserId,
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        ProductDetailScreen(product: product),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}
