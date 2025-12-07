import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/product.dart';
import '../services/product_api_service.dart';

class ProductListViewModel extends ChangeNotifier {
  final ProductApiService _apiService = ProductApiService();

  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  List<String> _categories = [];

  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _selectedCategory = 'All';

  // cart & wishlist
  final Box _cartBox = Hive.box('cart');
  final Box _wishlistBox = Hive.box('wishlist');

  final Set<int> _cartIds = {};
  final Set<int> _wishlistIds = {};

  List<Product> get products => _filteredProducts;
  List<String> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  int get cartCount => _cartIds.length;
  int get wishlistCount => _wishlistIds.length;

  List<Product> get cartItems =>
      _allProducts.where((p) => _cartIds.contains(p.id)).toList();

  List<Product> get wishlistItems =>
      _allProducts.where((p) => _wishlistIds.contains(p.id)).toList();

  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // load saved ids from hive
    _loadSavedIds();

    try {
      _allProducts = await _apiService.fetchProducts();
      _buildCategories();
      _applyFilters();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _loadSavedIds() {
    final List<dynamic> cartList = _cartBox.get('ids', defaultValue: <dynamic>[]);
    final List<dynamic> wishList =
    _wishlistBox.get('ids', defaultValue: <dynamic>[]);

    _cartIds
      ..clear()
      ..addAll(cartList.cast<int>());

    _wishlistIds
      ..clear()
      ..addAll(wishList.cast<int>());
  }

  Future<void> refresh() async {
    await loadProducts();
  }

  void _buildCategories() {
    final set = <String>{};
    for (var p in _allProducts) {
      set.add(p.category);
    }
    _categories = ['All', ...set];
  }

  void updateSearchQuery(String value) {
    _searchQuery = value;
    _applyFilters();
  }

  void updateCategory(String? value) {
    if (value == null) return;
    _selectedCategory = value;
    _applyFilters();
  }

  void _applyFilters() {
    List<Product> temp = List.from(_allProducts);

    if (_selectedCategory != 'All') {
      temp = temp.where((p) => p.category == _selectedCategory).toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      temp = temp.where((p) => p.title.toLowerCase().contains(query)).toList();
    }

    _filteredProducts = temp;
    notifyListeners();
  }

  // CART

  bool isInCart(Product p) => _cartIds.contains(p.id);

  void toggleCart(Product p) {
    if (_cartIds.contains(p.id)) {
      _cartIds.remove(p.id);
    } else {
      _cartIds.add(p.id);
    }
    _cartBox.put('ids', _cartIds.toList());
    notifyListeners();
  }

  // WISHLIST

  bool isInWishlist(Product p) => _wishlistIds.contains(p.id);

  void toggleWishlist(Product p) {
    if (_wishlistIds.contains(p.id)) {
      _wishlistIds.remove(p.id);
    } else {
      _wishlistIds.add(p.id);
    }
    _wishlistBox.put('ids', _wishlistIds.toList());
    notifyListeners();
  }
}
