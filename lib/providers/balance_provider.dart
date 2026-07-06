import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/balance.dart';
import '../services/balance_service.dart';
import '../services/widget_service.dart';

class BalanceProvider extends ChangeNotifier {
  final BalanceService _service = BalanceService();
  BalanceResult? _balance;
  String? _error;
  bool _isLoading = false;

  BalanceResult? get balance => _balance;
  String? get error => _error;
  bool get isLoading => _isLoading;

  BalanceInfo? get defaultBalance =>
      _balance?.balanceInfos.isNotEmpty == true
          ? _balance!.balanceInfos.first
          : null;

  Future<void> fetchBalance(String token) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _balance = await _service.fetchBalance(token);
      WidgetService.instance.setBalance(defaultBalance);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }

  void setBalanceFromWebView(Map<String, dynamic> data) {
    try {
      _balance = BalanceResult.fromJson(data);
      _error = null;
      WidgetService.instance.setBalance(defaultBalance);
      notifyListeners();
    } catch (e) {
      _error = '余额数据解析失败';
    }
  }

  void loadFromJson(String jsonStr) {
    try {
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      _balance = BalanceResult.fromJson(data);
      _error = null;
      WidgetService.instance.setBalance(defaultBalance);
      notifyListeners();
    } catch (_) {}
  }
}
