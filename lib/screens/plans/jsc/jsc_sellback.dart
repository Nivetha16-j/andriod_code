import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:junubullion/models/plans.dart';
import 'package:junubullion/providers/currency_provider.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/services/gsp_service.dart';
import 'package:junubullion/services/jsc_services.dart';
import 'package:junubullion/services/session_manager.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:junubullion/widgets/home/custom_bottomnavigationbar.dart';
import 'package:junubullion/widgets/home/custom_drawer.dart';
import 'package:junubullion/widgets/home/custom_appbar.dart';
import 'package:junubullion/screens/plans/custom_sellbackdialog.dart';
import 'package:junubullion/widgets/jsc/jsc_balance_section.dart';
import 'package:provider/provider.dart';
import 'dart:async';

class JscSellBackScreen extends StatefulWidget {
  const JscSellBackScreen({super.key});

  @override
  State<JscSellBackScreen> createState() => _JscSellBackScreenState();
}

class _JscSellBackScreenState extends State<JscSellBackScreen> {
  @override
  Widget build(BuildContext context) {
    const int currentIndex = 0;

    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      backgroundColor: const Color(0xffFAFAF8),
      key: scaffoldKey,
      drawer: const CustomDrawer(),
      appBar: CustomAppBar(scaffoldKey: scaffoldKey),
      // body: PlansLayout(
      //   plans: Plans.jsc,
      //   selectedMenu: 'Sell Back Request',
      //   child: SingleChildScrollView(
      //     padding: const EdgeInsets.fromLTRB(16, 10, 14, 20),
      //     child: const JscSellBackContent(),
      //   ),
      // ),
      body: SingleChildScrollView(child: const JscSellBackContent()),
      bottomNavigationBar: CustomBottomNavigationBar(
        currentIndex: currentIndex,
        onTap: _switchToTab,
      ),
    );
  }

  void _switchToTab(int index) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => MainScreen(initialIndex: index)),
      (route) => false,
    );
  }
}

class JscSellBackContent extends StatefulWidget {
  const JscSellBackContent({super.key});

  @override
  State<JscSellBackContent> createState() => _JscSellBackContentState();
}

class _JscSellBackContentState extends State<JscSellBackContent> {
  bool isLoadingSellBack = false;

  Map<String, dynamic>? jscSellBackData;
  Map<String, dynamic>? gspSellBackData;

  bool isBalancesUnlocked = false;
  int selectedTab = 0; // 0 = JSC, 1 = GSP
  bool isLoading = true;

  String? errorMessage;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    _fetchSellBackData();

    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _fetchSellBackData(isRefresh: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _refreshTimer = null;

    super.dispose();
  }

  Map<String, dynamic>? get sellBackData {
    return selectedTab == 0 ? jscSellBackData : gspSellBackData;
  }

