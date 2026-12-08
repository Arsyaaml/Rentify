import 'package:flutter/foundation.dart';
import '../constants/app_colors.dart';
import '../models/category_item.dart';
import '../models/product.dart';
import '../services/product_service.dart';

enum ProductSort { recommended, priceLow, priceHigh, rating }

class CatalogProvider extends ChangeNotifier {
  CatalogProvider({ProductService? productService})
      : _productService = productService ?? ProductService();

  final ProductService _productService;

  static const List<CategoryItem> categories = [
    CategoryItem(
      id: 'muncak',
      name: 'Muncak',
      kind: CategoryKind.muncak,
      color: AppColors.emerald,
      description: 'Carrier, trekking pole, headlamp, sleeping bag',
    ),
    CategoryItem(
      id: 'camping',
      name: 'Camping',
      kind: CategoryKind.camping,
      color: AppColors.orange,
      description: 'Tenda dome, matras, kompor & alat masak',
    ),
    CategoryItem(
      id: 'paket_hemat',
      name: 'Paket Hemat',
      kind: CategoryKind.paketHemat,
      color: AppColors.teal,
      description: 'Bundling lengkap lebih hemat untuk tim',
    ),
  ];

  List<Product> _products = ProductService.fallbackProducts;
  bool _isLoading = false;
  bool _isUsingSupabase = false;
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  ProductSort _sort = ProductSort.recommended;

  List<Product> get allProducts => _products;
  bool get isLoading => _isLoading;
  bool get isUsingSupabase => _isUsingSupabase;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  ProductSort get sort => _sort;

  List<Product> get featuredProducts {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _products.take(4).toList();
    return _products
        .where(
          (p) =>
              p.name.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q) ||
              p.brand.toLowerCase().contains(q),
        )
        .toList();
  }

  List<Product> get filteredProducts {
    final q = _searchQuery.trim().toLowerCase();
    final list = _products.where((p) {
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          p.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();

    switch (_sort) {
      case ProductSort.priceLow:
        list.sort((a, b) => a.pricePerDay.compareTo(b.pricePerDay));
        break;
      case ProductSort.priceHigh:
        list.sort((a, b) => b.pricePerDay.compareTo(a.pricePerDay));
        break;
      case ProductSort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case ProductSort.recommended:
        break;
    }
    return list;
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _productService.fetchProducts();
      _products = result.products;
      _isUsingSupabase = result.fromSupabase;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSort(ProductSort sort) {
    _sort = sort;
    notifyListeners();
  }

  Future<int> checkAvailableStock({
    required Product product,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _productService.checkAvailableStock(
      product: product,
      startDate: startDate,
      endDate: endDate,
    );
  }
}
