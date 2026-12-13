  void _addToCart(Map<String, Object> item) {
    _saveUndo('Cart + ${item["name"]}');
    setState(() {
      final idx = _cart.indexWhere((c) => (c as Map)['name'] == item['name']);
      if (idx >= 0) { final m = _cart[idx] as Map; m['qty'] = ((m['qty'] as int?) ?? 1) + 1; }
      else { _cart.add({'name': item['name'], 'price': item['price'], 'qty': 1}); }
      _status = _t('कार्ट में जुड़ा: ${item["name"]}', 'Added to cart: ${item["name"]}');
    });
    _recordTrace('CART_ADD', '${item["name"]}');
    _savePermLog('CART + ${item["name"]}');
  }
      Card(color: Theme.of(context).colorScheme.secondaryContainer, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: Text(_offerText)),
        const SizedBox(width: 8),
        FilledButton.tonal(onPressed: () => setState(() => _screen = 3), child: Text('${_t("कार्ट", "Cart")} (${_cart.fold<int>(0, (s, x) => s + (((x as Map)['qty'] as int?) ?? 1))})')),
      ]))),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _screen == 0 ? 0 : (_screen == 3 ? 2 : (_screen == 5 ? 3 : 1)),
          onDestinationSelected: (i) => setState(() { _screen = i == 0 ? 0 : (i == 1 ? 2 : (i == 2 ? 3 : 5)); _openSettings = false; }),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home), label: _t('वेलकम', 'Welcome')),
            NavigationDestination(icon: const Icon(Icons.restaurant_menu), label: _t('मेन्यू', 'Menu')),
            NavigationDestination(icon: const Icon(Icons.shopping_cart), label: _t('कार्ट', 'Cart')),
            NavigationDestination(icon: const Icon(Icons.admin_panel_settings), label: _t('एडमिन', 'Admin')),
          ],
        ),