  Future<void> _fetchSellBackData({bool isRefresh = false}) async {
    try {
      if (!isRefresh && mounted) {
        setState(() {
          isLoading = true;
        });
      }

      await _fetchJscSellBackDetails();

      await _fetchGspSellBackDetails();

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load sell back details.';
      });
    }
  }

  Future<void> _fetchJscSellBackDetails() async {
    final currencyProvider = context.read<CurrencyProvider>();

    final currency = currencyProvider.selectedCurrency;

    final result = await JscService.getSellBackDetails(currency: currency);

    if (result['status'] == true) {
      final data = result['data'];

      log("JSC SELL BACK -> API RESULT: $data");

      jscSellBackData = data is Map<String, dynamic>
          ? Map<String, dynamic>.from(data)
          : {};
    }
  }

  Future<void> _fetchGspSellBackDetails() async {
    final currencyProvider = context.read<CurrencyProvider>();

    final currency = currencyProvider.selectedCurrency;

    final result = await GspService.getSellBackDetails(currency: currency);

    if (result['status'] == true) {
      final data = result['data'];

      log("GSP SELL BACK -> API RESULT: $data");

      gspSellBackData = data is Map<String, dynamic>
          ? Map<String, dynamic>.from(data)
          : {};
    }
  }

  Future<void> _fetchSellBackDetails() async {
    if (!mounted) return;

    final unlocked = await SessionManager.isJscBalanceUnlocked();

    if (!mounted) return;

    if (!unlocked) {
      setState(() {
        isBalancesUnlocked = false;
        jscSellBackData = null;
        gspSellBackData = null;
        isLoadingSellBack = false;
      });

      debugPrint('SELL BACK -> Fetch cancelled because balances are locked.');

      return;
    }

    setState(() {
      isLoadingSellBack = true;
    });

    try {
      final currencyProvider = Provider.of<CurrencyProvider>(
        context,
        listen: false,
      );

      final currency = currencyProvider.selectedCurrency;

      debugPrint('SELL BACK -> Fetching details with currency: $currency');

      final result = await JscService.getSellBackDetails(currency: currency);

      debugPrint('SELL BACK -> API RESULT: $result');

      if (!mounted) return;

      if (result['status'] == true) {
        final dynamic data = result['data'];

        final Map<String, dynamic> parsedData = data is Map<String, dynamic>
            ? Map<String, dynamic>.from(data)
            : <String, dynamic>{};

        final stillUnlocked = await SessionManager.isJscBalanceUnlocked();

        if (!mounted) return;

        if (!stillUnlocked) {
          setState(() {
            isBalancesUnlocked = false;
            jscSellBackData = null;
            gspSellBackData = null;
          });

          debugPrint('SELL BACK -> Session became locked. Data discarded.');

          return;
        }

        setState(() {
          isBalancesUnlocked = true;
          jscSellBackData = parsedData;
        });
      } else {
        setState(() {
          jscSellBackData = null;
          gspSellBackData = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TranslatedText(
              result['message']?.toString() ??
                  'Unable to fetch sell back details.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('SELL BACK -> API error: $e');

      if (!mounted) return;

      setState(() {
        jscSellBackData = null;
        gspSellBackData = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TranslatedText('Failed to refresh sell back details.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoadingSellBack = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(gradient: AppColors.BgGradient),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TranslatedText(
                'Sell Back Request',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 10),

              const TranslatedText(
                'Request to sell back your digital gold or silver holdings for cash.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 15),

        JscBalanceSection(
          showBalances: false,

          onUnlocked: () async {
            if (!mounted) return;

            debugPrint('SELL BACK -> Wallet unlocked.');

            setState(() {
              isBalancesUnlocked = true;
              jscSellBackData = null;
              gspSellBackData = null;
            });

            if (selectedTab == 0) {
              await _fetchJscSellBackDetails();
            } else {
              await _fetchGspSellBackDetails();
            }
          },
        ),

        // const SizedBox(height: 20),
        _buildSellBackCard(),
      ],
    );
  }

  Widget _buildSellBackCard() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    selectedTab = 0;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selectedTab == 0
                        ? AppColors.primaryRed
                        : const Color(0xFFF0F2F5),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: TranslatedText(
                    'JSC Sell Back',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selectedTab == 0 ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              GestureDetector(
                onTap: () {
                  setState(() {
                    selectedTab = 1;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selectedTab == 1
                        ? AppColors.primaryRed
                        : const Color(0xFFF0F2F5),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: TranslatedText(
                    'GSP Sell Back',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selectedTab == 1 ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.primaryRed,
              borderRadius: BorderRadius.all(Radius.circular(7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TranslatedText(
                  'Sell Back for Cash',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                ),

                const SizedBox(height: 4),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 17, 10, 16),
                  decoration: BoxDecoration(
                    color: AppColors.lightRed,
                    // border: Border.all(color: const Color(0xFFFFB52E), width: 1.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const TranslatedText(
                    'Sell your digital holdings back to Junu Bullion at the live spot price. Enter your bank details and confirm the amount — we will transfer the payout to your account.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                      color: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                if (isLoadingSellBack)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 25),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (!isBalancesUnlocked)
                  _buildLockedMessage()
                else if (sellBackData != null)
                  _buildSellBackDetails()
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLockedMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 17, 10, 16),
      decoration: BoxDecoration(
        color: AppColors.lightRed,
        // border: Border.all(color: const Color(0xFFFFB52E), width: 1.2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const TranslatedText(
        'Unlock your balances to sell back holdings.',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.25,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSellBackDetails() {
    final bool isJsc = selectedTab == 0;

    final gold = isJsc
        ? (sellBackData?['gold'] as Map<String, dynamic>? ?? {})
        : (sellBackData?['summary']?['gold'] as Map<String, dynamic>? ?? {});

    final silver = isJsc
        ? (sellBackData?['silver'] as Map<String, dynamic>? ?? {})
        : (sellBackData?['summary']?['silver'] as Map<String, dynamic>? ?? {});

    final List<dynamic> sellBacks = isJsc
        ? (sellBackData?['sell_backs'] as List<dynamic>? ?? [])
        : (sellBackData?['sellBackRequests'] as List<dynamic>? ?? []);

    final goldBalance = gold['balance']?.toString() ?? '0.0000';

    final goldUnit = gold['unit']?.toString() ?? 'gram';
    final goldMarketRate = (gold['market_rate'] ?? gold['spot_price'] ?? 0)
        .toString();

    final silverMarketRate =
        (silver['market_rate'] ?? silver['spot_price'] ?? 0).toString();

    final silverBalance = silver['balance']?.toString() ?? '0.0000';

    final silverUnit = silver['unit']?.toString() ?? 'gram';

    final currency = sellBackData?['currency']?.toString() ?? '';

    final currencySymbol = _currencySymbol(currency);

    debugPrint('ACTIVE TAB => ${selectedTab == 0 ? 'JSC' : 'GSP'}');

    debugPrint('ACTIVE DATA => $sellBackData');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSellBackMetalRow(
          metal: 'Gold',
          balance: goldBalance,
          unit: goldUnit,
          spotPrice: '$currencySymbol$goldMarketRate',
          enabled: _canSellGold(goldBalance, goldUnit),
        ),

        const SizedBox(height: 8),

        _buildSellBackMetalRow(
          metal: 'Silver',
          balance: silverBalance,
          unit: silverUnit,
          spotPrice: '$currencySymbol$silverMarketRate',
          enabled: _canSellSilver(silverBalance, silverUnit),
        ),

        const SizedBox(height: 12),

        _buildMinimumBalanceMessage(
          goldBalance: goldBalance,
          goldUnit: goldUnit,
          silverBalance: silverBalance,
          silverUnit: silverUnit,
        ),

        if (sellBacks.isNotEmpty) ...[
          const SizedBox(height: 25),
          _buildSellBackRequestsTable(sellBacks),
        ],
      ],
    );
  }

  Widget _buildSellBackMetalRow({
    required String metal,
    required String balance,
    required String unit,
    required String spotPrice,
    required bool enabled,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    metal,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                  ),

                  TranslatedText(
                    'Available: $balance $unit',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.white,
                    ),
                  ),

                  TranslatedText(
                    'Spot: $spotPrice / $unit',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10),

            SizedBox(
              width: 100,
              height: 35,
              child: ElevatedButton(
                onPressed: enabled
                    ? () async {
                        final bool? submitted = await showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (dialogContext) {
                            return SellBackDialog(
                              plan: selectedTab == 0 ? Plans.jsc : Plans.gsp,
                              metal: metal,
                              balance: balance,
                              unit: unit,
                              spotPrice: spotPrice,
                            );
                          },
                        );

                        if (!mounted) return;

                        if (submitted == true) {
                          debugPrint(
                            'SELL BACK -> '
                            'Request submitted successfully.',
                          );

                          // await _fetchSellBackDetails();

                          if (selectedTab == 0) {
                            await _fetchJscSellBackDetails();
                          } else {
                            await _fetchGspSellBackDetails();
                          }

                          setState(() {});
                          if (!mounted) return;

                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: TranslatedText(
                                  'Sell Back request submitted successfully.',
                                ),
                              ),
                            );
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD20D2D),
                  disabledBackgroundColor: const Color(0xFFC9C9C9),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const TranslatedText(
                  'Sell Back',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Container(height: 1, color: const Color(0xFFE8E3E3)),
      ],
    );
  }

  Widget _buildSellBackRequestsTable(List<dynamic> sellBacks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TranslatedText(
          'Sell Back Requests',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),

        const SizedBox(height: 4),

        const TranslatedText(
          'Track the status of your sell back and bank transfer requests.',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppColors.white,
          ),
        ),

        const SizedBox(height: 20),

        Container(
          width: double.infinity,
          decoration: const BoxDecoration(color: Colors.white),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              columnWidths: const {
                0: FixedColumnWidth(145),
                1: FixedColumnWidth(80),
                2: FixedColumnWidth(90),
                3: FixedColumnWidth(90),
                4: FixedColumnWidth(90),
                5: FixedColumnWidth(210),
                6: FixedColumnWidth(90),
              },
              border: const TableBorder(
                horizontalInside: BorderSide(
                  color: Color(0xFFE8E3E3),
                  width: 1,
                ),
                bottom: BorderSide(color: Color(0xFFE8E3E3), width: 1),
              ),
              children: [
                TableRow(
                  children: [
                    _buildTableHeader('REFERENCE'),
                    _buildTableHeader('METAL'),
                    _buildTableHeader('QUANTITY'),
                    _buildTableHeader('PAYOUT'),
                    _buildTableHeader('STATUS'),
                    _buildTableHeader('EXPECTED TRANSFER'),
                    _buildTableHeader('DATE'),
                  ],
                ),

                ...sellBacks.map((item) {
                  final sellBack = item as Map<String, dynamic>;

                  return TableRow(
                    children: [
                      _buildReferenceCell(
                        sellBack['reference_number']?.toString() ?? '-',
                      ),

                      _buildTableCell(
                        _capitalize(sellBack['metal_type']?.toString() ?? '-'),
                      ),

                      _buildTableCell(
                        '${sellBack['amount']?.toString() ?? '0'} '
                        '${_getSellBackUnit(sellBack)}',
                      ),

                      _buildTableCell(
                        '${_currencySymbol(sellBack['currency']?.toString() ?? '')}'
                        '${sellBack['payout_value']?.toString() ?? '0'}',
                      ),

                      _buildStatusCell(sellBack['status']?.toString() ?? ''),

                      _buildExpectedTransferCell(
                        sellBack['status']?.toString() ?? '',
                      ),

                      _buildDateCell(sellBack['created_at']?.toString()),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTableHeader(String text) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      alignment: Alignment.centerLeft,
      child: TranslatedText(
        text,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: Color(0xFF807878),
        ),
      ),
    );
  }

  Widget _buildTableCell(String text) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      alignment: Alignment.centerLeft,
      child: TranslatedText(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w400,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _buildReferenceCell(String reference) {
    final parts = reference.split('-');

    String firstLine = reference;
    String? secondLine;

    if (parts.length >= 3) {
      firstLine = '${parts[0]}-${parts[1]}';
      secondLine = parts.sublist(2).join('-');
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TranslatedText(
            firstLine,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),

          if (secondLine != null)
            TranslatedText(
              secondLine,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusCell(String status) {
    final normalizedStatus = status.toLowerCase();

    Color backgroundColor;
    Color textColor;

    switch (normalizedStatus) {
      case 'approved':
      case 'paid':
        backgroundColor = const Color(0xFFE8F7E8);
        textColor = const Color(0xFF2E7D32);
        break;

      case 'rejected':
        backgroundColor = const Color(0xFFFFE8E8);
        textColor = const Color(0xFFC62828);
        break;

      case 'pending':
      default:
        backgroundColor = const Color(0xFFFFF3D9);
        textColor = const Color(0xFFE58A00);
        break;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: TranslatedText(
          _capitalize(status),
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildExpectedTransferCell(String status) {
    String text;

    switch (status.toLowerCase()) {
      case 'paid':
        text = 'Payment has been credited to your bank account.';
        break;

      case 'rejected':
        text = 'Your sell back request has been rejected.';
        break;

      case 'approved':
      case 'pending':
      default:
        text =
            'Payment will be credited to your bank account within up to 24 hours.';
        break;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      alignment: Alignment.centerLeft,
      child: TranslatedText(
        text,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w400,
          height: 1.3,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _buildDateCell(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return _buildTableCell('-');
    }

    try {
      final date = DateTime.parse(dateString).toLocal();

      final month = _monthName(date.month);

      final formattedDate = '$month ${date.day}, ${date.year}';

      return Container(
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
        alignment: Alignment.centerLeft,
        child: TranslatedText(
          formattedDate,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w400,
            color: Colors.black,
          ),
        ),
      );
    } catch (e) {
      return _buildTableCell(dateString);
    }
  }

  String _getSellBackUnit(Map<String, dynamic> sellBack) {
    if (sellBack['unit'] != null) {
      return sellBack['unit'].toString();
    }

    return 'g';
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[month - 1];
  }

  // ---------------- MINIMUM BALANCES ----------------

  // JSC: 50 g gold, 1 kg silver. GSP: 10 g gold, 200 g silver.
  double get _minGoldGrams => selectedTab == 0 ? 50 : 10;
  double get _minSilverGrams => selectedTab == 0 ? 1000 : 200;

  double _toGrams(String value, String unit) {
    final amount = double.tryParse(value) ?? 0;
    final u = unit.toLowerCase();

    if (u.contains('kg')) return amount * 1000;
    if (u.contains('oz') || u.contains('ounce')) return amount * 31.1035;
    return amount;
  }

  bool _canSellGold(String value, String unit) {
    return _toGrams(value, unit) >= _minGoldGrams;
  }

  bool _canSellSilver(String value, String unit) {
    return _toGrams(value, unit) >= _minSilverGrams;
  }

  Widget _buildMinimumBalanceMessage({
    required String goldBalance,
    required String goldUnit,
    required String silverBalance,
    required String silverUnit,
  }) {
    if (_canSellGold(goldBalance, goldUnit) ||
        _canSellSilver(silverBalance, silverUnit)) {
      return const SizedBox.shrink();
    }

    final limits = selectedTab == 0
        ? '50 g of Gold or 1 kg of Silver'
        : '10 g of Gold or 200 g of Silver';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        border: Border.all(color: const Color(0xFFFFB52E), width: 1.2),
        borderRadius: BorderRadius.circular(7),
      ),
      child: TranslatedText(
        'Minimum balance required for a Sell Back request: $limits. '
        'Please increase your balance to become eligible for a Sell Back request.',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.25,
          color: Color(0xFF8A5A00),
        ),
      ),
    );
  }

  String _currencySymbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'USD':
        return '\$';

      case 'EUR':
        return '€';

      case 'GBP':
        return '£';

      case 'SGD':
        return 'S\$';

      case 'INR':
        return '₹';

      default:
        return '$currency ';
    }
  }
}
