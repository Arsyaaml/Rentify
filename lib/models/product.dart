class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.pricePerDay,
    required this.stock,
    required this.rating,
    required this.reviewCount,
    this.imageUrl,
    this.assetImage,
    this.brand = 'Rentify Outdoor',
    this.isPackage = false,
    this.specs = const [],
    this.gearType = 'gear',
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final double pricePerDay;
  final int stock;
  final double rating;
  final int reviewCount;
  final String? imageUrl;
  final String? assetImage;
  final String brand;
  final bool isPackage;
  final List<String> specs;
  final String gearType;

  factory Product.fromJson(Map<String, dynamic> json) {
    final category = (json['category'] ?? json['category_name'] ?? 'Camping')
        .toString();
    final name = (json['name'] ?? json['title'] ?? 'Alat Outdoor').toString();
    final isPkg =
        json['is_package'] == true ||
        json['is_bundle'] == true ||
        category.toLowerCase().contains('paket');

    final rawSpecs = json['specs'] ?? json['specifications'];
    final specsList = <String>[];
    if (rawSpecs is List) {
      for (final item in rawSpecs) {
        specsList.add(item.toString());
      }
    } else if (rawSpecs is String && rawSpecs.isNotEmpty) {
      specsList.addAll(
        rawSpecs
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty),
      );
    }

    final rawImage = json['image_url']?.toString() ?? json['image']?.toString();
    final isAssetRef = rawImage != null && rawImage.startsWith('assets/');

    return Product(
      id: json['id'].toString(),
      name: name,
      category: category,
      description:
          (json['description'] ??
                  'Perlengkapan outdoor terawat, bersih, dan siap pakai.')
              .toString(),
      pricePerDay: _parseDouble(
        json['price_per_day'] ?? json['daily_price'] ?? json['price'],
        fallback: 25000,
      ),
      stock: _parseInt(json['stock'] ?? json['available_stock'], fallback: 5),
      rating: _parseDouble(json['rating'], fallback: 4.8),
      reviewCount: _parseInt(json['review_count'], fallback: 24),
      imageUrl: isAssetRef ? null : rawImage,
      assetImage:
          json['asset_image']?.toString() ??
          (isAssetRef ? rawImage : _inferAssetImage(name)),
      brand: (json['brand'] ?? 'Rentify Gear').toString(),
      isPackage: isPkg,
      specs: specsList,
      gearType: (json['gear_type'] ?? _inferGearType(name)).toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'price_per_day': pricePerDay,
      'stock': stock,
      'rating': rating,
      'review_count': reviewCount,
      'image_url': imageUrl,
      'asset_image': assetImage,
      'brand': brand,
      'is_package': isPackage,
      'specs': specs,
    };
  }

  static double _parseDouble(dynamic value, {double fallback = 0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  static String? _inferAssetImage(String? name) {
    final lower = (name ?? '').toLowerCase();
    if (lower.contains('paket') && lower.contains('muncak')) {
      return 'assets/images/Paket Muncak Pemula.jpg';
    }
    if (lower.contains('paket') &&
        (lower.contains('4') || lower.contains('keluarga'))) {
      return 'assets/images/Paket Camping Keluarga 4 Orang.jpg';
    }
    if (lower.contains('paket') && lower.contains('camping')) {
      return 'assets/images/Paket Camping 2 Orang.jpg';
    }
    if (lower.contains('trekking') || lower.contains('pole')) {
      return 'assets/images/Trekking Pole Carbon.jpg';
    }
    if (lower.contains('tenda') || lower.contains('tent')) {
      return 'assets/images/Tenda Dome 4 Orang.jpg';
    }
    if (lower.contains('carrier') || lower.contains('tas')) {
      return 'assets/images/Carrier Eiger 60L.jpg';
    }
    if (lower.contains('sleeping')) {
      return 'assets/images/Sleeping Bag Polar.jpg';
    }
    if (lower.contains('matras')) {
      return 'assets/images/Matras Aluminium.jpg';
    }
    if (lower.contains('kompor')) {
      return 'assets/images/Kompor Portable.jpg';
    }
    if (lower.contains('cookset') || lower.contains('nesting')) {
      return 'assets/images/Cookset Nesting.jpg';
    }
    if (lower.contains('headlamp') || lower.contains('lampu')) {
      return 'assets/images/Headlamp Petzl.jpg';
    }
    if (lower.contains('jas hujan') || lower.contains('poncho')) {
      return 'assets/images/Jas Hujan Poncho.jpg';
    }
    if (lower.contains('sepatu')) {
      return 'assets/images/Sepatu Gunung.webp';
    }
    return null;
  }

  static String _inferGearType(String? name) {
    final lower = (name ?? '').toLowerCase();
    if (lower.contains('pole') || lower.contains('trekking')) return 'pole';
    if (lower.contains('tenda') || lower.contains('tent')) return 'tent';
    if (lower.contains('carrier') || lower.contains('tas')) return 'carrier';
    if (lower.contains('sleeping') || lower.contains('matras')) {
      return 'sleeping';
    }
    if (lower.contains('kompor') || lower.contains('nesting')) return 'cook';
    if (lower.contains('paket')) return 'package';
    if (lower.contains('headlamp') || lower.contains('lampu')) return 'lamp';
    return 'gear';
  }
}
