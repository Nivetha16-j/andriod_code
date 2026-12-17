import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:junubullion/screens/product/product_details.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:provider/provider.dart';
import 'package:junubullion/providers/cart_provider.dart';
import 'package:junubullion/providers/exclusive_product_provider.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/theme/app_colors.dart';

Future<void> showInvestmentPlansPopup(BuildContext pageContext) {
  return showDialog<void>(
    context: pageContext,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierColor: Colors.black.withOpacity(0.75),
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 10),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(dialogContext).size.height * 0.85,
          ),
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: AppColors.popupGradient,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  const SizedBox(width: 25),
                  Expanded(
                    child: TranslatedText(
                      'INVESTMENT PLANS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(dialogContext),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // Dynamic Products
              Flexible(
                child: Consumer<ExclusiveProductProvider>(
                  builder: (context, provider, child) {
                    if (provider.isLoading && provider.products.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(30),
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      );
                    }

                    // Same filtering as InvestmentSection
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

                    log("prodlistt $jscProducts............$gspProducts");
                    log('POPUP TOTAL PRODUCTS: ${provider.products.length}');

                    log(
                      'POPUP BRANDS: ${provider.products.map((e) => e['brand']).toList()}',
                    );

                    log('POPUP GSP PRODUCTS: ${gspProducts.length}');
                    log('POPUP JSC PRODUCTS: ${jscProducts.length}');

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _investmentProductSection(
                            pageContext: pageContext,
                            title: 'Gold Savings Passbook',
                            products: gspProducts,
                          ),

                          const SizedBox(height: 32),

                          _investmentProductSection(
                            pageContext: pageContext,
                            title: 'Junu Savings Capitals',
                            products: jscProducts,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// Investment section
Widget _investmentProductSection({
  required BuildContext pageContext,
  required String title,
  required List<Map<String, dynamic>> products,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 10, bottom: 12),
        child: TranslatedText(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      if (products.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Center(
            child: TranslatedText(
              'No products available',
              style: TextStyle(color: Colors.white),
            ),
          ),
        )
      else
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: products.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 12,
            mainAxisExtent: 168,
          ),
          itemBuilder: (context, index) {
            return _PopupProductCard(
              product: products[index],
              pageContext: pageContext,
            );
          },
        ),
    ],
  );
}

// Individual product card
class _PopupProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final BuildContext pageContext;

  const _PopupProductCard({required this.product, required this.pageContext});

  @override
  Widget build(BuildContext context) {
    final String name =
        (product['name'] ?? product['product_name'] ?? product['title'] ?? '')
            .toString();

    final String image =
        (product['image'] ??
                product['image_url'] ??
                product['product_image'] ??
                product['thumbnail'] ??
                '')
            .toString();

    final dynamic productId = product['id'];

    final cartProvider = context.watch<CartProvider>();

    final bool alreadyInCart = cartProvider.isProductInCart(productId);

    Map<String, dynamic>? cartItem;

    if (alreadyInCart) {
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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFFFC15A), width: 1.5),
          gradient: AppColors.popupGradient,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: image.isEmpty
                    ? const Icon(
                        Icons.image_outlined,
                        color: Colors.white70,
                        size: 40,
                      )
                    : Image.network(
                        image,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) {
                          return const Icon(
                            Icons.image_not_supported_outlined,
                            color: Colors.white70,
                            size: 40,
                          );
                        },
                      ),
              ),
            ),

            const SizedBox(height: 5),

            // Product Name
            SizedBox(
              height: 18,
              width: double.infinity,
              child: Center(
                child: TranslatedText(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 7),

            // Add to Cart Button
            SizedBox(
              width: double.infinity,
              height: 27,
              child: ElevatedButton(
                onPressed: isAdding
                    ? null
                    : () async {
                        final cartProvider = context.read<CartProvider>();

                        final bool success = alreadyInCart
                            ? await cartProvider.updateCartQuantity(
                                productId: productId,
                                quantity: cartQuantity + 1,
                              )
                            : await cartProvider.addToCart(
                                productId: productId,
                                quantity: 1,
                              );

                        if (!context.mounted) return;

                        showMessage(
                          success
                              ? (alreadyInCart
                                    ? 'Cart quantity updated'
                                    : 'Added to Cart')
                              : 'Failed to add product',
                        );

                        if (success) {
                          // First switch MainScreen to Cart tab
                          if (pageContext.mounted) {
                            MainScreen.switchTab(
                              pageContext,
                              MainScreen.cartTabIndex,
                            );
                          }

                          // Then close the investment popup
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true).pop();
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: Colors.white70,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                    side: const BorderSide(
                      color: Color(0xFFFFC04D),
                      width: 1.5,
                    ),
                  ),
                ),
                child: isAdding
                    ? const SizedBox(
                        height: 15,
                        width: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF941F1F),
                        ),
                      )
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: TranslatedText(
                          'ADD TO CART',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
