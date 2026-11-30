import 'package:flutter/material.dart';
import 'package:junubullion/services/home_services.dart';

class HomeProvider extends ChangeNotifier {
  Map<String, dynamic>? homeData;
  int _requestId = 0;

  bool isLoading = false;
  String? errorMessage;

  bool _isFetching = false;

  static const Map<String, String> unitMap = {
    "Gram": "gram",
    "Ounce": "toz",
    "Kilogram": "kg",
  };

  Future<void> fetchHomeData({
    String currency = "USD",
    String unit = "Gram",
  }) async {
    final int requestId = ++_requestId;

    if (homeData == null) {
      isLoading = true;
      notifyListeners();
    }

    try {
      final data = await ApiService.fetchHomeData(
        currency: currency,
        unit: unitMap[unit] ?? "gram",
      );
      if (requestId != _requestId)
        return; // a newer request superseded this one
      homeData = data;
      errorMessage = null;
    } catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.toString();
    }

    isLoading = false;
    notifyListeners();
  }
}
