import 'package:flutter/material.dart';

void main() => runApp(const RentifyApp());

class C {
  static const primary = Color(0xFF31572C);
  static const secondary = Color(0xFF90A955);
  static const accent = Color(0xFFECF39E);
  static const background = Color(0xFFF8F9F5);
  static const text = Color(0xFF1F2937);
  static const muted = Color(0xFF778071);
  static const line = Color(0xFFE7EADF);
}

class RentifyApp extends StatelessWidget {
  const RentifyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rentify',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: C.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: C.primary,
        primary: C.primary,
        secondary: C.secondary,
        surface: Colors.white,
      ),
    ),
    home: const LoginPage(),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _hidePassword = true;

  void _login() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(builder: (_) => const DashboardPage()),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, size) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: size.maxHeight - 56),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BrandMark(),
                    const SizedBox(height: 38),
                    const Text(
                      'Welcome Back!',
                      style: TextStyle(
                        color: C.text,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sewa alat outdoor favoritmu dengan mudah.',
                      style: TextStyle(color: C.muted, height: 1.5),
                    ),
                    const SizedBox(height: 30),
                    const _Label('Email'),
                    const SizedBox(height: 8),
                    TextField(
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _input(
                        'nama@email.com',
                        Icons.mail_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _Label('Password'),
                    const SizedBox(height: 8),
                    TextField(
                      obscureText: _hidePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                      decoration: _input(
                        'Masukkan password',
                        Icons.lock_outline_rounded,
                        suffix: IconButton(
                          tooltip: _hidePassword
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: C.muted,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: C.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: _login,
                        style: FilledButton.styleFrom(
                          backgroundColor: C.primary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: C.primary.withOpacity(.22),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Login'),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: C.line)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            'atau masuk dengan',
                            style: TextStyle(
                              color: C.muted.withOpacity(.9),
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: C.line)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Text(
                          'G',
                          style: TextStyle(
                            color: Color(0xFF4285F4),
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        label: const Text(
                          'Continue with Google',
                          style: TextStyle(
                            color: C.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: C.line),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Belum punya akun?',
                          style: TextStyle(color: C.muted),
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                              color: C.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

InputDecoration _input(String hint, IconData icon, {Widget? suffix}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFA0A69B), fontSize: 14),
      prefixIcon: Icon(icon, color: C.secondary, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: C.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: C.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: C.secondary, width: 1.5),
      ),
    );

class _Label extends StatelessWidget {
  const _Label(this.value);
  final String value;
  @override
  Widget build(BuildContext context) => Text(
    value,
    style: const TextStyle(
      color: C.text,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: C.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.terrain_rounded, color: C.accent, size: 27),
      ),
      const SizedBox(width: 11),
      const Text(
        'Rentify',
        style: TextStyle(
          color: C.primary,
          fontWeight: FontWeight.w800,
          fontSize: 25,
          letterSpacing: -.7,
        ),
      ),
    ],
  );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _nav = 0;
  String _category = 'Camping';
  final Set<String> _favorites = {};

  static const categories = [
    _Category('Camping', Icons.cabin_rounded),
    _Category('Hiking', Icons.hiking_rounded),
    _Category('Muncak', Icons.landscape_rounded),
    _Category('Sports', Icons.sports_basketball_rounded),
    _Category('Equipment', Icons.backpack_rounded),
  ];
  static const products = [
    _Product(
      'Tenda Dome 4P',
      '4.8',
      '50.000',
      Icons.cabin_rounded,
      Color(0xFFE8EDDA),
    ),
    _Product(
      'Carrier 60L',
      '4.9',
      '35.000',
      Icons.backpack_rounded,
      Color(0xFFE9EEE4),
    ),
    _Product(
      'Sleeping Bag',
      '4.7',
      '25.000',
      Icons.bed_rounded,
      Color(0xFFF0EBDD),
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          _header(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Cari alat camping, hiking, olahraga...',
                      hintStyle: const TextStyle(color: C.muted, fontSize: 13),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: C.secondary,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: C.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: C.line),
                      ),
                    ),
                  ),
                ),
                const _PromoBanner(),
                const SizedBox(height: 25),
                _heading(context, 'Kategori'),
                const SizedBox(height: 14),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 13),
                    itemBuilder: (context, i) => _CategoryTile(
                      item: categories[i],
                      selected: _category == categories[i].name,
                      onTap: () =>
                          setState(() => _category = categories[i].name),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _heading(context, 'Popular Rental'),
                const SizedBox(height: 14),
                SizedBox(
                  height: 254,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, i) {
                      final item = products[i];
                      return _ProductCard(
                        item: item,
                        favorite: _favorites.contains(item.name),
                        onFavorite: () => setState(() {
                          if (!_favorites.add(item.name)) {
                            _favorites.remove(item.name);
                          }
                        }),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          NavigationBar(
            height: 68,
            selectedIndex: _nav,
            onDestinationSelected: (index) => setState(() => _nav = index),
            backgroundColor: Colors.white,
            indicatorColor: C.accent.withOpacity(.7),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'My Rental',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 15, 20, 4),
    child: Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, Alex 👋',
                style: TextStyle(
                  color: C.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Mau sewa alat apa hari ini?',
                style: TextStyle(color: C.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: C.line),
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: C.text,
              size: 21,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const CircleAvatar(
          radius: 21,
          backgroundColor: C.accent,
          child: Icon(Icons.person_rounded, color: C.primary),
        ),
      ],
    ),
  );
}

Widget _heading(BuildContext context, String title) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 20),
  child: Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: C.text,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const Text(
        'Lihat semua',
        style: TextStyle(
          color: C.primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  ),
);

class _PromoBanner extends StatelessWidget {
  const _PromoBanner();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Container(
      height: 174,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [C.primary, Color(0xFF527B3E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: C.primary.withOpacity(.17),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -44,
            child: Container(
              width: 175,
              height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(.07),
              ),
            ),
          ),
          Positioned(
            right: 11,
            bottom: -42,
            child: Icon(
              Icons.terrain_rounded,
              size: 155,
              color: C.accent.withOpacity(.2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 19, 16, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'OUTDOOR PICKS',
                    style: TextStyle(
                      color: C.accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Siap Muncak?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Sewa perlengkapan outdoor\ntanpa harus beli.',
                  style: TextStyle(
                    color: Color(0xFFE4EBDD),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: 34,
                  child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      backgroundColor: C.accent,
                      foregroundColor: C.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Explore Now'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Category {
  const _Category(this.name, this.icon);
  final String name;
  final IconData icon;
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final _Category item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 70,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: selected ? C.primary : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: selected ? C.primary : C.line),
            ),
            child: Icon(
              item.icon,
              color: selected ? C.accent : C.primary,
              size: 25,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? C.primary : C.muted,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Product {
  const _Product(this.name, this.rating, this.price, this.icon, this.color);
  final String name;
  final String rating;
  final String price;
  final IconData icon;
  final Color color;
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.item,
    required this.favorite,
    required this.onFavorite,
  });
  final _Product item;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) => Container(
    width: 205,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: C.line.withOpacity(.8)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF26351E).withOpacity(.045),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            Container(
              height: 132,
              width: double.infinity,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
              ),
              child: Center(
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.62),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    item.icon,
                    size: 48,
                    color: C.primary.withOpacity(.8),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: Colors.white.withOpacity(.94),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onFavorite,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 17,
                      color: favorite ? const Color(0xFFD45A50) : C.muted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: C.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFE5A82E),
                    size: 15,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    item.rating,
                    style: const TextStyle(color: C.muted, fontSize: 11),
                  ),
                  const Spacer(),
                  const Text(
                    'per hari',
                    style: TextStyle(color: C.muted, fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    color: C.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  children: [
                    const TextSpan(text: 'Rp'),
                    TextSpan(text: item.price),
                    const TextSpan(text: '/hari'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
