import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../pizza_pete_theme.dart';
import '../utils/pizza_parsers.dart';
import '../utils/app_locale.dart';
import '../services/pizza_api_service.dart';
import '../widgets/pizza_video_hero.dart';
import 'home_screen.dart' show websiteCatalog;

class WebsiteCart extends ChangeNotifier {
  WebsiteCart._();
  static final WebsiteCart instance = WebsiteCart._();
  final Map<int, int> quantities = {};
  final Map<int, Map<String, dynamic>> customItems = {};
  List<Map<String, dynamic>>? remoteCatalog;
  int _nextCustomId = -1;
  List<Map<String, dynamic>> get baseProducts => remoteCatalog ?? websiteCatalog;
  int get count => quantities.values.fold(0, (sum, value) => sum + value);
  List<Map<String, dynamic>> get products => [
    ...baseProducts.map((item) => Map<String, dynamic>.from(item)),
    ...customItems.values,
  ];
  double get total => quantities.entries.fold(0, (sum, entry) {
    final item = products.firstWhere(
      (product) => parseId(product['id']) == entry.key,
      orElse: () => <String, dynamic>{},
    );
    return sum + catalogPrice(item) * entry.value;
  });
  void addProduct(int id) {
    quantities[id] = (quantities[id] ?? 0) + 1;
    notifyListeners();
  }

  void addCustom(Map<String, dynamic> item, double price) {
    final id = _nextCustomId--;
    customItems[id] = {...item, 'id': id, 'price': price};
    quantities[id] = 1;
    notifyListeners();
  }

  void decrement(int id) {
    final quantity = quantities[id] ?? 0;
    if (quantity <= 1) {
      quantities.remove(id);
      customItems.remove(id);
    } else {
      quantities[id] = quantity - 1;
    }
    notifyListeners();
  }
  void clear() { quantities.clear(); customItems.clear(); notifyListeners(); }
  void useCatalog(List<Map<String, dynamic>> items) { remoteCatalog = items; notifyListeners(); }
}

String _imageAsset(Map item, [int index = 0]) {
  final value = catalogImage(item, index);
  if (value.startsWith('/images/')) return 'assets/images${value.substring(7)}';
  return 'assets/images/pizzas/${const ['margherita.jpg', 'diavola.jpg', 'capricciosa.jpg'][index % 3]}';
}

PopupMenuButton<String> _languageButton() => PopupMenuButton<String>(
  tooltip: PizzaPeteLocale.text('Language'),
  icon: const Icon(Icons.language),
  onSelected: PizzaPeteLocale.setLanguage,
  itemBuilder: (_) => const [
    PopupMenuItem(value: 'en', child: Text('English')),
    PopupMenuItem(value: 'fr', child: Text('Français')),
    PopupMenuItem(value: 'ar', child: Text('العربية')),
  ],
);

class WebsiteScaffold extends StatelessWidget {
  const WebsiteScaffold({
    super.key,
    required this.body,
    required this.currentRoute,
    this.title = "PIZZA PETE'S",
  });
  final Widget body;
  final String currentRoute;
  final String title;

  void _go(BuildContext context, String route) {
    Scaffold.of(context).closeDrawer();
    if (route == currentRoute) return;
    Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: PizzaPeteLocale.text('Open navigation'),
          icon: const Icon(Icons.menu),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w900,
          letterSpacing: .3,
        ),
      ),
      actions: [
        _languageButton(),
        IconButton(
          tooltip: PizzaPeteLocale.text('Shopping cart'),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => const WebsiteCartSheet(),
          ),
          icon: ValueListenableBuilder<int>(
            valueListenable: _cartCount,
            builder: (_, count, __) => Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
        ),
        IconButton(
          tooltip: PizzaPeteLocale.text('My account'),
          onPressed: () => Navigator.pushNamed(context, '/account'),
          icon: const Icon(Icons.person_outline),
        ),
      ],
    ),
    drawer: Drawer(
      child: Builder(
        builder: (drawerContext) => SafeArea(
          child: Column(
            children: [
              DrawerHeader(
                decoration: BoxDecoration(color: PizzaPeteTheme.ink),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    "PIZZA PETE'S",
                    style: TextStyle(
                      color: Colors.white,

                      fontFamily: 'Georgia',
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              _navItem(
                drawerContext,
                PizzaPeteLocale.text('Accueil'),
                Icons.home_outlined,
                '/',
              ),
              _navItem(
                drawerContext,
                PizzaPeteLocale.text('Notre menu'),
                Icons.restaurant_menu,
                '/menu',
              ),
              _navItem(
                drawerContext,
                PizzaPeteLocale.text('Créer ma pizza'),
                Icons.local_pizza_outlined,
                '/pizza-craft',
              ),
              _navItem(
                drawerContext,
                PizzaPeteLocale.text('Notre histoire'),
                Icons.auto_awesome_outlined,
                '/story',
              ),
              _navItem(
                drawerContext,
                PizzaPeteLocale.text('Mon compte'),
                Icons.person_outline,
                '/account',
              ),
              const Spacer(),
              _navItem(
                drawerContext,
                PizzaPeteLocale.text('Sign in / Create account'),
                Icons.login,
                '/auth',
              ),
            ],
          ),
        ),
      ),
    ),
    body: body,
  );

  Widget _navItem(
    BuildContext context,
    String label,
    IconData icon,
    String route,
  ) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    selected: currentRoute == route,
    onTap: () => _go(context, route),
  );
}

final ValueNotifier<int> _cartCount = ValueNotifier<int>(0);

void _notifyCart() => _cartCount.value = WebsiteCart.instance.count;

class WebsiteHomePage extends StatefulWidget {
  const WebsiteHomePage({super.key, this.scrollToStory = false});
  final bool scrollToStory;
  @override
  State<WebsiteHomePage> createState() => _WebsiteHomePageState();
}

