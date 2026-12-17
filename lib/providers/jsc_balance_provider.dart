import 'package:flutter/material.dart';
import 'package:junubullion/services/session_manager.dart';
import 'package:junubullion/widgets/jsc/jsc_balance_section.dart';

class JscBalanceProvider extends ChangeNotifier {
  bool isBalancesUnlocked = false;

  String jscGoldBalance = '...';
  String jscGoldUnit = '';

  String jscSilverBalance = '...';
  String jscSilverUnit = '';

  String gspGoldBalance = '...';
  String gspGoldUnit = '';

  String gspSilverBalance = '...';
  String gspSilverUnit = '';

  void setWalletData({
    required String jscGoldBalance,
    required String jscGoldUnit,
    required String jscSilverBalance,
    required String jscSilverUnit,
    required String gspGoldBalance,
    required String gspGoldUnit,
    required String gspSilverBalance,
    required String gspSilverUnit,
  }) {
    this.jscGoldBalance = jscGoldBalance;
    this.jscGoldUnit = jscGoldUnit;

    this.jscSilverBalance = jscSilverBalance;
    this.jscSilverUnit = jscSilverUnit;

    this.gspGoldBalance = gspGoldBalance;
    this.gspGoldUnit = gspGoldUnit;

    this.gspSilverBalance = gspSilverBalance;
    this.gspSilverUnit = gspSilverUnit;

    notifyListeners();
  }

  bool isLoading = false;
  bool _disposed = false;

  JscBalanceProvider() {
    balanceUnlockedNotifier.addListener(_onGlobalUnlockChanged);
    loadUnlockStatus();
  }

  void _onGlobalUnlockChanged() {
    final value = balanceUnlockedNotifier.value;

    if (isBalancesUnlocked == value) return;

    isBalancesUnlocked = value;
    notifyListeners();
  }

  Future<void> loadUnlockStatus() async {
    // Let the current build finish before notifying anyone.
    await Future.microtask(() {});
    if (_disposed) return;

    isLoading = true;
    notifyListeners();

    bool unlocked = false;
    try {
      unlocked = await SessionManager.isJscBalanceUnlocked();
    } catch (e) {
      debugPrint('JSC BalanceProvider load error: $e');
    }
    if (_disposed) return;

    isBalancesUnlocked = unlocked;
    isLoading = false;

    if (balanceUnlockedNotifier.value != unlocked) {
      balanceUnlockedNotifier.value = unlocked;
    }

    notifyListeners();
  }

  void setUnlocked(bool value) {
    isBalancesUnlocked = value;

    if (balanceUnlockedNotifier.value != value) {
      balanceUnlockedNotifier.value = value;
    }

    notifyListeners();
  }

  Future<void> resetBalancesUnlocked() async {
    isBalancesUnlocked = false;

    if (balanceUnlockedNotifier.value) {
      balanceUnlockedNotifier.value = false;
    }

    await SessionManager.clearBalanceUnlocked();

    notifyListeners();

    debugPrint('JSC BalanceProvider -> balances reset successfully.');
  }

  void clearUnlockStatus() {
    isBalancesUnlocked = false;

    if (balanceUnlockedNotifier.value) {
      balanceUnlockedNotifier.value = false;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    balanceUnlockedNotifier.removeListener(_onGlobalUnlockChanged);
    super.dispose();
  }
}
