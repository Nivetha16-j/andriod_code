import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:junubullion/providers/cart_provider.dart';
import 'package:junubullion/providers/convert_to_physical_provider.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/screens/product/product_details.dart';
import 'package:junubullion/services/home_services.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:provider/provider.dart';

class ExclusiveCollectionsSection extends StatefulWidget {
  final List<dynamic>? products;
  final VoidCallback? onViewMoreTap;
  final String currency;
  final String unit;

  const ExclusiveCollectionsSection({
    super.key,
    this.products,
    this.onViewMoreTap,
    required this.currency,
    required this.unit,
  });

  static const Color primaryDarkRed = Color(0xFF7A1C1C);
  static const Color accentGold = Color(0xFFC59800);
  static const String imageBaseUrl = 'https://junubullion.com/storage/';

  @override
  State<ExclusiveCollectionsSection> createState() =>
      _ExclusiveCollectionsSectionState();
}

class _ExclusiveCollectionsSectionState
    extends State<ExclusiveCollectionsSection> {
  static const int _rowsPerPage = 2;
  static const int _columns = 2;
  static const int _perPage = _rowsPerPage * _columns; // 4 per page
  static const int _maxProducts = 12; // 3 pages. Change as needed
  static const double _cardHeight = 250;
  static const double _gap = 14;

  final PageController _pageController = PageController();

  List<Map<String, dynamic>> _displayProducts = [];

  Timer? _refreshTimer;
  int _currentProductPage = 0;
  bool _isFetching = false;

  @override
  void initState() {
    super.initState();

    _initializeProducts(widget.products);

    _startAutoRefresh();
  }

  @override
  void didUpdateWidget(covariant ExclusiveCollectionsSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    final currencyChanged =
        widget.currency != oldWidget.currency || widget.unit != oldWidget.unit;

    if (currencyChanged) {
      _refreshTimer?.cancel();
      _startAutoRefresh();
    }

    final incoming = widget.products;
    if (incoming != null &&
        incoming.isNotEmpty &&
        (_displayProducts.isEmpty ||
            currencyChanged ||
            !identical(incoming, oldWidget.products))) {
      if (_displayProducts.isEmpty) {
        _initializeProducts(incoming);
      } else {
        _updateDisplayedProducts(incoming);
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _initializeProducts(List<dynamic>? products) {
    if (products == null || products.isEmpty) {
      return;
    }

    final firstFew = products
        .take(_maxProducts)
        .whereType<Map>()
        .map((product) => Map<String, dynamic>.from(product))
        .toList();

    if (firstFew.isEmpty) return;

    log(
      "Exclusive initial products: "
      "${firstFew.map((e) => '${e['id']} - ${e['name']}').toList()}",
    );

    setStateIfMounted(() {
      _displayProducts = firstFew;
    });

    _updateDigitalProducts(_displayProducts);
  }

  // ============================================================
  // LIVE PRICE REFRESH
  // ============================================================

  void _startAutoRefresh() {
    _refreshTimer?.cancel();

    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_isFetching || !mounted || _displayProducts.isEmpty) return;

      _isFetching = true;

      final String requestCurrency = widget.currency;
      final String requestUnit = widget.unit;

      try {
        final products = await _fetchLatestProducts(
          requestCurrency,
          requestUnit,
        );

        // Ignore responses that belong to an old currency/unit
        if (!mounted ||
            requestCurrency != widget.currency ||
            requestUnit != widget.unit) {
          return;
        }

        if (products.isEmpty) return;

        log('Exclusive refresh: received ${products.length} products');
        _updateDisplayedProducts(products);
      } catch (e) {
        debugPrint('Exclusive products refresh error: $e');
      } finally {
        _isFetching = false;
      }
    });
  }

  // ============================================================
  // UNIT
  // ============================================================

  String _apiUnit(String unit) {
    switch (unit.toLowerCase()) {
      case 'gram':
        return 'gram';

      case 'ounce':
        return 'toz';

      default:
        return 'kg';
    }
  }

  // ============================================================
  // UPDATE ONLY EXISTING 4 PRODUCTS
  // ============================================================

  /// Must return ALL exclusive products (all 12) priced in [currency]/[unit].
  Future<List<dynamic>> _fetchLatestProducts(
    String currency,
    String unit,
  ) async {
    // TODO: replace this with the SAME call that loads your original 12 products.
    // Right now it uses fetchHomeData, which only returns 7.
    final homeData = await ApiService.fetchHomeData(
      currency: currency,
      unit: _apiUnit(unit),
    );
    return (homeData['data']?['exclusive_products'] as List<dynamic>?) ?? [];
  }

  void _updateDisplayedProducts(List<dynamic> latestProducts) {
    final Map<String, Map<String, dynamic>> latestById = {};

    for (final item in latestProducts) {
      if (item is! Map) continue;
      final product = Map<String, dynamic>.from(item);
      final id = product['id'];
      if (id == null) continue;
      latestById[id.toString()] = product;
    }

    final updatedProducts = <Map<String, dynamic>>[];

    for (final oldProduct in _displayProducts) {
      final oldId = oldProduct['id'];
      if (oldId == null) continue;

      final latest = latestById[oldId.toString()];
      // Keep the product even if the API didn't return it this time
      updatedProducts.add(
        latest != null ? {...oldProduct, ...latest} : oldProduct,
      );
    }

    if (!mounted || updatedProducts.isEmpty) return;

    setState(() => _displayProducts = updatedProducts);
    // No page reset and no jumpToPage here, so scrolling keeps working

    _updateDigitalProducts(_displayProducts);
  }

  // ============================================================
  // DIGITAL PRODUCT IDS
  // ============================================================

  void _updateDigitalProducts(List<Map<String, dynamic>> products) {
    log(
      "Updating digital product IDs for physical conversion: "
      "${products.length}",
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      context.read<PhysicalConversionProvider>().setDigitalProductIds(
        List<Map<String, dynamic>>.from(products),
      );
    });
  }

  void setStateIfMounted(VoidCallback callback) {
    if (mounted) {
      setState(callback);
    }
  }

  Widget _buildProductRow(List<Map<String, dynamic>> items, int startIndex) {
    Widget cell(int i) => Expanded(
      child: i < items.length
          ? _ExclusiveProductCard(product: items[i])
          : const SizedBox.shrink(),
    );

    return SizedBox(
      height: _cardHeight,
      child: Row(
        children: [
          cell(startIndex),
          const SizedBox(width: _gap),
          cell(startIndex + 1),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_displayProducts.isEmpty) return const SizedBox.shrink();

    final displayProducts = _displayProducts.take(_maxProducts).toList();
    final pageCount = (displayProducts.length / _perPage).ceil();

    log(
      "Exclusive displayed products: "
      "${displayProducts.map((e) => '${e['id']} - ${e['name']}').toList()}",
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ========================================================
          // HEADER
          // ========================================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: const TranslatedText(
                  "Buy Gold & Silver",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),

              Flexible(
                child: InkWell(
                  onTap: widget.onViewMoreTap,
                  child: const TranslatedText(
                    "View more",
                    style: TextStyle(
                      color: AppColors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ========================================================
          // PRODUCTS
          // ========================================================
          Column(
            children: [
              SizedBox(
                height: _cardHeight * _rowsPerPage + _gap,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: pageCount,
                  onPageChanged: (index) {
                    setState(() => _currentProductPage = index);
                  },
                  itemBuilder: (context, pageIndex) {
                    final pageProducts = displayProducts
                        .skip(pageIndex * _perPage)
                        .take(_perPage)
                        .toList();

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        children: [
                          _buildProductRow(pageProducts, 0),
                          const SizedBox(height: _gap),
                          _buildProductRow(pageProducts, _columns),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // Page indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pageCount, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 7,
                    width: _currentProductPage == index ? 20 : 7,
                    decoration: BoxDecoration(
                      color: _currentProductPage == index
                          ? AppColors.primaryRed
                          : Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// EXCLUSIVE PRODUCT CARD
// ============================================================================

class _ExclusiveProductCard extends StatelessWidget {
  final Map<String, dynamic> product;

  const _ExclusiveProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    log("Excccccccc ${product['weight']}......${product['weight_unit']}");
    final String name = product['name']?.toString() ?? 'Product Name';

    final String priceText =
        product['live_price']?.toString() ??
        product['formatted_price']?.toString() ??
        (product['price'] != null ? '\$${product['price']}' : '\$0.00');

    final String? imagePath = product['image_path']?.toString();

    final String fullImageUrl = imagePath != null && imagePath.isNotEmpty
        ? '${ExclusiveCollectionsSection.imageBaseUrl}$imagePath'
        : '';

    final bool canPurchase = product["stock_status"] == "in_stock";

    return InkWell(
      onTap: () {
        log("Exclusive Product tapped");
        log("Product: $product");

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(productId: product["id"]),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: AppColors.BgGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ======================================================
            // IMAGE
            // ======================================================
            Expanded(
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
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
              ),
            ),

            const SizedBox(height: 10),

            // ======================================================
            // NAME
            // ======================================================
            SizedBox(
              height: 36,
              child: TranslatedText(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                  height: 1.2,
                ),
              ),
            ),

            // const SizedBox(height: 6),

            // ======================================================
            // PRICE
            // ======================================================
            TranslatedText(
              priceText,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),

            const SizedBox(height: 6),

            // ======================================================
            // CART BUTTON
            // ======================================================
            SizedBox(
              width: double.infinity,
              height: 36,
              child: Consumer2<CartProvider, PhysicalConversionProvider>(
                builder: (context, cartProvider, physicalProvider, child) {
                  // ==================================================
                  // PHYSICAL CONVERSION
                  //
                  // Exclusive products are digital products.
                  // They must NOT be added to physical cart.
                  // ==================================================

                  if (physicalProvider.isActive) {
                    return _buildDigitalProductConversionButton(context);
                  }

                  // ==================================================
                  // NORMAL CART
                  // ==================================================

                  return _buildNormalCartButton(
                    context: context,
                    cartProvider: cartProvider,
                    canPurchase: canPurchase,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========================================================================
  // DIGITAL PRODUCT BUTTON DURING PHYSICAL CONVERSION
  // ========================================================================

  Widget _buildDigitalProductConversionButton(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryRed,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: () {
        Fluttertoast.showToast(
          msg: "Digital products cannot be added during physical conversion.",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.black87,
          textColor: Colors.white,
          fontSize: 14,
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/Cart.png', height: 18),
          const SizedBox(width: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TranslatedText("ADD TO CART", maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================================
  // PRODUCT WEIGHT
  // ========================================================================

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
        return weight * 31.1035;

      default:
        log(
          '⚠️ UNKNOWN PRODUCT WEIGHT UNIT -> '
          'weight=$weight unit=$unit',
        );
        return weight;
    }
  }

  // ========================================================================
  // CURRENT CART TOTAL WEIGHT
  // ========================================================================

  double _getCartTotalWeightInGrams(CartProvider cartProvider) {
    double totalWeight = 0;

    for (final item in cartProvider.cartItems) {
      final weight = double.tryParse('${item['weight_grams'] ?? 0}') ?? 0;

      // IMPORTANT:
      // weight_grams is already the line's total weight.
      // Do NOT multiply by quantity.
      totalWeight += weight;
    }

    log(
      '⚖️ CURRENT CART TOTAL WEIGHT -> '
      '${totalWeight}g',
    );

    return totalWeight;
  }

  // ========================================================================
  // PHYSICAL CONVERSION WEIGHT VALIDATION
  // ========================================================================

  String? _validateConversionWeight(
    CartProvider cartProvider, {
    required int quantityToAdd,
    required BuildContext context,
  }) {
    final physicalProvider = Provider.of<PhysicalConversionProvider>(
      context,
      listen: false,
    );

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

    if (newTotalWeight > conversionLimit + 0.000001) {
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

  // ========================================================================
  // NORMAL CART BUTTON
  // ========================================================================

  Widget _buildNormalCartButton({
    required BuildContext context,
    required CartProvider cartProvider,
    required bool canPurchase,
  }) {
    final productId = product["id"];

    void showMessage(String message) {
      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.black87,
        textColor: Colors.white,
        fontSize: 14,
      );
    }

    if (!canPurchase) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          disabledBackgroundColor: const Color.fromRGBO(218, 218, 218, 1),
          disabledForegroundColor: const Color.fromRGBO(100, 100, 100, 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: TranslatedText(
            "OUT OF STOCK",
            maxLines: 1,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    final bool isInCart = cartProvider.isProductInCart(productId);

    Map<String, dynamic>? cartItem;

    if (isInCart) {
      try {
        cartItem = cartProvider.cartItems.firstWhere(
          (item) => '${item["product_id"]}' == '$productId',
        );
      } catch (_) {
        cartItem = null;
      }
    }

    final int cartQuantity = int.tryParse('${cartItem?["quantity"] ?? 0}') ?? 0;
    final bool isAdding = cartProvider.isAdding(productId);

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryRed,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: isAdding
          ? null
          : () async {
              final weightError = _validateConversionWeight(
                cartProvider,
                quantityToAdd: 1,
                context: context,
              );

              if (weightError != null) {
                Fluttertoast.showToast(
                  msg: weightError,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.BOTTOM,
                  backgroundColor: Colors.black87,
                  textColor: Colors.white,
                  fontSize: 14,
                );
                return;
              }

              final bool alreadyInCart = isInCart && cartQuantity > 0;

              final bool success = alreadyInCart
                  // Same product again -> only bump the quantity
                  ? await cartProvider.updateCartQuantity(
                      productId: productId,
                      quantity: cartQuantity + 1,
                    )
                  // First time -> add to cart
                  : await cartProvider.addToCart(
                      productId: productId,
                      quantity: 1,
                    );

              if (!context.mounted) return;

              showMessage(
                success
                    ? (alreadyInCart
                          ? "Cart quantity updated"
                          : "Added to Cart")
                    : "Failed to add product",
              );

              if (success) {
                MainScreen.switchTab(context, MainScreen.cartTabIndex);
              }
            },
      child: isAdding
          ? const SizedBox(
              height: 18,
              width: 18,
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
}
