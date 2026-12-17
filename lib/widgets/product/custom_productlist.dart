import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:junubullion/providers/cart_provider.dart';
import 'package:junubullion/providers/convert_to_physical_provider.dart';
import 'package:junubullion/providers/exclusive_product_provider.dart';
import 'package:junubullion/providers/currency_provider.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/screens/product/product_details.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:junubullion/widgets/home/custom_drawer.dart';
import 'package:junubullion/widgets/home/custom_appbar.dart';
import 'package:junubullion/widgets/investment_popup.dart';
import 'package:provider/provider.dart';

class ProductListScreen extends StatefulWidget {
  final String title;
  final bool isEmbedded;
  final ScrollController scrollController;
  final Future<void> Function()? onRefresh;

  final int initialCategoryIndex;

  const ProductListScreen({
    super.key,
    this.title = 'Our Products',
    this.isEmbedded = false,
    required this.scrollController,
    this.onRefresh,
    this.initialCategoryIndex = 0,
  });

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  static const int _pageSize = 6;

  late int _selectedCategoryIndex;

  String? _lastCurrency;
  String? _lastUnit;

  int _displayCount = _pageSize;
  bool _isLoadingMore = false;

  // int _displayCount = 6;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<String> _categories = [
    'All Items',
    'Gold Coin',
    'Gold Bar',
    'Silver Coin',
    'Silver Bar',
  ];

  final List<String> _endpoints = [
    'exclusive-products',
    'gold-coins',
    'gold-bars',
    'silver-coins',
    'silver-bars',
  ];

  double? _selectedWeightGrams;

  double _roundWeight(double g) => (g * 1000).round() / 1000;

  double _weightInGrams(Map product) {
    final weight = double.tryParse('${product['weight'] ?? 0}') ?? 0;
    final unit = (product['weight_unit'] ?? 'gram')
        .toString()
        .trim()
        .toLowerCase();

    switch (unit) {
      case 'kg':
      case 'kilogram':
      case 'kilograms':
        return weight * 1000;
      case 'toz':
      case 'troy_ounce':
      case 'troy_ounces':
      case 'oz':
        return weight * 31.1035;
      default: // gram, grams, g
        return weight;
    }
  }

  bool _sameWeight(double a, double b) => (a - b).abs() < 0.0005;

  List<double> _availableWeights(List<dynamic> products) {
    final set = <double>{};
    for (final p in products) {
      if (p is! Map) continue;
      final w = _roundWeight(_weightInGrams(p));
      if (w > 0) set.add(w);
    }
    return set.toList()..sort();
  }

  String _weightLabel(double g) {
    final s = g == g.roundToDouble() ? g.toInt().toString() : g.toString();
    return '$s gm';
  }

  @override
  void initState() {
    super.initState();

    _selectedCategoryIndex = widget.initialCategoryIndex.clamp(
      0,
      _categories.length - 1,
    );

    widget.scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchProducts();
      }
    });
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final currencyProvider = context.watch<CurrencyProvider>();

    if (_lastCurrency == currencyProvider.selectedCurrency &&
        _lastUnit == currencyProvider.selectedUnit) {
      return;
    }

    _lastCurrency = currencyProvider.selectedCurrency;
    _lastUnit = currencyProvider.selectedUnit;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchProducts();
      }
    });
  }

  Future<void> _fetchProducts() async {
    final currencyProvider = context.read<CurrencyProvider>();
    final productProvider = context.read<ExclusiveProductProvider>();

    final endpoint = _endpoints[_selectedCategoryIndex];

    log(
      '🛍️ FETCH PRODUCTS -> '
      'category=${_categories[_selectedCategoryIndex]} '
      'endpoint=$endpoint '
      'currency=${currencyProvider.selectedCurrency} '
      'unit=${currencyProvider.selectedUnit}',
    );

    await productProvider.fetchProducts(
      endpoint: endpoint,
      currency: currencyProvider.selectedCurrency,
      unit: currencyProvider.selectedUnit,
      showLoader: true,
    );
  }

  bool _hasMore() {
    final products = context.read<ExclusiveProductProvider>().products;
    return _displayCount < _filterProducts(products).length;
  }

  void _onScroll() {
    final controller = widget.scrollController;

    if (!controller.hasClients || _isLoadingMore) return;

    // Within 200px of the bottom
    if (controller.position.extentAfter < 200 && _hasMore()) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    setState(() => _isLoadingMore = true);

    // Short pause so the loader is visible
    await Future.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;

    setState(() {
      _displayCount += _pageSize;
      _isLoadingMore = false;
    });
  }

  Future<void> _changeCategory(int index) async {
    if (_selectedCategoryIndex == index) {
      return;
    }

    log(
      '🔄 CATEGORY CHANGE -> '
      '${_categories[_selectedCategoryIndex]} '
      '→ ${_categories[index]}',
    );

    setState(() {
      _selectedCategoryIndex = index;
      _selectedWeightGrams = null; // new
      _displayCount = _pageSize;
    });

    await _fetchProducts();
  }

  List<dynamic> _filterProducts(List<dynamic> products) {
    final query = _searchQuery.trim().toLowerCase();
    // "0.1gram", "0.1 gram", "0.1 gm" -> compared without spaces
    final compactQuery = query.replaceAll(RegExp(r'\s+'), '');

    return products.where((product) {
      if (product is! Map) return false;

      // Weight filter
      if (_selectedWeightGrams != null) {
        final w = _roundWeight(_weightInGrams(product));
        if (!_sameWeight(w, _selectedWeightGrams!)) return false;
      }

      // Search filter
      if (query.isEmpty) return true;

      final name = product['name']?.toString().toLowerCase() ?? '';
      final brand = product['brand']?.toString().toLowerCase() ?? '';
      final metalType = product['metal_type']?.toString().toLowerCase() ?? '';
      final weight = product['weight']?.toString().toLowerCase() ?? '';
      final weightUnit = product['weight_unit']?.toString().toLowerCase() ?? '';

      // Combined strings so "0.1gram" and "0.1 gram" both match
      final weightText = '$weight$weightUnit'; // e.g. "0.1gram"
      final grams = _roundWeight(_weightInGrams(product));
      final gramsText = grams == grams.roundToDouble()
          ? grams.toInt().toString()
          : grams.toString();
      final gramAliases =
          '${gramsText}gram ${gramsText}grams ${gramsText}gm ${gramsText}g';

      final compactName = name.replaceAll(RegExp(r'\s+'), '');

      return name.contains(query) ||
          compactName.contains(compactQuery) ||
          brand.contains(query) ||
          metalType.contains(query) ||
          weight.contains(query) ||
          weightUnit.contains(query) ||
          weightText.contains(compactQuery) ||
          gramAliases.contains(compactQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final currencyProvider = context.watch<CurrencyProvider>();
    final productProvider = context.watch<ExclusiveProductProvider>();

    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    if (productProvider.isLoading) {
      return Container(
        color: const Color(0xFFFAFAFA),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final String expectedEndpoint = _endpoints[_selectedCategoryIndex];
    if (productProvider.currentEndpoint != expectedEndpoint) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fetchProducts();
      });
    }

    final List<double> availableWeights = _availableWeights(
      productProvider.products,
    );

    // If the selected weight doesn't exist in this tab (e.g. after refetch), clear it
    if (_selectedWeightGrams != null &&
        !availableWeights.any((w) => _sameWeight(w, _selectedWeightGrams!))) {
      _selectedWeightGrams = null;
    }

    final displayedProducts = _filterProducts(productProvider.products);

    final productsToDisplay = displayedProducts.take(_displayCount).toList();

    final hasMoreProducts = _displayCount < displayedProducts.length;

    if (hasMoreProducts && !_isLoadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onScroll();
      });
    }

    log(
      '📦 PRODUCT UI -> '
      'category=${_categories[_selectedCategoryIndex]} '
      'products=${displayedProducts.length}',
    );

    final Widget content = RefreshIndicator(
      onRefresh: widget.onRefresh ?? _fetchProducts,
      child: SingleChildScrollView(
        controller: widget.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          children: [
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryRed.withOpacity(0.25),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                    // _displayCount = 6;
                    _displayCount = _pageSize;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search products',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.primaryRed,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: AppColors.primaryRed,
                          ),
                          onPressed: () {
                            _searchController.clear();

                            setState(() {
                              _searchQuery = '';
                              // _displayCount = 6;
                              _displayCount = _pageSize;
                            });
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final bool isSelected = _selectedCategoryIndex == index;

                  return ChoiceChip(
                    label: TranslatedText(
                      _categories[index],
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.white
                            : AppColors.primaryRed,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primaryRed,
                    backgroundColor: AppColors.pink,
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide.none,
                    ),
                    onSelected: (selected) async {
                      if (!selected) {
                        return;
                      }

                      await _changeCategory(index);
                    },
                  );
                },
              ),
            ),

            if (availableWeights.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 38,
                child: Row(
                  children: [
                    const TranslatedText(
                      'Weight',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: availableWeights.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final w = availableWeights[index];
                          final bool isSelected =
                              _selectedWeightGrams != null &&
                              _sameWeight(w, _selectedWeightGrams!);

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                // Tap again to clear the filter
                                _selectedWeightGrams = isSelected ? null : w;
                                _displayCount = _pageSize;
                              });
                            },
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryRed
                                    : const Color(0xFFF7E8BC),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.primaryRed),
                              ),
                              child: TranslatedText(
                                _weightLabel(w),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.primaryRed,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            productsToDisplay.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: TranslatedText(
                        _searchQuery.trim().isNotEmpty
                            ? 'No products found for your search.'
                            : 'No products found in this category.',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: productsToDisplay.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.62,
                        ),
                    itemBuilder: (context, index) {
                      final product =
                          productsToDisplay[index] as Map<String, dynamic>;

                      final String brand = (product['brand'] ?? '')
                          .toString()
                          .trim()
                          .toUpperCase();

                      final bool isDigitalProduct =
                          brand == 'GSP' || brand == 'JSC';

                      return _ProductGridCard(
                        product: product,
                        currencyProvider: currencyProvider,
                        isDigitalProduct: isDigitalProduct,
                      );
                    },
                  ),

            const SizedBox(height: 24),

            if (_isLoadingMore)
              const Padding(
                padding: EdgeInsets.only(bottom: 24),
                child: Center(
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primaryRed,
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (widget.isEmbedded) {
      return Container(color: const Color(0xFFFAFAFA), child: content);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      key: scaffoldKey,
      drawer: const CustomDrawer(),
      appBar: CustomAppBar(scaffoldKey: scaffoldKey),
      body: content,
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final dynamic currencyProvider;
  final bool isDigitalProduct;

  const _ProductGridCard({
    required this.product,
    required this.currencyProvider,
    required this.isDigitalProduct,
  });

  void _showMessage(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.black87,
      textColor: Colors.white,
      fontSize: 14,
    );
  }

  String? _validatePhysicalProduct(BuildContext context) {
    final physicalProvider = context.read<PhysicalConversionProvider>();

    return physicalProvider.validateProduct(
      metalType: product['metal_type']?.toString(),
    );
  }

  String? _validateConversionWeight(
    CartProvider cartProvider, {
    required int quantityToAdd,
    required BuildContext context,
  }) {
    final physicalProvider = context.read<PhysicalConversionProvider>();

    if (!physicalProvider.isActive) {
      return null;
    }

    final conversionLimit = physicalProvider.amount;

    if (conversionLimit <= 0) {
      return null;
    }

    final productWeight = _getProductWeightInGrams();

    if (productWeight <= 0) {
      log(
        '⚠️ INVALID PRODUCT WEIGHT -> '
        'product=${product['name']} '
        'weight=${product['weight']} '
        'unit=${product['weight_unit']}',
      );

      return null;
    }

    final currentCartWeight = _getCartTotalWeightInGrams(cartProvider);

    final addedWeight = productWeight * quantityToAdd;

    final newTotalWeight = currentCartWeight + addedWeight;

    log(
      '⚖️ PHYSICAL CONVERSION WEIGHT CHECK -> '
      'product=${product['name']} '
      'productWeight=${productWeight}g '
      'currentCartWeight=${currentCartWeight}g '
      'adding=${addedWeight}g '
      'newTotal=${newTotalWeight}g '
      'limit=${conversionLimit}g',
    );

    if (newTotalWeight > conversionLimit) {
      final remainingWeight = (conversionLimit - currentCartWeight).clamp(
        0,
        conversionLimit,
      );

      return 'You can add only '
          '${remainingWeight.toStringAsFixed(2)}g more. '
          'Your physical conversion limit is '
          '${conversionLimit.toStringAsFixed(2)}g.';
    }

    return null;
  }

  double _getProductWeightInGrams() {
    final weight = double.tryParse('${product['weight'] ?? 0}') ?? 0;

    final unit = (product['weight_unit'] ?? 'gram')
        .toString()
        .trim()
        .toLowerCase();

    switch (unit) {
      case 'gram':
      case 'grams':
      case 'g':
        return weight;

      case 'kg':
      case 'kilogram':
      case 'kilograms':
        return weight * 1000;

      case 'toz':
      case 'troy_ounce':
      case 'troy_ounces':
      case 'oz':
        // 1 troy ounce = 31.1035 grams
        return weight * 31.1035;

      default:
        log(
          '⚠️ UNKNOWN PRODUCT WEIGHT UNIT -> '
          'weight=$weight unit=$unit',
        );

        return weight;
    }
  }

  double _getCartTotalWeightInGrams(CartProvider cartProvider) {
    double totalWeight = 0;

    for (final item in cartProvider.cartItems) {
      final weight = double.tryParse('${item['weight_grams'] ?? 0}') ?? 0;

      final quantity = int.tryParse('${item['quantity'] ?? 0}') ?? 0;

      totalWeight += weight * quantity;
    }

    return totalWeight;
  }

  Future<void> _addProduct(
    BuildContext context,
    CartProvider cartProvider,
  ) async {
    final productId = product['id'];

    final physicalProvider = context.read<PhysicalConversionProvider>();

    if (physicalProvider.isActive) {
      if (isDigitalProduct) {
        _showMessage(
          'Digital products cannot be added during physical conversion.',
        );
        return;
      }

      final validationError = _validatePhysicalProduct(context);

      log(
        'PHYSICAL PRODUCT METAL VALIDATION -> '
        '${product['name']} -> $validationError',
      );

      if (validationError != null) {
        _showMessage(validationError);
        return;
      }

      final weightError = _validateConversionWeight(
        cartProvider,
        quantityToAdd: 1,
        context: context,
      );

      log(
        'PHYSICAL PRODUCT WEIGHT VALIDATION -> '
        '${product['name']} -> $weightError',
      );

      if (weightError != null) {
        _showMessage(weightError);
        return;
      }
    }

    final success = await cartProvider.addToCart(
      productId: productId,
      quantity: 1,
    );

    if (!context.mounted) {
      return;
    }

    _showMessage(success ? 'Added to Cart' : 'Failed to add product');

    if (success) {
      MainScreen.switchTab(context, MainScreen.cartTabIndex);
    }
  }

  Future<void> _increaseQuantity(
    BuildContext context,
    CartProvider cartProvider,
    int currentQuantity,
  ) async {
    final productId = product['id'];

    final physicalProvider = context.read<PhysicalConversionProvider>();

    if (physicalProvider.isActive) {
      if (isDigitalProduct) {
        _showMessage(
          'Digital products cannot be added during physical conversion.',
        );
        return;
      }

      final validationError = _validatePhysicalProduct(context);

      if (validationError != null) {
        _showMessage(validationError);
        return;
      }

      final weightError = _validateConversionWeight(
        cartProvider,
        quantityToAdd: 1,
        context: context,
      );

      log(
        'PHYSICAL QUANTITY INCREASE -> '
        '${product['name']} '
        'currentQuantity=$currentQuantity '
        'weightError=$weightError',
      );

      if (weightError != null) {
        _showMessage(weightError);
        return;
      }
    }

    final success = await cartProvider.updateCartQuantity(
      productId: productId,
      quantity: currentQuantity + 1,
    );

    if (!context.mounted) {
      return;
    }

    _showMessage(
      success ? 'Cart quantity updated' : 'Failed to update cart quantity',
    );

    if (success) {
      MainScreen.switchTab(context, MainScreen.cartTabIndex);
    }
  }

  Widget _buildCartButton(
    BuildContext context,
    CartProvider cartProvider,
    PhysicalConversionProvider physicalProvider,
    bool canPurchase,
  ) {
    final productId = product['id'];

    // OUT OF STOCK
    if (!canPurchase) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          disabledBackgroundColor: const Color.fromRGBO(218, 218, 218, 1),
          disabledForegroundColor: Colors.black54,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: TranslatedText(
            'OUT OF STOCK',
            maxLines: 1,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    // PHYSICAL CONVERSION + DIGITAL PRODUCT
    if (physicalProvider.isActive && isDigitalProduct) {
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: () {
          _showMessage(
            'Digital products cannot be added during physical conversion.',
          );
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/Cart.png', height: 18),
            const SizedBox(width: 4),
            const Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: TranslatedText("ADD TO CART", maxLines: 1),
              ),
            ),
          ],
        ),
      );
    }

    // CHECK CART
    final bool isInCart = cartProvider.isProductInCart(productId);

    Map<String, dynamic>? cartItem;

    if (isInCart) {
      try {
        cartItem = cartProvider.cartItems.firstWhere(
          (item) => '${item['product_id']}' == '$productId',
        );
      } catch (_) {
        cartItem = null;
      }
    }

    final int cartQuantity = int.tryParse('${cartItem?['quantity'] ?? 0}') ?? 0;
    final bool isAdding = cartProvider.isAdding(productId);

    // ALWAYS "ADD TO CART"
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryRed,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: isAdding
          ? null
          : () async {
              if (isInCart && cartQuantity > 0) {
                // Same product again -> only bump the quantity
                await _increaseQuantity(context, cartProvider, cartQuantity);
              } else {
                // First time -> add to cart
                await _addProduct(context, cartProvider);
              }
            },
      child: isAdding
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/Cart.png', height: 18),
                const SizedBox(width: 4),
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TranslatedText("ADD TO CART", maxLines: 1),
                  ),
                ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String name = product['name']?.toString() ?? 'Product Name';

    final String priceText = product['live_price']?.toString() ?? '--';

    final String? imagePath = product['image_path']?.toString();

    final String fullImageUrl = (imagePath != null && imagePath.isNotEmpty)
        ? 'https://junubullion.com/storage/$imagePath'
        : '';

    final bool canPurchase = product['stock_status'] == 'in_stock';

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(productId: product['id']),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.BgGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: fullImageUrl.isNotEmpty
                  ? Image.network(
                      fullImageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.broken_image,
                          size: 40,
                          color: Colors.grey,
                        );
                      },
                    )
                  : const Icon(
                      Icons.image_not_supported,
                      size: 40,
                      color: Colors.grey,
                    ),
            ),

            const SizedBox(height: 8),

            TranslatedText(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.white,
              ),
            ),

            const SizedBox(height: 6),

            Align(
              alignment: Alignment.centerLeft,
              child: TranslatedText(
                canPurchase ? 'In Stock' : 'Out of Stock',
                style: TextStyle(
                  color: canPurchase
                      ? const Color(0xFF2E7D32)
                      : AppColors.primaryRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Align(
              alignment: Alignment.centerLeft,
              child: TranslatedText(
                priceText,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.mustard,
                ),
              ),
            ),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              height: 36,
              child: Consumer2<CartProvider, PhysicalConversionProvider>(
                builder: (context, cartProvider, physicalProvider, child) {
                  return _buildCartButton(
                    context,
                    cartProvider,
                    physicalProvider,
                    canPurchase,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
