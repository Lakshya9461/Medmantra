import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/app_database.dart';
import '../../data/models/customer.dart';

class CartItem {
  final LocalProduct product;
  int quantity;
  double discount;
  Map<String, String>? h1Data;

  CartItem({
    required this.product,
    this.quantity = 1,
    this.discount = 0.0,
    this.h1Data,
  });

  double get grossPrice => (product.sellingPrice ?? 0.0) * quantity;
  double get netPrice => grossPrice - discount;
  double get gstAmount => netPrice * ((product.gstPercent ?? 0.0) / 100.0);
  double get lineTotal => netPrice + gstAmount;
}


class CartState {
  final List<CartItem> items;
  final double globalDiscount;
  final Customer? selectedCustomer;

  CartState({
    this.items = const [],
    this.globalDiscount = 0.0,
    this.selectedCustomer,
  });

  double get subtotal => items.fold(0, (sum, item) => sum + item.netPrice);
  double get gstTotal => items.fold(0, (sum, item) => sum + item.gstAmount);
  double get grandTotal {
    final total = (subtotal + gstTotal) - globalDiscount;
    return total < 0 ? 0 : total;
  }

  CartState copyWith({
    List<CartItem>? items,
    double? globalDiscount,
    Customer? selectedCustomer,
    bool clearCustomer = false,
  }) {
    return CartState(
      items: items ?? this.items,
      globalDiscount: globalDiscount ?? this.globalDiscount,
      selectedCustomer: clearCustomer ? null : (selectedCustomer ?? this.selectedCustomer),
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(CartState());

  void addItem(LocalProduct product) {
    final existingIndex = state.items.indexWhere((i) => i.product.id == product.id);
    if (existingIndex >= 0) {
      final updatedItems = List<CartItem>.from(state.items);
      updatedItems[existingIndex].quantity++;
      state = state.copyWith(items: updatedItems);
    } else {
      state = state.copyWith(items: [...state.items, CartItem(product: product)]);
    }
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }
    final updatedItems = state.items.map((i) {
      if (i.product.id == productId) {
        return CartItem(product: i.product, quantity: quantity, discount: i.discount, h1Data: i.h1Data);
      }
      return i;
    }).toList();
    state = state.copyWith(items: updatedItems);
  }

  void updateDiscount(String productId, double discount) {
    final updatedItems = state.items.map((i) {
      if (i.product.id == productId) {
        return CartItem(product: i.product, quantity: i.quantity, discount: discount, h1Data: i.h1Data);
      }
      return i;
    }).toList();
    state = state.copyWith(items: updatedItems);
  }

  void updateH1Data(String productId, Map<String, String> data) {
    final updatedItems = state.items.map((i) {
      if (i.product.id == productId) {
        return CartItem(product: i.product, quantity: i.quantity, discount: i.discount, h1Data: data);
      }
      return i;
    }).toList();
    state = state.copyWith(items: updatedItems);
  }

  void removeItem(String productId) {
    state = state.copyWith(items: state.items.where((i) => i.product.id != productId).toList());
  }

  void setGlobalDiscount(double discount) {
    state = state.copyWith(globalDiscount: discount);
  }

  void setCustomer(Customer? customer) {
    state = state.copyWith(selectedCustomer: customer, clearCustomer: customer == null);
  }

  void clear() {
    state = CartState();
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) => CartNotifier());
