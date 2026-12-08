import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:junubullion/providers/currency_provider.dart';
import 'package:junubullion/screens/plans/jsc/add_money.dart';
import 'package:junubullion/screens/plans/jsc/withdraw.dart';
import 'package:junubullion/services/jsc_services.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:junubullion/widgets/home/custom_bottomnavigationbar.dart';
import 'package:junubullion/widgets/home/custom_drawer.dart';
import 'package:junubullion/widgets/home/custom_appbar.dart';
import 'package:provider/provider.dart';

class JscWalletScreen extends StatefulWidget {
  const JscWalletScreen({super.key});

  @override
  State<JscWalletScreen> createState() => _JscWalletScreenState();
}

class _JscWalletScreenState extends State<JscWalletScreen> {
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
      //   selectedMenu: 'My Wallet',
      //   child: SingleChildScrollView(
      //     padding: const EdgeInsets.fromLTRB(16, 10, 14, 20),
      //     child: const JscWallet(),
      //   ),
      // ),
      body: SingleChildScrollView(
        // padding: const EdgeInsets.fromLTRB(16, 10, 14, 20),
        child: const JscWallet(),
      ),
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

class JscWallet extends StatefulWidget {
  const JscWallet({super.key});

  @override
  State<JscWallet> createState() => _JscWalletState();
}

class _JscWalletState extends State<JscWallet> {
  bool isLoading = true;
  String? error;
  Timer? _walletTimer;
  String currencyCode = '';
  String currencySymbol = '';
  String balance = '0.00';
  String available = '0.00';
  String walletAvailable = '0.00';
  String onHold = '0.00';
  String walletId = '-';

  double priceVal = 0.00;

  String? _lastCurrency;
  int _requestId = 0;
  int selectedTab = 0;

  Map walletBeneficiary = {};
  List<Map<String, dynamic>> walletBanks = [];
  bool walletNetBankingReady = false;
  bool walletPayNowReady = false;
  bool walletCardReady = false;

  List<Map<String, dynamic>> _activities = [];

  static const Map<String, String> _symbols = {
    'USD': 'US\$',
    'SGD': 'S\$',
    'CAD': 'C\$',
    'INR': '₹',
    'EUR': '€',
    'AED': 'AED',
    'CNY': '¥',
    'NTD': 'NT\$',
  };

  @override
  void initState() {
    super.initState();

    // _fetchWallet();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final currencyProvider = context.read<CurrencyProvider>();

      final currency = currencyProvider.selectedCurrency;

      if (currency != _lastCurrency) {
        _lastCurrency = currency;
        isLoading = true; // build runs right after, so no setState needed here
        error = null;
        _fetchBalance(currency);
      }
    });

