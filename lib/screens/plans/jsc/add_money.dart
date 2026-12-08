import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:junubullion/services/jsc_services.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';

class AddMoneyContent extends StatefulWidget {
  final String currencyCode;
  final String currencySymbol;
  final Map beneficiary;
  final List<Map<String, dynamic>> banks;
  final bool netBankingReady;
  final bool payNowReady;
  final bool cardReady;

  final Future<void> Function()? onPaymentSuccess;

  const AddMoneyContent({
    super.key,
    required this.currencyCode,
    required this.currencySymbol,
    this.beneficiary = const {},
    this.banks = const [],
    this.netBankingReady = false,
    this.payNowReady = false,
    this.cardReady = false,
    this.onPaymentSuccess,
  });

  @override
  State<AddMoneyContent> createState() => _AddMoneyContentState();
}

class _AddMoneyContentState extends State<AddMoneyContent> {
  bool isCardSelected = true;
  bool _isPlacingOrder = false;

  final List<String> amounts = [
    '50.00',
    '100.00',
    '250.00',
    '500.00',
    '1,000.00',
  ];

  String selectedAmount = '50.00';
  String? selectedBankId;
  bool isSubmitting = false;

  bool _isCardPaying = false;

  static const _pendingKey = 'pending_card_entry';
  static bool _paymentInFlight = false;

  @override
  void initState() {
    super.initState();
    _recoverPendingPayment();
  }

  Future<void> _payWithCard() async {
    if (_isCardPaying || _paymentInFlight) return;
    _paymentInFlight = true;
    setState(() => _isCardPaying = true);

    String? entryId;
    var sheetOpened = false;

    try {
      final response = await JscService.addCard(
        amount: selectedAmount.replaceAll(',', ''),
        currency: widget.currencyCode,
      );

      final data = response['data'];
      if (data is! Map) {
        throw Exception(
          response['message'] ?? 'Stripe payment data is missing.',
        );
      }

      final clientSecret = data['client_secret']?.toString();
      if (clientSecret == null || clientSecret.isEmpty) {
        throw Exception('Stripe client secret is missing.');
      }

      entryId = data['wallet_entry_id']?.toString();
      if (entryId == null || entryId.isEmpty) {
        throw Exception('Entry id is missing.');
      }

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Junu Bullion',
          allowsDelayedPaymentMethods: false,
        ),
      );

