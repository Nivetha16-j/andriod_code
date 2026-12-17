import 'dart:async';
import 'package:flutter/material.dart';
import 'package:junubullion/widgets/custom_invesment_popup.dart';
import 'package:junubullion/widgets/navigator.dart';

class InvestmentPopupManager {
  static Timer? _timer;
  static bool _isScheduledOrShowing = false;

  static void scheduleAfterHome() {
    if (_isScheduledOrShowing) return;

    _isScheduledOrShowing = true;

    _timer?.cancel();

    _timer = Timer(const Duration(seconds: 10), () async {
      final context = navigatorKey.currentContext;

      if (context == null) {
        _isScheduledOrShowing = false;
        return;
      }

      try {
        await showInvestmentPlansPopup(context);
      } finally {
        _isScheduledOrShowing = false;
        _timer = null;
      }
    });
  }

  static void cancel() {
    _timer?.cancel();
    _timer = null;
    _isScheduledOrShowing = false;
  }
}