class _WebsiteHomePageState extends State<WebsiteHomePage> {
  final _storyKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    if (widget.scrollToStory) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _storyKey.currentContext;
        if (target != null)
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 450),
          );
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PizzaPeteTheme.isDark
        ? const Color(0xFF090909)
        : PizzaPeteTheme.cream,
    body: Column(
      children: [
        SafeArea(
          bottom: false,
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: PizzaPeteTheme.isDark
                  ? const Color(0xFF090909)
                  : const Color(0xFFFFF8ED),
              border: Border(bottom: BorderSide(color: PizzaPeteTheme.border)),
            ),
            child: Row(
              children: [
                Text(
                  "PIZZA",
                  style: TextStyle(
                    color: PizzaPeteTheme.ink,

                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  "PETE'S",
                  style: TextStyle(
                    color: Color(0xFFF04435),

                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const Spacer(),
                _languageButton(),
                IconButton(
                  tooltip: PizzaPeteLocale.text('Navigation'),
                  onPressed: () => _openHomeNavigation(context),
                  icon: Icon(Icons.menu, color: PizzaPeteTheme.ink, size: 28),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PizzaVideoHero(
                  fullBleed: true,
                  onMenu: () => Navigator.pushNamed(context, '/menu'),
                  onCreate: () => Navigator.pushNamed(context, '/pizza-craft'),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 8,
                  ),
                  color: const Color(0xFF211712),
                  child: Text(
                    PizzaPeteLocale.text('FRESH INGREDIENTS  ✳  ITALIAN PASSION  ✳  REAL TASTE'),
                    textAlign: TextAlign.center,
                    style: TextStyle(

                      color: Colors.white,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
                _section(
                  key: _storyKey,
                  eyebrow: 'OUR PHILOSOPHY',
                  body:
                      'Chaque ingrédient a son importance. Nous sélectionnons des produits frais pour créer des pizzas généreuses, gourmandes et pleines de caractère.',
                  image: 'assets/images/pizzas/margherita.jpg',
                  action: 'EXPLORE OUR MENU',
                  onTap: () => Navigator.pushNamed(context, '/menu'),
                ),
                _ingredientsSection(context),
                _menuPreview(context),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 26),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF211712),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        PizzaPeteLocale.text('YOUR NEXT FAVORITE'),
                        style: TextStyle(
                          color: Color(0xFFEFA64C),

                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        PizzaPeteLocale.text('HUNGRY FOR MORE?'),
                        style: TextStyle(
                          color: Colors.white,

                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.w900,
                          fontSize: 30,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => Navigator.pushNamed(context, '/menu'),
                        child: Text(PizzaPeteLocale.text("LET'S ORDER  ↗")),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(bottom: 22),
                  child: Center(
                    child: Text(
                      PizzaPeteLocale.text("PIZZA PETE'S  ·  GOOD PIZZA. GOOD MOOD.  ·  © 2026"),
                      style: TextStyle(fontSize: 11, letterSpacing: .5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  void _openHomeNavigation(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: PizzaPeteTheme.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in const [
                ('Accueil', '/', Icons.home_outlined),
                ('Notre menu', '/menu', Icons.restaurant_menu),
                ('Créer ma pizza', '/pizza-craft', Icons.local_pizza_outlined),
                ('Notre histoire', '/story', Icons.auto_awesome_outlined),
                ('Mon compte', '/account', Icons.person_outline),
                ('Sign in / Create account', '/auth', Icons.login),
              ])
                ListTile(
                  leading: Icon(item.$3, color: PizzaPeteTheme.tomato),
                  title: Text(PizzaPeteLocale.text(item.$1)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    if (item.$2 == '/' && !widget.scrollToStory) return;
                    Navigator.pushNamed(context, item.$2);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({
    Key? key,
    required String eyebrow,
    required String body,
    required String image,
    required String action,
    required VoidCallback onTap,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth > 760;
      final copy = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(width: 27, height: 2, color: const Color(0xFFF04435)),
              const SizedBox(width: 12),
              Text(
                PizzaPeteLocale.text(eyebrow),
                style: TextStyle(
                  color: PizzaPeteTheme.isDark
                      ? const Color(0xFFD4C9BD)
                      : PizzaPeteTheme.muted,
                  letterSpacing: 3,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 27),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: PizzaPeteLocale.text('THE SECRET\nIS IN THE\n')),
                TextSpan(
                  text: PizzaPeteLocale.text('DETAILS.'),
                  style: TextStyle(color: Color(0xFFF04435)),
                ),
              ],
            ),
            style: TextStyle(
              color: PizzaPeteTheme.ink,
              fontSize: wide ? 74 : 52,
              height: .88,
              fontWeight: FontWeight.w900,
              letterSpacing: -2.5,
              fontFamily: 'Georgia',
            ),
          ),
          const SizedBox(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Text(
              PizzaPeteLocale.text(body),
              style: TextStyle(
                color: PizzaPeteTheme.isDark
                    ? const Color(0xFFAAA39C)
                    : PizzaPeteTheme.muted,
                fontSize: 14,
                height: 2,
              ),
            ),
          ),
          const SizedBox(height: 22),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(bottom: 12),
              foregroundColor: PizzaPeteTheme.ink,
            ),
            child: Text(
              '${PizzaPeteLocale.text(action)}   ↗',
              style: const TextStyle(
                letterSpacing: 1.5,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
      final visual = SizedBox(
        height: wide ? 510 : 370,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: wide ? 440 : 300,
              height: wide ? 440 : 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x44F04435)),
              ),
            ),
            Container(
              width: wide ? 480 : 330,
              height: wide ? 480 : 330,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0x22F04435),
                  style: BorderStyle.solid,
                ),
              ),
            ),
            Transform.rotate(
              angle: .07,
              child: Container(
                width: wide ? 400 : 285,
                height: wide ? 410 : 290,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0x33FFFFFF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x77000000),
                      blurRadius: 35,
                      offset: Offset(0, 20),
                    ),
                  ],
                ),
                child: Image.asset(image, fit: BoxFit.cover),
              ),
            ),
            Positioned(
              left: 4,
              bottom: 28,
              child: Text(
                PizzaPeteLocale.text('01 / FRESHNESS'),
                style: TextStyle(
                  color: const Color(0xFFF04435),

                  fontSize: 10,
                  letterSpacing: 3,
                ),
              ),
            ),
            Positioned(
              right: wide ? 4 : 0,
              top: 20,
              child: Image.asset(
                'assets/images/ingredients/basilic.png',
                width: 90,
                height: 90,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              right: wide ? -8 : 0,
              bottom: 44,
              child: Image.asset(
                'assets/images/ingredients/tomate.png',
                width: 82,
                height: 82,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      );
      return Container(
        key: key,
        color: PizzaPeteTheme.isDark
            ? const Color(0xFF0D0D0D)
            : PizzaPeteTheme.cream,
        padding: EdgeInsets.fromLTRB(
          wide ? 90 : 25,
          wide ? 115 : 75,
          wide ? 90 : 25,
          65,
        ),
        child: wide
            ? Row(
                children: [
                  Expanded(child: copy),
                  const SizedBox(width: 35),
                  Expanded(child: visual),
                ],
              )
            : Column(children: [copy, const SizedBox(height: 30), visual]),
      );
    },
  );

  Widget _ingredientsSection(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FRESHNESS IN MOTION',
          style: TextStyle(
            color: PizzaPeteTheme.tomato,

            fontWeight: FontWeight.w800,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'REAL FOOD. REAL MAGIC.',
          style: TextStyle(
            fontFamily: 'Georgia',

            fontWeight: FontWeight.w900,
            fontSize: 25,
          ),
        ),
        const SizedBox(height: 6),
        Text(PizzaPeteLocale.text('La fraîcheur prend vie, ingrédient après ingrédient.')),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/images/pizzas/margherita.jpg',
                height: 280,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Container(
                height: 280,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: .72),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                bottom: 14,
                child: Text(
                  PizzaPeteLocale.text('01 — SELECT     02 — PREPARE     03 — ENJOY'),
                  style: TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              for (final entry in const [
                ('assets/images/ingredients/tomate.png', Alignment(-.82, -.65)),
                ('assets/images/ingredients/basilic.png', Alignment(.8, -.65)),
                (
                  'assets/images/ingredients/mozzarella.png',
                  Alignment(.8, .58),
                ),
                ('assets/images/ingredients/olive.png', Alignment(-.8, .58)),
                ('assets/images/ingredients/champignon.png', Alignment(0, .83)),
              ])
                Align(
                  alignment: entry.$2,
                  child: Image.asset(
                    entry.$1,
                    width: 62,
                    height: 62,
                    fit: BoxFit.contain,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _menuPreview(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 30, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'THE GOOD STUFF',
          style: TextStyle(
            color: PizzaPeteTheme.tomato,

            fontWeight: FontWeight.w800,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
      Expanded(
              child: Text(
          PizzaPeteLocale.text('MADE TO MAKE YOU SMILE.'),
                style: TextStyle(
                  fontFamily: 'Georgia',

                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/menu'),
            child: Text(PizzaPeteLocale.text('VIEW FULL MENU ↗')),
            ),
          ],
        ),
        for (final item in const [
          {
            'name': 'Margherita',
            'desc': 'Tomate · Mozzarella · Basilic',
            'image': 'assets/images/pizzas/margherita.jpg',

          },
          {
            'name': 'Capricciosa',
            'desc': 'Une combinaison généreuse et savoureuse.',
            'image': 'assets/images/pizzas/capricciosa.jpg',
          },
          {
            'name': 'Berry Fizz',
            'desc': 'Une touche fruitée et rafraîchissante.',
            'image': 'assets/images/drinks/Berry Fizz.png',
          },
        ])
          Card(
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                Image.asset(
                  item['image']!,
                  width: 116,
                  height: 105,
                  fit: BoxFit.cover,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          PizzaPeteLocale.text(item['name']!),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(PizzaPeteLocale.text(item['desc']!)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class WebsiteMenuPage extends StatefulWidget {
  const WebsiteMenuPage({super.key});
  @override
  State<WebsiteMenuPage> createState() => _WebsiteMenuPageState();
}

class _WebsiteMenuPageState extends State<WebsiteMenuPage> {
  final _search = TextEditingController();
  String _category = 'all';
  final Set<int> _favorites = {};

  static const _categories = <String, String>{
    'all': 'TOUT',
    'pizzas': 'PIZZAS',
    'drinks': 'DRINKS',
    'extras': 'EXTRAS',
    'desserts': 'DESSERTS',
    'offers': 'OFFERS',
  };
  static const _sections = <(String, String, String, String)>[
    ('pizzas', '01', 'OUR SIGNATURES', 'La vera passione italiana.'),
    ('drinks', '02', 'FRESH MOMENTS', 'Une touche de fraîcheur.'),
    ('extras', '03', 'EXTRA LOVE', 'La petite touche en plus.'),
    ('desserts', '04', 'SWEET MOMENTS', 'Une fin délicieusement italienne.'),
    ('offers', '05', 'SPECIAL EXPERIENCES', 'Plus de plaisir à partager.'),
  ];

  static const _dark = Color(0xFF090706);
  static const _panel = Color(0xFF17110E);
  static const _gold = Color(0xFFE9BD70);
  static const _goldLight = Color(0xFFFFE5A5);
  static const _red = Color(0xFFEF5047);
  static const _cream = Color(0xFFF8EEE0);
  static const _muted = Color(0xFFA99D91);

  @override
  void initState() {
    super.initState();
    PizzaApiService().getCatalog().then((items) {
      final catalog = items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
      WebsiteCart.instance.useCatalog(catalog);
      if (mounted) setState(() {});
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _categoryOf(Map item) {
    final value = (item['category'] ?? '').toString().toLowerCase();
    return switch (value) {
      'pizza' => 'pizzas',
      'drink' => 'drinks',
      'dessert' => 'desserts',
      'extra' => 'extras',
      'offer' => 'offers',
      _ => value,
    };
  }

  List<Map<String, dynamic>> _productsFor(String category) {
    final query = _search.text.trim().toLowerCase();
    return WebsiteCart.instance.baseProducts.where((item) {
      final id = parseId(item['id']);
      final matchesCategory =
          _category == 'all' ||
          (_category == 'favorites'
              ? _favorites.contains(id)
              : _categoryOf(item) == _category);
      final matchesSearch =
          query.isEmpty ||
          '${PizzaPeteLocale.text(item['name'].toString())} ${PizzaPeteLocale.text(item['description'].toString())}'.toLowerCase().contains(
            query,
          );
      return matchesCategory && matchesSearch && _categoryOf(item) == category;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final visibleSections = _sections.where((section) {
      if (_category != 'all' &&
          _category != 'favorites' &&
          _category != section.$1)
        return false;
      return _productsFor(section.$1).isNotEmpty;
    }).toList();

    return Scaffold(
      backgroundColor: _dark,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _navbar(width),
            _hero(width),
            _intro(),
            _categoryBar(),
            _searchBar(),
            Padding(
              padding: EdgeInsets.fromLTRB(
                width < 600
                    ? 22
                    : width < 900
                    ? 5 * width / 100
                    : width * .08,
                20,
                width < 600
                    ? 22
                    : width < 900
                    ? 5 * width / 100
                    : width * .08,
                65,
              ),
              child: Column(
                children: [
                  for (final section in visibleSections)
                    _categorySection(section, width),
                  if (visibleSections.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Text(
                        'Aucun produit trouvé.',
                        style: TextStyle(color: _muted),
                      ),

                    ),
                ],
              ),
            ),
            _ending(),
          ],
        ),
      ),
    );
  }

  Widget _navbar(double width) => Container(
    constraints: const BoxConstraints(minHeight: 88),
    padding: EdgeInsets.symmetric(
      horizontal: width < 600 ? 18 : width * .07,
      vertical: 16,
    ),
    decoration: BoxDecoration(
      color: _dark.withValues(alpha: .96),
      border: Border(
        bottom: BorderSide(color: Colors.white.withValues(alpha: .09)),
      ),
    ),
    child: Row(
      children: [
        InkWell(
          onTap: () => Navigator.pushNamed(context, '/'),
          child: RichText(
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'Roboto Condensed',
                fontSize: 27,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.7,
                color: _cream,
              ),
              children: [
                TextSpan(text: 'PIZZA '),
                TextSpan(
                  text: "PETE'S",
                  style: TextStyle(color: _red),
                ),
              ],
            ),
          ),
        ),
        if (width >= 700) ...[
          const Spacer(),
          _navText(
            PizzaPeteLocale.text('Accueil'),
            () => Navigator.pushNamed(context, '/'),
          ),
          const SizedBox(width: 26),
          _navText(PizzaPeteLocale.text('Notre menu'), () {}, active: true),
          const SizedBox(width: 26),
          _navText(
            PizzaPeteLocale.text('Notre histoire'),
            () => Navigator.pushNamed(context, '/story'),
          ),
          const Spacer(),
        ] else
          const Spacer(),
        if (width >= 600) ...[
          _languageButton(),
          _headerAction(
            '♡',
            PizzaPeteLocale.text('Favoris'),
            _gold,
            () => setState(
              () => _category = _category == 'favorites' ? 'all' : 'favorites',
            ),
          ),
          const SizedBox(width: 7),
          _headerAction(
            '🛒',
            PizzaPeteLocale.text('Panier'),
            _gold,
            () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: _panel,
              builder: (_) => const WebsiteCartSheet(),
            ),
          ),
          const SizedBox(width: 7),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/auth'),
            child: Text(
              'MON COMPTE ↗',
              style: TextStyle(color: _gold, fontSize: 11, letterSpacing: 1),
            ),

          ),
        ] else ...[
          IconButton(
            tooltip: PizzaPeteLocale.text('Favoris'),
            onPressed: () => setState(
              () => _category = _category == 'favorites' ? 'all' : 'favorites',
            ),
            icon: const Icon(Icons.favorite_border, color: _gold),
          ),
          IconButton(
            tooltip: PizzaPeteLocale.text('Panier'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: _panel,
              builder: (_) => const WebsiteCartSheet(),
            ),
            icon: const Icon(Icons.shopping_bag_outlined, color: _gold),
          ),
          _languageButton(),
          IconButton(
            tooltip: PizzaPeteLocale.text('Sign in / Create account'),
            onPressed: () => Navigator.pushNamed(context, '/auth'),
            icon: const Icon(Icons.person_outline, color: _gold),
          ),
          IconButton(
            tooltip: PizzaPeteLocale.text('Open navigation'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              backgroundColor: _panel,
              builder: (sheetContext) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in const [
                      ('Accueil', '/'),
                      ('Notre menu', '/menu'),
                      ('Créer ma pizza', '/pizza-craft'),
                      ('Notre histoire', '/story'),
                      ('Sign in / Create account', '/auth'),
                    ])
                      ListTile(
                        title: Text(
                          PizzaPeteLocale.text(item.$1),
                          style: const TextStyle(color: _cream),
                        ),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          Navigator.pushNamed(context, item.$2);
                        },
                      ),
                  ],
                ),
              ),
            ),
            icon: const Icon(Icons.menu, color: _gold),
          ),
        ],
      ],
    ),
  );

  Widget _navText(String label, VoidCallback onTap, {bool active = false}) =>
      InkWell(
        onTap: onTap,
        child: Text(
          label,
          style: TextStyle(
            color: active ? _gold : const Color(0xFFC3B9AF),
            fontSize: 12,
          ),
        ),
      );

  Widget _headerAction(
    String icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      foregroundColor: color,
      side: BorderSide(color: _gold.withValues(alpha: .3)),
      backgroundColor: _panel,
    ),
    child: Text('$icon  ${PizzaPeteLocale.text(label)}', style: const TextStyle(fontSize: 11)),
  );

  Widget _hero(double width) {
    final mobile = width <= 600;
    final tablet = width <= 900;
    final heroHeight = mobile
        ? 850.0
        : tablet
        ? 950.0
        : (MediaQuery.sizeOf(context).height - 88).clamp(760.0, 950.0);
    return SizedBox(
      height: heroHeight,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(.6, -.2),
                  radius: 1.2,
                  colors: [_panel, _dark],
                ),
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _MenuGridPainter())),
          Padding(
            padding: EdgeInsets.fromLTRB(
              mobile ? 22 : width * .08,
              mobile ? 145 : 135,
              mobile ? 22 : width * .08,
              130,
            ),
            child: tablet
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      _heroCopy(mobile),
                      const SizedBox(height: 10),
                      Expanded(child: _heroPizza(mobile ? 390 : 520)),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: _heroCopy(false)),
                      const SizedBox(width: 35),
                      Expanded(child: _heroPizza(590)),
                    ],
                  ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: mobile
                ? 78
                : tablet
                ? 82
                : 78,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final tag in const ['FRESH ✦', 'ITALIAN ✦', 'DELICIOUS ✦'])
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: mobile ? 4 : 6),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: mobile ? 10 : 17,
                        vertical: mobile ? 7 : 10,
                      ),
                      decoration: BoxDecoration(
                        color: _dark.withValues(alpha: .72),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: _gold.withValues(alpha: .55)),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          color: _goldLight,
                          fontSize: mobile ? 8 : 10,
                          letterSpacing: mobile ? 1 : 2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: mobile ? 18 : 25,
            right: mobile ? 18 : 25,
            bottom: mobile ? 15 : 22,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final text in const [
                  'MADE WITH PASSION',
                  'AUTHENTIC ITALIAN TASTE',
                  'FRESH INGREDIENTS',
                ])
                  Expanded(
                    child: Text(
                      PizzaPeteLocale.text(text),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .5),
                        fontSize: mobile ? 7 : 9,
                        letterSpacing: mobile ? .5 : 1.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroCopy(bool mobile) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: mobile
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      Text(
        PizzaPeteLocale.text("✦ L'ART DE LA PIZZA ITALIENNE"),
        style: TextStyle(
          color: _gold,

          fontWeight: FontWeight.w700,
          letterSpacing: 2,
          fontSize: 11,
        ),
      ),
      const SizedBox(height: 18),
      Text(
        PizzaPeteLocale.text('TASTE\nTHE MAGIC.'),
        textAlign: mobile ? TextAlign.center : TextAlign.left,
        style: TextStyle(

          fontFamily: 'Roboto Condensed',
          fontSize: mobile ? 61 : 100,
          height: .9,
          fontWeight: FontWeight.w900,
          letterSpacing: -2,
          color: _cream,
        ),
      ),
      const SizedBox(height: 20),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(
          PizzaPeteLocale.text('Des ingrédients frais, des saveurs généreuses et une passion italienne dans chaque bouchée.'),
          textAlign: TextAlign.left,
          style: TextStyle(color: Color(0xFFB5A99E), fontSize: 14, height: 1.9),

        ),
      ),
      const SizedBox(height: 24),
      TextButton.icon(
        onPressed: () {
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 450),
          );
        },
        icon: const Icon(Icons.arrow_downward, size: 17),
        label: Text(PizzaPeteLocale.text('DÉCOUVRIR LE MENU')),
        style: TextButton.styleFrom(
          foregroundColor: _gold,
          textStyle: const TextStyle(fontSize: 11, letterSpacing: 2),
        ),
      ),
    ],
  );

  Widget _heroPizza(double size) => Center(
    child: SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * .95,
            height: size * .95,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _gold.withValues(alpha: .3)),
            ),
          ),
          Container(
            width: size * .9,
            height: size * .9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _red.withValues(alpha: .35),
                style: BorderStyle.solid,
              ),
            ),
          ),
          Container(
            width: size * .8,
            height: size * .8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEF662C).withValues(alpha: .14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEF662C).withValues(alpha: .22),
                  blurRadius: 55,
                  spreadRadius: 14,
                ),
              ],
            ),
          ),
          ClipOval(
            child: Container(
              width: size * .82,
              height: size * .82,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _gold.withValues(alpha: .25),
                  width: 5,
                ),
              ),
              child: Image.asset(
                'assets/images/pizzas/margherita.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _intro() => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      MediaQuery.sizeOf(context).width <= 600 ? 75 : 110,
      20,
      MediaQuery.sizeOf(context).width <= 600 ? 45 : 70,
    ),
    child: Column(
      children: [
        Text(
          PizzaPeteLocale.text('IL NOSTRO MENU'),
          style: TextStyle(
            color: _gold,

            fontWeight: FontWeight.w800,
            letterSpacing: 3,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          PizzaPeteLocale.text('DISCOVER OUR\nDELICIOUS WORLD.'),
          textAlign: TextAlign.center,
          style: TextStyle(

            fontFamily: 'Roboto Condensed',
            fontSize: MediaQuery.sizeOf(context).width <= 600 ? 48 : 76,
            height: 1,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFF5D58E),
            shadows: const [Shadow(color: Color(0x2EFFAA23), blurRadius: 25)],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          PizzaPeteLocale.text('Choisissez votre prochaine expérience gourmande.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 13, height: 1.8),

        ),
      ],
    ),
  );

  Widget _categoryBar() {
    final mobile = MediaQuery.sizeOf(context).width <= 600;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF00B0909),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: .06)),
          bottom: BorderSide(color: _gold.withValues(alpha: .15)),
        ),
      ),
      constraints: const BoxConstraints(minHeight: 58),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 12),
            for (final item in [
              ..._categories.entries,
              const MapEntry('favorites', 'FAVORITES'),
            ])
              Padding(
                padding: EdgeInsets.symmetric(horizontal: mobile ? 9 : 15),
                child: InkWell(
                  onTap: () => setState(() => _category = item.key),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        PizzaPeteLocale.text(item.value),
                        style: TextStyle(
                          color: _category == item.key ? _gold : _muted,
                          fontSize: mobile ? 9 : 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: mobile ? 1 : 2,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: 2,
                        width: _category == item.key ? 30 : 0,
                        color: _gold,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 25, 20, 12),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: _cream, fontSize: 13),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search, color: _gold, size: 22),
            hintText: PizzaPeteLocale.text('Rechercher un produit...'),
            hintStyle: const TextStyle(color: Color(0xFF80756C), fontSize: 13),
            filled: false,
            contentPadding: EdgeInsets.fromLTRB(5, 12, 5, 12),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0x80E9BD70)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _gold),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _categorySection(
    (String, String, String, String) section,
    double width,
  ) {
    final products = _productsFor(section.$1);
    final columns = width > 900
        ? 3
        : width > 600
        ? 2
        : 1;
    final horizontalGap = width > 900
        ? 32.0
        : width > 600
        ? 25.0
        : 0.0;
    final verticalGap = width > 900
        ? 45.0
        : width > 600
        ? 35.0
        : 32.0;
    final cardRatio = columns == 3
        ? .72
        : columns == 2
        ? .76
        : .78;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: width <= 600 ? 50 : 70),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: .09)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${section.$2}  /  ${PizzaPeteLocale.text(section.$3)}',
            style: const TextStyle(
              color: _gold,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            PizzaPeteLocale.text('THE ${section.$1.toUpperCase()}.'),
            style: TextStyle(
              fontFamily: 'Roboto Condensed',
              fontSize: width <= 600
                  ? 49
                  : width <= 900
                  ? 60
                  : 76,
              height: 1,
              fontWeight: FontWeight.w900,
              color: const Color(0xFFF5D58E),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            PizzaPeteLocale.text(section.$4),
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.8),
          ),
          const SizedBox(height: 42),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: horizontalGap,
              mainAxisSpacing: verticalGap,
              childAspectRatio: cardRatio,
            ),
            itemBuilder: (context, index) =>
                _productCard(products[index], index),
          ),
        ],
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> item, int index) {
    final id = parseId(item['id']);
    final favorite = _favorites.contains(id);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE8261B14), Color(0xF20F0B09)],
        ),
        border: Border.all(color: const Color(0x38DCAE53)),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white.withValues(alpha: .015),
                      gradient: const RadialGradient(
                        colors: [Color(0x26B95B26), Color(0x0417110E)],
                      ),
                    ),
                    child: Image.asset(
                      _imageAsset(item, index),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.local_pizza, color: _gold, size: 80),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: InkWell(
                    onTap: () => setState(
                      () =>
                          favorite ? _favorites.remove(id) : _favorites.add(id),
                    ),
                    child: Container(
                      width: 39,
                      height: 39,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xD90F0C0A),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .25),
                        ),
                      ),
                      child: Icon(
                        favorite ? Icons.favorite : Icons.favorite_border,
                        color: favorite
                            ? const Color(0xFFF05B61)
                            : Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 17, 5, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PizzaPeteLocale.text(item['name'].toString()).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Roboto Condensed',
                    color: _cream,
                    fontSize: 25,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 42,
                  child: Text(
                    PizzaPeteLocale.text(item['description'].toString()),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      height: 1.8,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: .13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${catalogPrice(item).toStringAsFixed(0)} DT',
                        style: const TextStyle(
                          fontFamily: 'Roboto Condensed',
                          color: _gold,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        WebsiteCart.instance.addProduct(id);
                        _notifyCart();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${PizzaPeteLocale.text(item['name'].toString())} ${PizzaPeteLocale.text('ajouté au panier')}'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                      child: Container(
                        width: 43,
                        height: 43,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _gold.withValues(alpha: .7),
                          ),
                        ),
                        child: const Icon(Icons.add, color: _gold, size: 24),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ending() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 110, horizontal: 20),
    decoration: const BoxDecoration(
      color: Color(0xFF100B09),
      border: Border(top: BorderSide(color: Color(0x26E9BD70))),
      gradient: RadialGradient(
        center: Alignment.bottomCenter,
        radius: 1.1,
        colors: [Color(0x333F1B12), Color(0xFF100B09)],
      ),
    ),
    child: Column(
      children: [
        Text(
          PizzaPeteLocale.text('YOUR ITALIAN MOMENT STARTS HERE'),
          style: TextStyle(color: _gold, fontSize: 10, letterSpacing: 4),
        ),
        const SizedBox(height: 25),
        Text(
          PizzaPeteLocale.text('GOOD FOOD.\nGOOD MOOD.'),
          textAlign: TextAlign.center,
          style: TextStyle(

            fontFamily: 'Roboto Condensed',
            fontSize: 76,
            height: .9,
            fontWeight: FontWeight.w900,
            color: _cream,
          ),
        ),
        const SizedBox(height: 35),
        OutlinedButton(
          onPressed: () => Navigator.pushNamed(context, '/auth'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _gold,
            side: const BorderSide(color: _gold),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            shape: const StadiumBorder(),
          ),
          child: Text(
            PizzaPeteLocale.text('ORDER YOUR FAVORITE  ↗'),
            style: TextStyle(fontSize: 11, letterSpacing: 2),
          ),

        ),
      ],
    ),
  );
}

