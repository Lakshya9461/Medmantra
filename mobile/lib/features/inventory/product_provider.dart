import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../data/models/product.dart';
import '../../data/remote/api_client.dart';

part 'product_provider.g.dart';

@riverpod
class ProductList extends _$ProductList {
  String? _searchQuery;
  String? _category;
  String? _scheduleClassification;
  bool _lowStock = false;
  int _skip = 0;
  static const int _limit = 20;

  @override
  FutureOr<List<Product>> build() async {
    return _fetchProducts(isRefresh: true);
  }

  Future<List<Product>> _fetchProducts({bool isRefresh = false}) async {
    if (isRefresh) {
      _skip = 0;
    }
    final client = ref.read(apiClientProvider);
    final response = await client.getProducts(
      search: _searchQuery,
      category: _category,
      scheduleClassification: _scheduleClassification,
      lowStock: _lowStock,
      skip: _skip,
      limit: _limit,
    );
    
    if (isRefresh) {
      return response.items;
    } else {
      final currentList = state.value ?? [];
      return [...currentList, ...response.items];
    }
  }

  Future<void> fetchMore() async {
    if (state.isLoading || state.hasError) return;
    
    // Simplistic check for end of list could be added here if total is kept in state
    _skip += _limit;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchProducts());
  }

  void setSearchQuery(String? query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _refresh();
  }

  void setFilters({String? category, String? scheduleClassification, bool? lowStock}) {
    _category = category;
    _scheduleClassification = scheduleClassification;
    if (lowStock != null) _lowStock = lowStock;
    _refresh();
  }

  void _refresh() {
    state = const AsyncValue.loading();
    ref.invalidateSelf();
  }
}

@riverpod
Future<Product> productDetail(ProductDetailRef ref, String id) async {
  final client = ref.read(apiClientProvider);
  return client.getProduct(id);
}