    // _walletTimer = Timer.periodic(const Duration(seconds: 10), (_) {
    //   _fetchWallet();
    // });
  }

  @override
  void dispose() {
    _walletTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final currency = Provider.of<CurrencyProvider>(context).selectedCurrency;
    if (currency == _lastCurrency) return;
    _lastCurrency = currency;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        isLoading = true;
        error = null;
      });
      _fetchBalance(currency);
    });
  }

  Future<void> _fetchBalance(String currency) async {
    final int requestId = ++_requestId;

    try {
      final res = await JscService.getWallet(currency: currency);
      if (!mounted || requestId != _requestId) return;

      final data = Map<String, dynamic>.from(res['data'] ?? {});
      final cash = Map<String, dynamic>.from(data['walletCash'] ?? {});

      final code = (data['selectedCurrency'] ?? currency).toString();
      final symbol = _symbols[code] ?? code;

      final avail = _num(cash['available']);
      final hold = _num(cash['on_hold']);

      final activity = (data['recentActivity'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      log(
        'JSC Wallet data: $res..... $data.......$cash.......$code.......$symbol.......$avail.......$hold.......$activity',
      );

      setState(() {
        walletBeneficiary = Map<String, dynamic>.from(
          data['walletBeneficiary'] ?? {},
        );
        walletBanks = (data['walletBanks'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        walletNetBankingReady = data['walletNetBankingReady'] == true;
        walletPayNowReady = data['walletPayNowReady'] == true;
        walletCardReady = data['walletCardReady'] == true;

        priceVal = avail;
        currencyCode = code;
        currencySymbol = symbol;
        balance = (avail + hold).toStringAsFixed(2);
        walletAvailable = avail.toStringAsFixed(2);
        available = '$symbol ${avail.toStringAsFixed(2)}';
        onHold = '$symbol ${hold.toStringAsFixed(2)}';
        walletId = cash['walletId']?.toString() ?? '-';
        _activities = activity;
        isLoading = false;
        error = null;
      });
    } catch (e) {
      debugPrint('Wallet API error: $e');
      if (!mounted || requestId != _requestId) return;
      setState(() {
        isLoading = false;
        error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _refreshWallet({bool retryAfterDelay = false}) async {
    final currency = _lastCurrency ?? 'USD';
    await _fetchBalance(currency);

    // Card payments are confirmed by Stripe's webhook, so the entry can
    // appear a moment later. Fetch once more to catch it.
    if (retryAfterDelay) {
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      await _fetchBalance(currency);
    }
  }

  double _num(dynamic v) =>
      double.tryParse(v?.toString().replaceAll(',', '') ?? '') ?? 0.0;

  final List<Map<String, dynamic>> tabs = [
    {
      'title': 'Add money',
      'subtitle': 'Top up your wallet',
      'icon': "assets/plus.png",
    },

    {
      'title': 'Withdraw',
      'subtitle': 'Move money out',
      'icon': "assets/withdraw.png",
    },
  ];

  Widget _activityRow({
    required String title,
    required String date,
    required String amount,
    String? status,
    bool isCredit = true,
  }) {
    final Color amountColor = _statusColor(status);
    final bool pending = status == 'pending';

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFDCE9F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TranslatedText(
              isCredit ? '+' : '−',
              style: TextStyle(
                color: amountColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TranslatedText(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                TranslatedText(
                  pending ? '$date · Pending' : date,
                  style: const TextStyle(fontSize: 12, color: AppColors.black),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: TranslatedText(
              amount,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _activityAmount(Map<String, dynamic> a) {
    final symbol = a['symbol']?.toString() ?? '';
    final n = double.tryParse(a['amount']?.toString() ?? '');
    if (n == null) return '';

    final sign = a['direction'] == 'credit' ? '+ ' : '- ';
    return '$sign$symbol ${n.toStringAsFixed(2)}';
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'completed':
      case 'success':
        return const Color(0xFF1E9E4A);
      // return AppColors.yellow;
      case 'pending':
      case 'failed':
      case 'cancelled':
        return const Color(0xFFD32F2F);
      default: // pending
        return const Color(0xFFE08A00);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            // padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: AppColors.yellowBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.pinkBorder, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TranslatedText(
                    'My Wallet',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black,
                    ),
                  ),
                ),

                // const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: const TranslatedText(
                    'See your balance, add money, transfer an amount, or withdraw.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.black,
                    ),
                  ),
                ),

                // const SizedBox(height: 15),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: isLoading
                      ? const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : error != null
                      ? Column(
                          children: [
                            TranslatedText(
                              error!,
                              style: const TextStyle(color: AppColors.black),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() => isLoading = true);
                                _fetchBalance(_lastCurrency ?? 'USD');
                              },
                              child: const TranslatedText('Retry'),
                            ),
                          ],
                        )
                      : JscWalletBalanceSection(
                          currencyCode: currencyCode,
                          currencySymbol: currencySymbol,
                          walletAvailable: walletAvailable,
                          balance: balance,
                          available: available,
                          onHold: onHold,
                          walletId: walletId,
                        ),
                ),
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: List.generate(tabs.length, (index) {
              final bool isSelected = selectedTab == index;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        selectedTab = index;
                      });
                    },
                    child: Container(
                      height: 55,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: AppColors.yellowBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryRed
                              : const Color(0xFFE5E5E5),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 34,
                            width: 34,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryRed
                                  : const Color(0xFFF7F1E5),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Image.asset(
                              tabs[index]['icon'],
                              color: isSelected
                                  ? AppColors.white
                                  : AppColors.primaryRed,
                              height: 20,
                              width: 20,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TranslatedText(
                                  tabs[index]['title'],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                TranslatedText(
                                  tabs[index]['subtitle'],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primaryRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        // const SizedBox(height: 15),

        // SELECTED TAB CONTENT
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: selectedTab == 0
              ? AddMoneyContent(
                  key: ValueKey(currencyCode),
                  currencyCode: currencyCode,
                  currencySymbol: currencySymbol,
                  beneficiary: walletBeneficiary,
                  banks: walletBanks,
                  netBankingReady: walletNetBankingReady,
                  payNowReady: walletPayNowReady,
                  cardReady: walletCardReady,
                  onPaymentSuccess: () => _refreshWallet(retryAfterDelay: true),
                )
              : WithdrawContent(
                  key: ValueKey('withdraw_$currencyCode'),
                  currencyCode: currencyCode,
                  currencySymbol: currencySymbol,
                  availableBalance: available,
                  price: priceVal,
                  onSuccess: () => _refreshWallet(),
                ),
        ),

        Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 8.0, left: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TranslatedText(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
                ),
              ),

              const SizedBox(height: 5),

              if (_activities.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: TranslatedText(
                    'No recent activity',
                    style: TextStyle(fontSize: 14, color: AppColors.black),
                  ),
                )
              else
                ..._activities.map(
                  (a) => _activityRow(
                    title: (a['title'] ?? a['type'] ?? '-').toString(),
                    date: (a['created_at_label'] ?? a['date'] ?? '').toString(),
                    amount: _activityAmount(a),
                    status: a['status']?.toString(),
                    isCredit: a['direction'] == 'credit',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class JscWalletBalanceSection extends StatelessWidget {
  final String currencyCode; // "USD"
  final String currencySymbol; // "US$"
  final String balance; // "1.05"
  final String available; // "US$ 1.05"
  final String onHold; // "US$ 0.00"
  final String walletId; // "JUNU-00195"
  final String walletAvailable; // "US$ 1.05"

  const JscWalletBalanceSection({
    super.key,
    required this.currencyCode,
    required this.currencySymbol,
    required this.balance,
    required this.available,
    required this.onHold,
    required this.walletId,
    required this.walletAvailable,
  });

  static const Color _label = Color(0xFFF2B27A);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: AppColors.BgGradient,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- top: balance + wallet icon ----------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TranslatedText(
                      'Wallet Balance',
                      style: TextStyle(
                        color: _label,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        TranslatedText(
                          currencySymbol,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: TranslatedText(
                              walletAvailable,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 44,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.pink,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: 5.0,
                          bottom: 5.0,
                          left: 16,
                          right: 16,
                        ),
                        child: TranslatedText(
                          currencyCode,
                          style: const TextStyle(
                            color: AppColors.primaryRed,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 30,
                height: 30,

                child: Image.asset('assets/walletBal.png'),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Divider(color: AppColors.yellowBg, height: 1),
          const SizedBox(height: 14),

          // ---------- bottom: available / on hold / wallet id ----------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _info('Available', available),
              _info('On hold', onHold),
              _info('Wallet ID', walletId),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TranslatedText(
            label,
            style: const TextStyle(
              color: AppColors.yellow,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TranslatedText(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
