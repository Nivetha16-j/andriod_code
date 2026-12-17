import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:junubullion/providers/cart_provider.dart';
import 'package:junubullion/providers/exclusive_product_provider.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/screens/product/product_details.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:provider/provider.dart';

class InvestmentSection extends StatelessWidget {
  const InvestmentSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TranslatedText(
            "Our Investment Plans",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 16),

          Consumer<ExclusiveProductProvider>(
            builder: (context, provider, child) {
              if (provider.isLoading && provider.products.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final gspProducts = provider.products
                  .where(
                    (product) =>
                        (product['brand'] ?? '')
                            .toString()
                            .trim()
                            .toUpperCase() ==
                        'GSP',
                  )
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();

              final jscProducts = provider.products
                  .where(
                    (product) =>
                        (product['brand'] ?? '')
                            .toString()
                            .trim()
                            .toUpperCase() ==
                        'JSC',
                  )
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;

                  final gspSection = _InvestmentPanel(
                    title: "GOLD SAVINGS PASSBOOK",
                    products: gspProducts,
                    isGsp: true,
                  );

                  final jscSection = _InvestmentPanel(
                    title: "JUNU SAVINGS CAPITALS",
                    products: jscProducts,
                    isGsp: false,
                  );

                  if (isWide) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: gspSection),
                          const SizedBox(width: 12),
                          Expanded(child: jscSection),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: [
                      gspSection,
                      const SizedBox(height: 16),
                      jscSection,
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InvestmentPanel extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> products;
  final bool isGsp;

  const _InvestmentPanel({
    required this.title,
    required this.products,
    required this.isGsp,
  });

  @override
  Widget build(BuildContext context) {
    final Gradient background = isGsp
        ? const LinearGradient(
            colors: [Color(0xFFFFB83F), Color(0xFFF0DEA6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : const LinearGradient(
            colors: [Color(0xFFD9D9D9), Color(0xFFE3D3D3)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 20, 10, 16),
      decoration: BoxDecoration(
        gradient: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          TranslatedText(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF941F1F),
            ),
          ),

          const SizedBox(height: 16),

          if (products.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: TranslatedText(
                "No products available",
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 8.0;

                final cellWidth = (constraints.maxWidth - spacing) / 2;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: products.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 240,
                  ),
                  itemBuilder: (context, index) {
                    final product = products[index];

                    return SizedBox(
                      width: cellWidth,
                      child: isGsp
                          ? _GspProductCard(product: product)
                          : _JscProductCard(product: product),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class _GspProductCard extends StatelessWidget {
  final Map<String, dynamic> product;

  const _GspProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return _InvestmentProductCard(product: product, isGsp: true);
  }
}

class _JscProductCard extends StatelessWidget {
  final Map<String, dynamic> product;

  const _JscProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return _InvestmentProductCard(product: product, isGsp: false);
  }
}

class _InvestmentProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final bool isGsp;

  const _InvestmentProductCard({required this.product, required this.isGsp});

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final String name =
        (product['name'] ?? product['product_name'] ?? product['title'] ?? '')
            .toString();

    final String priceText =
        product['live_price']?.toString() ??
        product['formatted_price']?.toString() ??
        (product['price'] != null ? '\$${product['price']}' : '\$0.00');

    final String image =
        (product['image'] ??
                product['image_url'] ??
                product['product_image'] ??
                product['thumbnail'] ??
                '')
            .toString();

    final productId = product["id"];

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

    final alreadyInCart = cartProvider.isProductInCart(productId);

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

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductDetailsScreen(productId: product['id']),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: AppColors.BgGradient,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                height: isGsp ? 100 : 105,
                width: double.infinity,
                child: image.isEmpty
                    ? const Icon(
                        Icons.image_outlined,
                        size: 45,
                        color: Colors.grey,
                      )
                    : Image.network(
                        image,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.image_not_supported_outlined,
                            size: 40,
                            color: Colors.grey,
                          );
                        },
                      ),
              ),

              // const SizedBox(height: 10),
              SizedBox(
                height: 25,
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

              TranslatedText(
                priceText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  onPressed: isAdding
                      ? null
                      : () async {
                          final cartProvider = context.read<CartProvider>();

                          final bool success = alreadyInCart
                              // Same product again -> increase quantity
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
                            MainScreen.switchTab(
                              context,
                              MainScreen.cartTabIndex,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF941F1F),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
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
                                child: TranslatedText(
                                  "ADD TO CART",
                                  maxLines: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