class _MenuGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .035)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 75) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 75) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WebsiteCartSheet extends StatelessWidget {
  const WebsiteCartSheet({super.key});

  Future<void> _checkout(BuildContext context) async {
    final api = PizzaApiService();
    if (!await api.hasToken()) {
      if (context.mounted) {
        Navigator.pop(context);
        Navigator.pushNamed(context, '/auth');
      }
      return;
    }
    if (!context.mounted) return;
    final address = TextEditingController();
    final phone = TextEditingController();
    final form = GlobalKey<FormState>();
    final details = await showDialog<(String, String)>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(PizzaPeteLocale.text('Delivery details')),
      content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: address, decoration: InputDecoration(labelText: PizzaPeteLocale.text('Delivery address')), validator: (v) => (v == null || v.trim().isEmpty) ? PizzaPeteLocale.text('Required') : null),
        TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: PizzaPeteLocale.text('Delivery phone')), validator: (v) => (v == null || v.trim().isEmpty) ? PizzaPeteLocale.text('Required') : null),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(PizzaPeteLocale.text('Cancel'))), FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(dialogContext, (address.text.trim(), phone.text.trim())); }, child: Text(PizzaPeteLocale.text('Place order')))],
    ));
    if (details == null || !context.mounted) { address.dispose(); phone.dispose(); return; }
    final cart = WebsiteCart.instance;
    final products = cart.products;
    final lines = cart.quantities.entries.map((entry) {
      final item = products.firstWhere((p) => parseId(p['id']) == entry.key, orElse: () => <String, dynamic>{});
      final id = entry.key;
      return <String, dynamic>{'catalogId': id > 0 ? id : null, 'name': item['name'] ?? 'Custom pizza', 'quantity': entry.value, 'unitPrice': catalogPrice(item)};
    }).toList();
    try {
      await api.placeOrder(lines, deliveryAddress: details.$1, deliveryPhone: details.$2);
      cart.clear();
      if (context.mounted) { Navigator.pop(context); Navigator.pushNamed(context, '/account'); }
    } catch (error) {
      if (context.mounted && error is DioException && error.response?.statusCode == 401) {
        Navigator.pop(context);
        Navigator.pushNamed(context, '/auth');
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally { address.dispose(); phone.dispose(); }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        16,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: AnimatedBuilder(
        animation: WebsiteCart.instance,
        builder: (context, _) {
          final cart = WebsiteCart.instance;
          final products = cart.products;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'YOUR CART',
                      style: TextStyle(
                        fontFamily: 'Georgia',

                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (cart.count == 0)
                Padding(
                  padding: EdgeInsets.all(26),
                  child: Text(PizzaPeteLocale.text('Your cart is empty.')),
                )
              else ...[
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * .48,
                  child: ListView(
                    shrinkWrap: true,
                    children: cart.quantities.entries.map((entry) {
                      final item = products.firstWhere(
                        (product) => parseId(product['id']) == entry.key,
                        orElse: () => <String, dynamic>{},
                      );
                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            _imageAsset(item),
                            width: 54,
                            height: 54,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: Text(PizzaPeteLocale.text((item['name'] ?? 'Pizza').toString())),
                        subtitle: Text(
                          '${PizzaPeteLocalePrice.format(catalogPrice(item))}  ·  ${PizzaPeteLocale.text('Qty')} ${entry.value}',
                        ),
                        trailing: IconButton(
                          onPressed: () {
                            cart.decrement(entry.key);
                            _notifyCart();
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'TOTAL',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),

                    ),
                    Text(
                      PizzaPeteLocalePrice.format(cart.total),
                      style: TextStyle(
                        color: PizzaPeteTheme.tomato,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _checkout(context),
                    child: Text(PizzaPeteLocale.text('ORDER NOW  →')),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class WebsiteCraftPage extends StatefulWidget {
  const WebsiteCraftPage({super.key});
  @override
  State<WebsiteCraftPage> createState() => _WebsiteCraftPageState();
}

class _WebsiteCraftPageState extends State<WebsiteCraftPage> {
  bool _started = false;
  String _size = 'Medium', _dough = 'Classic', _sauce = 'Tomato';
  final Set<String> _ingredients = {'mozzarella'};
  static const _sizes = <String, double>{
    'Small': 12,
    'Medium': 16,
    'Large': 20,
  };
  static const _doughs = <String, double>{
    'Classic': 0,
    'Thin': 1,
    'Cheese crust': 3,
  };
  static const _sauces = <String, double>{
    'Tomato': 0,
    'Cream': 1.5,
    'Pesto': 2,
  };
  static const _ingredientsInfo = <String, (String, double, String)>{
    'mozzarella': ('Mozzarella', 2, 'assets/images/ingredients/mozzarella.png'),
    'champignon': ('Mushrooms', 2, 'assets/images/ingredients/champignon.png'),
    'olive': ('Olives', 1.5, 'assets/images/ingredients/olive.png'),
    'tomate': ('Tomatoes', 1.5, 'assets/images/ingredients/tomate.png'),
    'basilic': ('Fresh basil', 1, 'assets/images/ingredients/basilic.png'),
  };
  static const _positions = <String, List<Offset>>{
    'mozzarella': [
      Offset(30, 30),
      Offset(55, 23),
      Offset(72, 43),
      Offset(42, 55),
      Offset(25, 68),
      Offset(65, 72),
    ],
    'champignon': [Offset(25, 43), Offset(60, 35), Offset(48, 68)],
    'olive': [Offset(40, 25), Offset(70, 55), Offset(30, 75)],
    'tomate': [Offset(50, 30), Offset(25, 55), Offset(68, 70)],
    'basilic': [Offset(35, 45), Offset(65, 25), Offset(55, 75)],
  };
  double get _total =>
      _sizes[_size]! +
      _doughs[_dough]! +
      _sauces[_sauce]! +
      _ingredients.fold<double>(
        0,
        (sum, key) => sum + _ingredientsInfo[key]!.$2,
      );
  static const _cream = Color(0xFFFFF0D9);
  static const _orange = Color(0xFFF2A34A);
  static const _tomato = Color(0xFFD94B32);
  static const _panel = Color(0xFF211712);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF17100D),
    body: Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _CraftGlowPainter())),
        Positioned(
          top: 0,
          right: 8,
          child: SafeArea(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _languageButton(),
                IconButton(
                  tooltip: PizzaPeteLocale.text('Sign in / Create account'),
                  onPressed: () => Navigator.pushNamed(context, '/auth'),
                  icon: const Icon(Icons.person_outline, color: _cream),
                ),
                IconButton(
                  tooltip: PizzaPeteLocale.text('Open navigation'),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: _panel,
                    builder: (sheetContext) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final item in const [
                            ('Accueil', '/'),
                            ('Notre menu', '/menu'),
                            ('Créer ma pizza', '/pizza-craft'),
                            ('Notre histoire', '/story'),
                            ('Sign in / Create account', '/auth'),
                          ])
                            ListTile(
                              title: Text(
                                PizzaPeteLocale.text(item.$1),
                                style: const TextStyle(color: _cream),
                              ),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                if (item.$2 == '/pizza-craft') return;
                                Navigator.pushNamed(context, item.$2);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.menu, color: _cream),
                ),
              ],
            ),
          ),
        ),
        SafeArea(child: !_started ? _welcome() : _builder()),
      ],
    ),
  );

  Widget _welcome() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "PIZZA PETE'S EXPERIENCE",
              style: TextStyle(
                color: _orange,

                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              PizzaPeteLocale.text('Create Your Perfect Pizza'),
              textAlign: TextAlign.center,
              style: TextStyle(

                color: _cream,
                fontSize: 58,
                height: 1.05,
                fontWeight: FontWeight.w900,
                letterSpacing: -2,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              PizzaPeteLocale.text('Choose your dough, your sauce and your favorite ingredients. Your pizza, your rules.'),
              textAlign: TextAlign.center,
              style: TextStyle(

                color: Color(0xFFC7B5A5),
                fontSize: 16,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 34),
            FilledButton(
              onPressed: () => setState(() => _started = true),
              style: FilledButton.styleFrom(
                backgroundColor: _tomato,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 17,
                ),
                shape: const StadiumBorder(),
              ),
              child: Text(
                PizzaPeteLocale.text('START CREATING  →'),
                style: TextStyle(
                  letterSpacing: 1.4,

                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _builder() => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth > 1000;
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          wide ? constraints.maxWidth * .06 : 20,
          38,
          wide ? constraints.maxWidth * .06 : 20,
          50,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1300),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "PIZZA PETE'S",
                            style: TextStyle(
                              color: _orange,

                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            PizzaPeteLocale.text('Pizza Creator'),
                            style: TextStyle(
                              color: _cream,

                              fontSize: wide ? 58 : 40,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -2,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            PizzaPeteLocale.text('Build a pizza that is uniquely yours.'),
                            style: TextStyle(
                              color: Color(0xFFC7B5A5),

                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.refresh),
                      label: Text(PizzaPeteLocale.text('Reset')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _cream,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .2),
                        ),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 38),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _preview()),
                      const SizedBox(width: 32),
                      Expanded(child: _controls()),
                    ],
                  )
                else
                  Column(
                    children: [
                      _preview(),
                      const SizedBox(height: 24),
                      _controls(),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _preview() => Container(
    padding: const EdgeInsets.all(25),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x17FFFFFF), Color(0x08FFFFFF)],
      ),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: Colors.white.withValues(alpha: .12)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x4D000000),
          blurRadius: 45,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                PizzaPeteLocale.text('YOUR CREATION'),
                style: TextStyle(
                  color: _cream,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
            ),
            Text(
              PizzaPeteLocale.text('● LIVE PREVIEW'),
              style: TextStyle(
                color: const Color(0xFF7EE09A),

                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, box) {
            final size = (box.maxWidth - 20).clamp(220.0, 390.0);
            return SizedBox(
              height: size + 50,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: size * .78,
                      height: size * .78,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [
                            Color(0x30F2A34A),
                            Color(0x0FD94B32),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _orange.withValues(alpha: .12),
                            blurRadius: 45,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: size,
                      height: size,
                      child: ClipOval(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              _dough == 'Cheese crust'
                                  ? 'assets/images/craft/dough-cheese.jpeg'
                                  : 'assets/images/craft/dough-classic.jpeg',
                              fit: BoxFit.contain,
                            ),
                            Image.asset(
                              'assets/images/craft/sauce-${_sauce.toLowerCase()}.jpeg',
                              fit: BoxFit.contain,
                            ),
                            for (final key in _ingredients)
                              for (final point in _positions[key]!)
                                Positioned(
                                  left: size * (.14 + point.dx * .0072) - 19,
                                  top: size * (.14 + point.dy * .0072) - 19,
                                  width: key == 'mozzarella' ? 38 : 32,
                                  height: key == 'mozzarella' ? 38 : 32,
                                  child: Image.asset(
                                    _ingredientsInfo[key]!.$3,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 9,
          runSpacing: 9,
          children: ['${PizzaPeteLocale.text(_size)} ${PizzaPeteLocale.text('Pizza')}', '${PizzaPeteLocale.text(_dough)} ${PizzaPeteLocale.text('Dough')}', '${PizzaPeteLocale.text(_sauce)} ${PizzaPeteLocale.text('Sauce')}']
              .map(
                (text) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _orange.withValues(alpha: .08),
                    border: Border.all(color: _orange.withValues(alpha: .2)),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: Color(0xFFFFD49E),
                      fontSize: 11,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    ),
  );

  Widget _controls() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _optionSection(
        '01',
        'Choose your size',
        'Select your pizza size.',
        _sizes,
        _size,
        (value) => setState(() => _size = value),
      ),
      const SizedBox(height: 22),
      _optionSection(
        '02',
        'Choose your dough',
        'Start with your favorite base.',
        _doughs,
        _dough,
        (value) => setState(() => _dough = value),
      ),
      const SizedBox(height: 22),
      _optionSection(
        '03',
        'Choose your sauce',
        'Add the flavor you love.',
        _sauces,
        _sauce,
        (value) => setState(() => _sauce = value),
      ),
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .045),
          border: Border.all(color: Colors.white.withValues(alpha: .1)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tomato.withValues(alpha: .15),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '04',
                    style: TextStyle(
                      color: _orange,

                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        PizzaPeteLocale.text('Add your ingredients'),
                        style: TextStyle(
                          color: _cream,

                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        PizzaPeteLocale.text('Pick your favorite toppings.'),
                        style: TextStyle(
                          color: Color(0xFFC7B5A5),

                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (final entry in _ingredientsInfo.entries)
              _ingredientTile(entry.key, entry.value),
          ],
        ),
      ),
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF241710),
          border: Border.all(color: _orange.withValues(alpha: .22)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PizzaPeteLocale.text('YOUR TOTAL'),
                    style: TextStyle(
                      color: _orange,

                      letterSpacing: 2,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${_total.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      color: _cream,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: _addToCart,
              style: FilledButton.styleFrom(
                backgroundColor: _tomato,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
              ),
              child: Text(
                PizzaPeteLocale.text('ADD TO CART →'),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
              ),

            ),
          ],
        ),
      ),
    ],
  );

  Widget _optionSection(
    String number,
    String title,
    String description,
    Map<String, double> options,
    String selected,
    ValueChanged<String> onSelect,
  ) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .045),
      border: Border.all(color: Colors.white.withValues(alpha: .1)),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _tomato.withValues(alpha: .15),
                shape: BoxShape.circle,
              ),
              child: Text(
                number,
                style: const TextStyle(
                  color: _orange,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PizzaPeteLocale.text(title),
                    style: const TextStyle(
                      color: _cream,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    PizzaPeteLocale.text(description),
                    style: const TextStyle(
                      color: Color(0xFFC7B5A5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: options.entries.map((entry) {
            final active = selected == entry.key;
            return InkWell(
              onTap: () => onSelect(entry.key),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? _tomato.withValues(alpha: .16)
                      : Colors.white.withValues(alpha: .035),
                  border: Border.all(
                    color: active
                        ? _orange.withValues(alpha: .65)
                        : Colors.white.withValues(alpha: .14),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      PizzaPeteLocale.text(entry.key),
                      style: TextStyle(
                        color: active ? _cream : const Color(0xFFC7B5A5),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.value == 0
                          ? PizzaPeteLocale.text('Included')
                          : '+${entry.value.toStringAsFixed(2)} DT',
                      style: const TextStyle(color: _orange, fontSize: 11),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ),
  );

  Widget _ingredientTile(String key, (String, double, String) item) {
    final selected = _ingredients.contains(key);
    return InkWell(
      onTap: () => setState(
        () => selected ? _ingredients.remove(key) : _ingredients.add(key),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? _orange.withValues(alpha: .08)
              : Colors.white.withValues(alpha: .025),
          border: Border.all(
            color: selected
                ? _orange.withValues(alpha: .38)
                : Colors.white.withValues(alpha: .08),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Image.asset(item.$3, width: 45, height: 45, fit: BoxFit.contain),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.$1,
                style: const TextStyle(
                  color: _cream,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '+${item.$2.toStringAsFixed(2)} DT',
              style: const TextStyle(color: _orange, fontSize: 12),
            ),
            const SizedBox(width: 10),
            Icon(
              selected ? Icons.check_circle : Icons.add_circle_outline,
              color: selected ? _orange : const Color(0xFFC7B5A5),
            ),
          ],
        ),
      ),
    );
  }

  void _reset() => setState(() {
    _size = 'Medium';
    _dough = 'Classic';
    _sauce = 'Tomato';
    _ingredients
      ..clear()
      ..add('mozzarella');
  });
  void _addToCart() {
    WebsiteCart.instance.addCustom({
      'name': 'Your custom pizza',
      'description': '$_size · $_dough · $_sauce · ${_ingredients.join(', ')}',
      'imageUrl': '/images/pizzas/margherita.jpg',
    }, _total);
    _notifyCart();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(PizzaPeteLocale.text('Your pizza was added to the cart'))),
    );
    Navigator.pushNamed(context, '/menu');
  }
}

class _CraftGlowPainter extends CustomPainter {
  const _CraftGlowPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          const RadialGradient(
            colors: [Color(0x33D94B32), Color(0x00D94B32)],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .1, size.height * .15),
              radius: 430,
            ),
          );
    canvas.drawRect(Offset.zero & size, paint);
    final second = Paint()
      ..shader =
          const RadialGradient(
            colors: [Color(0x22F2A34A), Color(0x00F2A34A)],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .9, size.height * .8),
              radius: 460,
            ),
          );
    canvas.drawRect(Offset.zero & size, second);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PizzaPeteLocalePrice {
  static String format(double value) => '${value.toStringAsFixed(2)} DT';
}

class WebsiteAccountPage extends StatefulWidget {
  const WebsiteAccountPage({super.key});
  @override
  State<WebsiteAccountPage> createState() => _WebsiteAccountPageState();
}

class _WebsiteAccountPageState extends State<WebsiteAccountPage> {
  final _api = PizzaApiService();
  Future<List<dynamic>>? _orders;
  late Future<Map<String, dynamic>> _user;
  Uint8List? _avatarBytes;
  bool _photoBusy = false;
  String? _photoError;

  @override
  void initState() {
    super.initState();
    _user = _loadUser();
  }

  Future<Map<String, dynamic>> _loadUser() async {
    final user = await _api.getMe();
    _orders = user['role'] == 'CUSTOMER' ? _api.getMyOrders() : null;
    try {
      final bytes = await _api.getProfilePhoto();
      if (mounted) setState(() => _avatarBytes = bytes);
    } catch (_) {
      // Keep the initials avatar if the optional photo cannot be loaded.
    }
    return user;
  }

  Future<void> _refresh() async {
    setState(() => _user = _loadUser());
    await _user;
  }

  Future<void> _pickPhoto() async {
    if (_photoBusy) return;
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 86, maxWidth: 1400);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        setState(() => _photoError = PizzaPeteLocale.text('Photo must be under 5 MB.'));
        return;
      }
      setState(() { _photoBusy = true; _photoError = null; });
      await _api.uploadProfilePhoto(file);
      if (mounted) setState(() => _avatarBytes = bytes);
    } catch (error) {
      if (mounted) setState(() => _photoError = error.toString());
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _signOut() async {
    await _api.logout();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF100D0B),
    appBar: AppBar(
      backgroundColor: const Color(0xFF100D0B),
      foregroundColor: const Color(0xFFF7F1E8),
      title: const Text("PIZZA PETE'S", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
      actions: [_languageButton(), IconButton(onPressed: () => Navigator.pushNamed(context, '/'), icon: const Icon(Icons.home_outlined))],
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _user,
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (userSnapshot.hasError) return Center(child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock_outline, size: 46, color: Color(0xFFE5B96D)),
            const SizedBox(height: 14),
            Text(PizzaPeteLocale.text('Sign in to view your orders.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pushNamed(context, '/auth'), child: Text(PizzaPeteLocale.text('Sign in / Create account'))),
          ]),
        ));
        final user = userSnapshot.data!;
        final isCustomer = user['role'] == 'CUSTOMER';
        final isDriver = user['role'] == 'DELIVERY';
        final name = (user['fullName'] ?? '').toString();
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0x55D6A85F)),
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF302116), Color(0xFF171310)]),
                ),
                child: Row(children: [
                  Stack(children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor: const Color(0xFF3C2D20),
                      backgroundImage: _avatarBytes == null ? null : MemoryImage(_avatarBytes!),
                      child: _avatarBytes == null ? Text(name.isEmpty ? '✦' : name[0].toUpperCase(), style: const TextStyle(color: Color(0xFFF0C97F), fontSize: 30, fontWeight: FontWeight.bold)) : null,
                    ),
                    Positioned(right: -2, bottom: -2, child: IconButton.filled(onPressed: _photoBusy ? null : _pickPhoto, style: IconButton.styleFrom(backgroundColor: const Color(0xFFE3B96C), foregroundColor: const Color(0xFF21170F)), icon: _photoBusy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_a_photo_outlined, size: 18))),
                  ]),
                  const SizedBox(width: 18),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(PizzaPeteLocale.text('My account').toUpperCase(), style: const TextStyle(color: Color(0xFFE1B86F), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.6)),
                    const SizedBox(height: 7),
                    Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFFFF7EB), fontFamily: 'Georgia', fontWeight: FontWeight.bold, fontSize: 23)),
                    const SizedBox(height: 4),
                    Text(user['email']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFC9B9A7), fontSize: 12)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(onPressed: _photoBusy ? null : _pickPhoto, icon: const Icon(Icons.photo_library_outlined, size: 17), label: Text(PizzaPeteLocale.text(_avatarBytes == null ? 'Add profile photo' : 'Change profile photo'))),
                  ])),
                ]),
              ),
              if (_photoError != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_photoError!, style: const TextStyle(color: Color(0xFFFF8275)))),
              if (isDriver) Padding(padding: const EdgeInsets.only(top: 16), child: FilledButton.icon(onPressed: () => Navigator.pushNamed(context, '/delivery'), icon: const Icon(Icons.delivery_dining), label: Text(PizzaPeteLocale.text('Open delivery workspace')))),
              if (isCustomer) ...[
                const SizedBox(height: 26),
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(PizzaPeteLocale.text('YOUR ITALIAN SELECTION'), style: const TextStyle(color: Color(0xFFE1B86F), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)), const SizedBox(height: 6), Text(PizzaPeteLocale.text('Previous orders'), style: const TextStyle(color: Color(0xFFFFF7EB), fontFamily: 'Georgia', fontSize: 25, fontWeight: FontWeight.bold))])),
                  IconButton(onPressed: _refresh, tooltip: PizzaPeteLocale.text('Refresh order history'), icon: const Icon(Icons.refresh, color: Color(0xFFE1B86F))),
                ]),
                const SizedBox(height: 12),
                if (_orders == null) const Center(child: CircularProgressIndicator()) else FutureBuilder<List<dynamic>>(
                  future: _orders!,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
                    if (snapshot.hasError) return Text(PizzaPeteLocale.text('Could not load order history.'), style: const TextStyle(color: Colors.white70));
                    final orders = snapshot.data ?? [];
                    if (orders.isEmpty) return Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: const Color(0xFF1B1713), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0x332D231A))), child: Text(PizzaPeteLocale.text('You have no previous orders yet.'), style: const TextStyle(color: Color(0xFFD1C3B4))));
                    return Column(children: orders.map((raw) {
                      final order = Map<String, dynamic>.from(raw as Map);
                      final lines = (order['items'] as List? ?? []).map((line) => '${line['quantity']} × ${line['catalogName']}').join(' · ');
                      return Container(margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: const Color(0xFF1B1713), borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0x332D231A))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [Expanded(child: Text('#${order['id']}  ·  ${PizzaPeteLocale.text(order['status'].toString().replaceAll('_', ' '))}', style: const TextStyle(color: Color(0xFFE8C47D), fontWeight: FontWeight.bold))), Text('${order['totalPrice']} DT', style: const TextStyle(color: Color(0xFFFFF7EB), fontWeight: FontWeight.bold))]),
                        const SizedBox(height: 8), Text(lines, style: const TextStyle(color: Color(0xFFC9B9A7))),
                        const SizedBox(height: 7), Text(order['createdAt']?.toString() ?? '', style: const TextStyle(color: Color(0xFF938578), fontSize: 11)),
                      ]));
                    }).toList());
                  },
                ),
              ],
              const SizedBox(height: 22),
              OutlinedButton.icon(onPressed: _signOut, icon: const Icon(Icons.logout), label: Text(PizzaPeteLocale.text('Sign out'))),
            ],
          ),
        );
      },
    ),
  );
}
class WebsiteDeliveryPage extends StatefulWidget {
  const WebsiteDeliveryPage({super.key});
  @override
  State<WebsiteDeliveryPage> createState() => _WebsiteDeliveryPageState();
}

