import 'package:flutter/material.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'dart:developer';
import 'package:junubullion/services/jsc_services.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';

class WithdrawContent extends StatefulWidget {
  final String currencyCode;
  final String currencySymbol;
  final String availableBalance;
  final price;

  final Future<void> Function()? onSuccess;

  const WithdrawContent({
    super.key,
    required this.currencyCode,
    required this.currencySymbol,
    required this.availableBalance,
    required this.price,
    this.onSuccess,
  });

  @override
  State<WithdrawContent> createState() => _WithdrawContentState();
}

class _WithdrawContentState extends State<WithdrawContent> {
  final TextEditingController accountHolderController = TextEditingController();
  final TextEditingController bankNameController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController swiftController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool isSubmitting = false;

  final List<String> amounts = [
    '50.00',
    '100.00',
    '250.00',
    '500.00',
    '1,000.00',
  ];

  String selectedAmount = '50.00';

  @override
  void dispose() {
    accountHolderController.dispose();
    bankNameController.dispose();
    accountNumberController.dispose();
    swiftController.dispose();
    super.dispose();
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TranslatedText(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.8,
            color: Color(0xFF59677D),
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return '$label is required';
            }
            return null;
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFDCE1E8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFDCE1E8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.primaryRed),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _withdraw() async {
    if (!_formKey.currentState!.validate()) return;

    final double withdrawAmount =
        double.tryParse(selectedAmount.replaceAll(',', '')) ?? 0.0;

    final double availableAmount =
        double.tryParse(widget.price.toString().replaceAll(',', '')) ?? 0.0;

    if (withdrawAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TranslatedText('Please select a valid amount.'),
        ),
      );
      return;
    }

    if (withdrawAmount > availableAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TranslatedText('Insufficient available balance.'),
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final response = await JscService.addWithdraw(
        currency: widget.currencyCode,
        amount: withdrawAmount.toStringAsFixed(2),
        cusName: accountHolderController.text.trim(),
        bankName: bankNameController.text.trim(),
        accountNumber: accountNumberController.text.trim(),
        routingCode: swiftController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TranslatedText(
            response['message']?.toString() ??
                'Withdrawal request submitted successfully.',
          ),
        ),
      );

      // Clear fields after successful submission
      accountHolderController.clear();
      bankNameController.clear();
      accountNumberController.clear();
      swiftController.clear();

      setState(() {
        selectedAmount = amounts.first;
      });

      await widget.onSuccess?.call(); // refresh wallet + recent activity
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TranslatedText(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    log('Available Balance: ${widget.price}');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E5E5)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TranslatedText(
              'Withdraw',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),

            const SizedBox(height: 8),

            const TranslatedText(
              'Enter an amount and the bank account that should receive it. Your available balance stays the same until the withdrawal is marked paid.',
              style: TextStyle(
                fontSize: 12,
                height: 1.3,
                color: AppColors.black,
              ),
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

            const SizedBox(height: 10),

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
                  const TranslatedText(
                    'US\$',
                    style: TextStyle(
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
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    setState(() {
                      selectedAmount = amount;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 9,
                    ),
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
                      'US\$ $amount',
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

            const SizedBox(height: 22),
            // Available balance
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFDCE1E8)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: TranslatedText(
                      'AVAILABLE',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF59677D),
                      ),
                    ),
                  ),
                  TranslatedText(
                    '${widget.availableBalance}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            if (widget.price == 0.0)
              const TranslatedText(
                'Add money before you withdraw.',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A9AB2)),
              ),

            if (widget.price == 0.0) const SizedBox(height: 8),

            // Account holder
            _field(
              label: 'Account Holder Name',
              controller: accountHolderController,
            ),

            const SizedBox(height: 14),

            // Bank name
            _field(label: 'Bank Name', controller: bankNameController),

            const SizedBox(height: 14),

            // Account number
            _field(
              label: 'Account Number',
              controller: accountNumberController,
              keyboardType: TextInputType.number,
            ),

            const SizedBox(height: 14),

            // Swift
            _field(label: 'SWIFT / BIC', controller: swiftController),

            const SizedBox(height: 16),

            // Withdraw button
            InkWell(
              onTap: widget.price == 0.0 || isSubmitting ? null : _withdraw,
              borderRadius: BorderRadius.circular(25),
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: AppColors.BgGradient,
                ),
                child: Center(
                  child: isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const TranslatedText(
                          'Withdraw',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            const Center(
              child: TranslatedText(
                'Your available balance is deducted only after the withdrawal is marked paid.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF8A9AB2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