      // Saved in case the app is killed while the sheet is open
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingKey, entryId);

      sheetOpened = true;
      await Stripe.instance.presentPaymentSheet();

      // Paid: this entry must never be cancelled
      sheetOpened = false;
      await prefs.remove(_pendingKey);

      final confirmed = await _confirmCardPayment(entryId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TranslatedText(
              confirmed
                  ? 'Payment completed successfully.'
                  : 'Payment received. Wallet update is pending. Please do not pay again.',
            ),
            backgroundColor: confirmed ? Colors.green : Colors.orange,
          ),
        );
      }

      await widget.onPaymentSuccess?.call();
    } on StripeException catch (e) {
      log('StripeException: ${e.error.code} | ${e.error.message}');

      // User closed the sheet, or it ended with a failure
      if (sheetOpened && entryId != null) {
        if (await _cancelCardPayment(entryId)) {
          await widget.onPaymentSuccess?.call(); // refresh recent activity
        }
      }

      if (mounted && e.error.code != FailureCode.Canceled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TranslatedText(
              e.error.localizedMessage ?? 'Payment failed',
            ),
          ),
        );
      }
    } catch (e, st) {
      log('Card payment error: $e', stackTrace: st);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: TranslatedText(e.toString())));
      }
    } finally {
      _paymentInFlight = false;
      if (mounted) setState(() => _isCardPaying = false);
    }
  }

  Future<bool> _cancelCardPayment(String entryId) async {
    try {
      await JscService.cancelCard(entryId: entryId);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pendingKey);
      return true;
    } catch (e, st) {
      log('Cancel failed: $e', stackTrace: st);
      return false; // stays saved, retried next time
    }
  }

  Future<void> _recoverPendingPayment() async {
    if (_paymentInFlight) return;
    _paymentInFlight = true;
    _isCardPaying = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final entryId = prefs.getString(_pendingKey);
      if (entryId == null) return;

      // The user may have paid before the app closed, so check success first
      if (await _confirmCardPayment(entryId)) {
        await prefs.remove(_pendingKey);
      } else if (!await _cancelCardPayment(entryId)) {
        return;
      }

      await widget.onPaymentSuccess?.call();
    } catch (e, st) {
      log('Recovery failed: $e', stackTrace: st);
    } finally {
      _paymentInFlight = false;
      if (mounted) setState(() => _isCardPaying = false);
    }
  }

  Future<bool> _confirmCardPayment(String entryId) async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        await JscService.getCard(entryId: entryId);
        return true;
      } catch (e, st) {
        log('Confirm attempt $attempt failed: $e', stackTrace: st);
        if (attempt < 3) await Future.delayed(Duration(seconds: attempt * 2));
      }
    }
    return false;
  }

  Map<String, dynamic>? get _selectedBank {
    if (widget.banks.isEmpty) return null;
    return widget.banks.firstWhere(
      (b) => b['id']?.toString() == selectedBankId,
      orElse: () => widget.banks.first,
    );
  }

  Color _hex(String? hex) {
    final h = (hex ?? '').replaceAll('#', '');
    final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
    return v == null ? const Color(0xFFE51B35) : Color(v);
  }

  // Only show the beneficiary fields the API actually returned
  List<String> get _beneficiaryLines {
    final b = widget.beneficiary;
    String? v(String k) {
      final s = b[k]?.toString().trim();
      return (s == null || s.isEmpty || s == 'null') ? null : s;
    }

    return [
      if (v('account_name') != null) v('account_name')!,
      if (v('bank_name') != null) 'Bank: ${v('bank_name')}',
      if (v('account_number') != null) 'Account number: ${v('account_number')}',
      if (v('ifsc') != null) 'IFSC: ${v('ifsc')}',
      if (v('branch') != null) 'Branch: ${v('branch')}',
      if (v('bic') != null) 'BIC / SWIFT: ${v('bic')}',
    ];
  }

  Future<void> _completePayNowPayment() async {
    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final response = await JscService.addPayNow(
        currency: widget.currencyCode,
        amount: selectedAmount.replaceAll(',', ''),
      );

      log("Pay now PAYMENT RESPONSE => $response");

      if (!mounted) return;

      if (response["status"] == true || response["success"] == true) {
        final dynamic orderId =
            response["data"]?["id"] ??
            response["data"]?["order_id"] ??
            response["order_id"];

        log("Pay now PAYMENT ORDER ID => $orderId");

        if (orderId == null) {
          throw Exception("Order id not received from server");
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: TranslatedText('Payment submitted successfully.'),
            backgroundColor: Colors.green,
          ),
        );

        await widget.onPaymentSuccess
            ?.call(); // refresh wallet + recent activity
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TranslatedText(
              response["message"] ?? "Unable to place order",
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      log("pay now PAYMENT ERROR => $e");
      log("pp STACKTRACE => $stackTrace");

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: TranslatedText(e.toString())));
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.currencySymbol;
    final lines = _beneficiaryLines;
    final bank = _selectedBank;
    final canPay = widget.netBankingReady && bank != null && !isSubmitting;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(252, 252, 244, 1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E5E5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TranslatedText(
            'Add money to wallet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 8),
          const TranslatedText(
            'Choose an amount and your bank. You will pay on the secure net banking page. The wallet is credited only after the bank confirms the payment.',
            style: TextStyle(fontSize: 12, height: 1.3, color: AppColors.black),
          ),
          const SizedBox(height: 12),

          const TranslatedText(
            'Amount',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFFDCE1E8)),
            ),
            child: Row(
              children: [
                TranslatedText(
                  symbol,
                  style: const TextStyle(
                    color: AppColors.primaryRed,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 7),
                TranslatedText(
                  selectedAmount,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 6,
            runSpacing: 7,
            children: amounts.map((amount) {
              final bool isSelected = selectedAmount == amount;
              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => selectedAmount = amount),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryRed : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryRed
                          : AppColors.pinkBorder,
                    ),
                  ),
                  child: TranslatedText(
                    '$symbol $amount',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.black,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          if (widget.payNowReady == true) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 13),
                const TranslatedText(
                  "Scan to pay with PayNoww",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const TranslatedText(
                  "Open your banking app, scan this QR code, and complete the payment.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 24),

                // Replace with your actual PayNow QR image path.
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xffD9DDE5)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Image.asset(
                    'assets/paynow.jpeg',
                    width: 180,
                    height: 180,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(
                        width: 180,
                        height: 180,
                        child: Center(
                          child: TranslatedText(
                            'PayNow QR image not found',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                const TranslatedText(
                  "After completing the payment, please click the button below for your Order Confirmation.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  // width: 180,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _isPlacingOrder
                        ? null
                        : () async {
                            await _completePayNowPayment();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: const TranslatedText(
                      "Payment Completed",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (widget.cardReady == true) ...[
            const SizedBox(height: 13),
            InkWell(
              onTap: () => setState(() => isCardSelected = true),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isCardSelected
                        ? AppColors.primaryRed
                        : const Color(0xFFDCE1E8),
                    width: isCardSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    // custom radio
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isCardSelected
                              ? AppColors.primaryRed
                              : const Color(0xFFB0B7C3),
                          width: 2,
                        ),
                      ),
                      child: isCardSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryRed,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: TranslatedText(
                        'Card payment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.black,
                        ),
                      ),
                    ),
                    const TranslatedText(
                      'VISA · Mastercard',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryRed,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 13),
            Center(
              child: TranslatedText(
                'Click Pay with card to enter your card on this page.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.black),
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _isCardPaying ? null : _payWithCard,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: double.infinity,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: AppColors.BgGradient,
                ),
                child: const Center(
                  child: TranslatedText(
                    'Pay With Card',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),
            Center(
              child: TranslatedText(
                'The amount is added only after Stripe confirms the payment.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.black),
              ),
            ),
          ],

          if (widget.netBankingReady == true) ...[
            const SizedBox(height: 13),
            const TranslatedText(
              'Direct bank transfer',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.banks.map((b) {
                final bool sel = b['id']?.toString() == bank?['id']?.toString();
                return InkWell(
                  onTap: () =>
                      setState(() => selectedBankId = b['id']?.toString()),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 176,
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: sel
                            ? AppColors.primaryRed
                            : const Color(0xFFDCE1E8),
                        width: sel ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 37,
                          decoration: BoxDecoration(
                            color: _hex(b['brand_color']?.toString()),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: TranslatedText(
                              (b['abbr'] ?? '').toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: TranslatedText(
                            (b['name'] ?? '').toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFDCE1E8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TranslatedText(
                    'Transfer to our account',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SelectableText(
                    lines.join('\n'),
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Pay button (greyed out when net banking isn't ready)
            Opacity(
              opacity: 0.5,
              child: InkWell(
                onTap: null,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: AppColors.BgGradient,
                  ),
                  child: const Center(
                    child: TranslatedText(
                      'Pay With Net Banking',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TranslatedText(
                'Pay with net banking is disabled for INR.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.black),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, bool enabled) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: enabled ? AppColors.pink : const Color(0xFFEDEDED),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TranslatedText(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: enabled ? AppColors.primaryRed : Colors.black45,
        ),
      ),
    );
  }
}