class _WebsiteDeliveryPageState extends State<WebsiteDeliveryPage> {
  final _api = PizzaApiService();
  late Future<List<dynamic>> _deliveries = _api.getDeliveryOrders();
  bool _busy = false;
  Future<void> _refresh() async => setState(() { _deliveries = _api.getDeliveryOrders(); });
  Future<void> _advance(int id, String status) async { setState(() => _busy = true); try { await _api.updateDeliveryStatus(id, status); await _refresh(); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); } finally { if (mounted) setState(() => _busy = false); } }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: const Color(0xFF11100E), appBar: AppBar(backgroundColor: const Color(0xFF11100E), foregroundColor: const Color(0xFFF7F3EE), title: Text(PizzaPeteLocale.text('Delivery workspace')), actions: [_languageButton(), IconButton(onPressed: () => Navigator.pushNamed(context, '/account'), icon: const Icon(Icons.person_outline))]), body: FutureBuilder<List<dynamic>>(future: _deliveries, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError) return Center(child: Text(PizzaPeteLocale.text('Could not load assigned deliveries.'), style: const TextStyle(color: Colors.white70)));
    final orders = snapshot.data ?? [];
    if (orders.isEmpty) return Center(child: Text(PizzaPeteLocale.text('No deliveries assigned yet.'), style: const TextStyle(color: Colors.white70)));
    return RefreshIndicator(onRefresh: _refresh, child: ListView(padding: const EdgeInsets.all(18), children: orders.map((raw) { final order = Map<String, dynamic>.from(raw as Map); final id = (order['id'] as num).toInt(); final status = order['status'].toString(); final next = status == 'READY' ? 'OUT_FOR_DELIVERY' : status == 'OUT_FOR_DELIVERY' ? 'DELIVERED' : null; final lines = (order['items'] as List? ?? []).map((line) => '${line['quantity']} × ${line['catalogName']}').join(' · '); return Card(color: const Color(0xFF211D19), margin: const EdgeInsets.only(bottom: 14), child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('#$id  ·  $status', style: const TextStyle(color: Color(0xFFFFD27F), fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 12), Text(order['deliveryAddress']?.toString() ?? '', style: const TextStyle(color: Colors.white)), Text(order['deliveryPhone']?.toString() ?? '', style: const TextStyle(color: Colors.white70)), const SizedBox(height: 8), Text(lines, style: const TextStyle(color: Color(0xFFD0CBC4))), if (next != null) Padding(padding: const EdgeInsets.only(top: 14), child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : () => _advance(id, next), child: Text(next == 'DELIVERED' ? PizzaPeteLocale.text('Mark delivered') : PizzaPeteLocale.text('Start delivery'))))) ]))); }).toList()));
  }));
}
