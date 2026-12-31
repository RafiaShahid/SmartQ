import 'package:flutter_riverpod/flutter_riverpod.dart';

// Holds the café cart as {menuItemId: quantity}
class CartNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => {};

  void increment(String itemId) {
    state = {...state, itemId: (state[itemId] ?? 0) + 1};
  }

  void decrement(String itemId) {
    final current = state[itemId] ?? 0;
    if (current <= 1) {
      final copy = {...state}..remove(itemId);
      state = copy;
    } else {
      state = {...state, itemId: current - 1};
    }
  }

  void clear() {
    state = {};
  }
}

final cartProvider = NotifierProvider<CartNotifier, Map<String, int>>(
  CartNotifier.new,
);
