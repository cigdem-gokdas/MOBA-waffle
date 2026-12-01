import 'package:flutter/material.dart';

import '../app/progress_store.dart';
import '../data/ingredient_catalog.dart';
import '../domain/models/ingredient.dart';
import '../domain/services/economy_service.dart';
import '../l10n/strings_tr.dart';
import '../widgets/coin_icon.dart';

/// Market: unlockable items by category. A plain route, so it can be opened
/// from the home screen now and from the results flow later.
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, required this.store});
  final ProgressStore store;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  static const _tabs = <(IngredientCategory, String)>[
    (IngredientCategory.fruit, Tr.catFruits),
    (IngredientCategory.topping, Tr.catToppings),
    (IngredientCategory.sauce, Tr.catSauces),
    (IngredientCategory.drink, Tr.catDrinks),
  ];

  bool _dialogOpen = false;

  Future<void> _onBuy(Ingredient item) async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final name = Tr.ingredientNames[item.id] ?? item.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(name: name, price: item.price),
    );
    _dialogOpen = false;
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await widget.store.purchase(item.id);
    if (outcome == PurchaseOutcome.alreadyOwned) return; // duplicate tap
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            outcome == PurchaseOutcome.success
                ? Tr.purchaseSuccess(name)
                : outcome == PurchaseOutcome.insufficientFunds
                ? Tr.insufficientBalance
                : Tr.purchaseFailed,
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF3DC),
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(8, 4, 8, 12),
          child: Column(
            children: [
              _Header(store: widget.store),
              TabBar(
                labelStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                labelColor: const Color(0xFF5A3418),
                indicatorColor: const Color(0xFF5A3418),
                tabs: [for (final t in _tabs) Tab(height: 48, text: t.$2)],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final t in _tabs)
                      _CategoryGrid(
                        store: widget.store,
                        category: t.$1,
                        onBuy: _onBuy,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.store});
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
            label: const Text(Tr.back, style: TextStyle(fontSize: 18)),
          ),
          const Expanded(
            child: Text(
              Tr.market,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
          ),
          ListenableBuilder(
            listenable: store,
            builder: (_, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CoinIcon(size: 28),
                const SizedBox(width: 6),
                Text(
                  '${store.coins} ${Tr.currencyName}',
                  key: const Key('market_coins'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.store,
    required this.category,
    required this.onBuy,
  });
  final ProgressStore store;
  final IngredientCategory category;
  final void Function(Ingredient) onBuy;

  @override
  Widget build(BuildContext context) {
    final items = IngredientCatalog.byCategory(category)
        .where((i) => !i.defaultUnlocked)
        .toList();
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) => GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 230,
          mainAxisExtent: 272,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) => _ItemCard(
          key: Key('card_${items[i].id}'),
          item: items[i],
          owned: store.progress.owns(items[i].id),
          affordable: store.coins >= items[i].price,
          onBuy: () => onBuy(items[i]),
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    super.key,
    required this.item,
    required this.owned,
    required this.affordable,
    required this.onBuy,
  });
  final Ingredient item;
  final bool owned;
  final bool affordable;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final name = Tr.ingredientNames[item.id] ?? item.id;
    final grey = !owned && !affordable;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            SizedBox(
              height: 92,
              width: double.infinity,
              child: Image.asset(
                item.assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image_not_supported),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: grey ? 0.4 : 1,
                  child: const CoinIcon(size: 20),
                ),
                const SizedBox(width: 4),
                Text(
                  '${item.price}',
                  key: Key('price_${item.id}'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: grey ? Colors.black38 : Colors.black87,
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (owned)
              Container(
                key: Key('owned_${item.id}'),
                height: 48,
                alignment: Alignment.center,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF2E9E4F),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  Tr.purchased,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  key: Key('buy_${item.id}'),
                  onPressed: affordable ? onBuy : null,
                  child: const Text(Tr.buy, style: TextStyle(fontSize: 18)),
                ),
              ),
              if (!affordable)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    Tr.insufficientBalance,
                    style: TextStyle(fontSize: 13, color: Color(0xFFB3261E)),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({required this.name, required this.price});
  final String name;
  final int price;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  bool _closed = false;

  void _close(bool result) {
    if (_closed) return; // a double tap must not pop twice
    _closed = true;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Text(
        Tr.purchaseConfirmFor(widget.name, widget.price),
        style: const TextStyle(fontSize: 18),
      ),
      actions: [
        TextButton(
          key: const Key('confirm_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => _close(false),
          child: const Text(Tr.cancel, style: TextStyle(fontSize: 18)),
        ),
        FilledButton(
          key: const Key('confirm_buy'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => _close(true),
          child: const Text(Tr.buy, style: TextStyle(fontSize: 18)),
        ),
      ],
    );
  }
}
