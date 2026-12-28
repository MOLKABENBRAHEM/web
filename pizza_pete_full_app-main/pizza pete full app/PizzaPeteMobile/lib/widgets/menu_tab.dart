import 'package:flutter/material.dart';
import '../utils/pizza_parsers.dart';
import '../utils/app_locale.dart';
import '../pizza_pete_theme.dart';
import '../services/pizza_api_service.dart';
import 'pizza_builder_sheet.dart';

class MenuTab extends StatefulWidget {
  const MenuTab({
    super.key,
    required this.loading,
    required this.error,
    required this.catalog,
    required this.cart,
    required this.favorites,
    required this.onRetry,
    required this.onAdd,
    required this.onFavorite,
    required this.onAddCustom,
    this.localCatalog = false,
  });
  final bool loading;
  final String? error;
  final List catalog;
  final Map cart;
  final Set<int> favorites;
  final VoidCallback onRetry;
  final void Function(int catalogId) onAdd;
  final void Function(int catalogId) onFavorite;
  final void Function(Map<String, dynamic> item, double price) onAddCustom;
  final bool localCatalog;
  @override
  State<MenuTab> createState() => _MenuTabState();
}

class _MenuTabState extends State<MenuTab> {
  final _search = TextEditingController();
  String _category = 'All';
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  double _price(Map pizza) {
    final raw =
        pizza['price'] ??
        pizza['unitPrice'] ??
        pizza['basePrice'] ??
        pizza['amount'] ??
        pizza['prix'] ??
        (pizza['prix'] is Map ? pizza['prix']['amount'] : null) ??
        (pizza['price'] is Map ? pizza['price']['amount'] : null) ??
        0;
    return parsePrice(raw);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) return const Center(child: CircularProgressIndicator());
    if (widget.error != null)
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: widget.onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    final query = _search.text.trim().toLowerCase();
    final items = widget.catalog.where((raw) {
      if (raw is! Map) return false;
      final name = (raw['name'] ?? raw['title'] ?? '').toString().toLowerCase();
      final desc =
          (raw['description'] ?? raw['garnitures'] ?? raw['ingredients'] ?? '')
              .toString()
              .toLowerCase();
      final matchesSearch =
          query.isEmpty || name.contains(query) || desc.contains(query);
      var category = (raw['category'] ?? 'PIZZA').toString().toUpperCase();
      if (category == 'PIZZAS') category = 'PIZZA';
      if (category == 'DRINKS') category = 'DRINK';
      if (category == 'DESSERTS') category = 'DESSERT';
      if (category == 'EXTRAS') category = 'EXTRA';
      if (category == 'OFFERS') category = 'OFFER';
      final id = parseId(raw['id'] ?? raw['catalogId']);
      final matchesCategory =
          _category == 'All' ||
          (_category == 'Favorites' && widget.favorites.contains(id)) ||
          (_category == 'Pizzas' && category == 'PIZZA') ||
          (_category == 'Drinks' && category == 'DRINK') ||
          (_category == 'Desserts' && category == 'DESSERT') ||
          (_category == 'Extras' && category == 'EXTRA') ||
          (_category == 'Offers' && category == 'OFFER');
      return matchesSearch && matchesCategory;
    }).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        final columns = constraints.maxWidth >= 1260
            ? 3
            : constraints.maxWidth >= 760
            ? 2
            : 1;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _menuHero(context, constraints.maxWidth),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search pizzas',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (widget.localCatalog)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: PizzaPeteTheme.basil.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Showing the website menu. Connect the backend to place orders.',
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children:
                                  [
                                    'All',
                                    'Pizzas',
                                    'Drinks',
                                    'Extras',
                                    'Desserts',
                                    'Offers',
                                    'Favorites',
                                  ].map<Widget>((c) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(c),
                                        selected: c == _category,
                                        onSelected: (_) =>
                                            setState(() => _category = c),
                                      ),
                                    );
                                  }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => _openBuilder(context),
                          icon: const Icon(Icons.tune),
                          label: const Text('Build'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      _category == 'All'
                          ? PizzaPeteLocale.text('A taste of Italy')
                          : PizzaPeteLocale.text(_category),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Georgia',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      PizzaPeteLocale.text(
                        'Freshly made, with love and the finest ingredients.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    widget.catalog.isEmpty
                        ? 'No pizzas available yet.'
                        : 'No pizzas match your search.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _pizzaCard(context, items[index] as Map, index, wide),
                    childCount: items.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: wide ? 350 : 365,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _pizzaCard(BuildContext context, Map pizza, int index, bool wide) {
    final id = parseId(pizza['id'] ?? pizza['catalogId']);
    final name = (pizza['name'] ?? pizza['title'] ?? 'Pizza').toString();
    final description =
        (pizza['description'] ??
                pizza['garnitures'] ??
                pizza['ingredients'] ??
                '')
            .toString();
    final imageUrl = catalogImage(pizza, index);
    final imagePath = imageUrl.startsWith('/')
        ? 'assets/images${imageUrl.substring('/images'.length)}'
        : '';
    final image = PizzaApiService.resolveImageUrl(imageUrl);
    final quantity = parseId(widget.cart[id]);
    final rawCategory = (pizza['category'] ?? 'PIZZA').toString().toUpperCase();
    final isPizza = rawCategory == 'PIZZA' || rawCategory == 'PIZZAS';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                imagePath.isNotEmpty
                    ? Image.asset(
                        imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.network(
                          image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _PizzaPlaceholder(),
                        ),
                      )
                    : Image.network(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _PizzaPlaceholder(),
                      ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Chip(label: Text(isPizza ? 'MADE FRESH' : 'FRESH')),
                ),
                if (isPizza)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Material(
                      color: Colors.white.withValues(alpha: .92),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: widget.favorites.contains(id)
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        onPressed: () => widget.onFavorite(id),
                        icon: Icon(
                          widget.favorites.contains(id)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: PizzaPeteTheme.tomato,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (quantity > 0) Chip(label: Text('×$quantity')),
                  ],
                ),
                if (description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  PizzaPeteLocale.price(_price(pizza)),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: PizzaPeteTheme.tomato,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (isPizza)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openBuilder(context),
                          icon: const Icon(Icons.tune, size: 18),
                          label: Text(PizzaPeteLocale.text('Customize pizza')),
                        ),
                      ),
                    if (isPizza) const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => widget.onAdd(id),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(PizzaPeteLocale.text('Add')),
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

  Widget _menuHero(BuildContext context, double width) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: SizedBox(
      height: width < 420 ? 215 : 285,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/pizzas/margherita.jpg', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xE817110E), Color(0xAA17110E), Color(0x2217110E)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("✦  L'ART DE LA PIZZA ITALIENNE", style: TextStyle(color: PizzaPeteTheme.basil, letterSpacing: 1, fontWeight: FontWeight.w800, fontSize: 10)),
                const SizedBox(height: 9),
                const Text('TASTE\nTHE MAGIC.', style: TextStyle(color: Colors.white, fontFamily: 'Georgia', fontSize: 30, fontWeight: FontWeight.w900, height: 1.0)),
                const SizedBox(height: 9),
                const Text('Des ingrédients frais et une passion italienne.', style: TextStyle(color: Color(0xFFEADCCD), fontSize: 13)),
                const SizedBox(height: 13),
                const Text('FRESH  ✦  ITALIAN  ✦  DELICIOUS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: .7)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  void _openBuilder(BuildContext context) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PizzaBuilderPage(
        pizzas: widget.catalog
            .where(
              (p) =>
                  (p['category'] ?? 'PIZZA').toString().toUpperCase() ==
                  'PIZZA',
            )
            .map((p) => Map<String, dynamic>.from(p as Map))
            .toList(),
        onAdd: widget.onAddCustom,
      ),
    ),
  );
}

class _PizzaPlaceholder extends StatelessWidget {
  const _PizzaPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
    color: PizzaPeteTheme.surfaceLight,
    child: Center(
      child: Icon(Icons.local_pizza, size: 72, color: PizzaPeteTheme.tomato),
    ),
  );
}
