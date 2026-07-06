import 'package:flutter/services.dart';
import '../models/balance.dart';
import '../models/usage.dart';

class WidgetService {
  static final WidgetService _instance = WidgetService._();
  WidgetService._();
  static WidgetService get instance => _instance;

  static const _channel = MethodChannel('com.deepseekmonitor/widget');

  BalanceInfo? _balance;
  UsageResult? _usage;

  void setBalance(BalanceInfo? balance) {
    _balance = balance;
    _update();
  }

  void setUsage(UsageResult? usage) {
    _usage = usage;
    _update();
  }

  void _update() {
    final balance = _balance;
    final usage = _usage;

    final balanceStr = balance != null
        ? '${balance.totalBalance} ${balance.currency}'
        : '--';
    final costStr = usage != null
        ? '¥${usage.monthCost.toStringAsFixed(2)}'
        : '--';

    int totalTokens = 0;
    if (usage != null) {
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      for (final d in usage.days) {
        if (d.date.compareTo(todayStr) <= 0) {
          totalTokens += d.totalTokens;
        }
      }
    }

    final tokenStr = totalTokens > 0
        ? _formatToken(totalTokens)
        : '--';

    try {
      _channel.invokeMethod('updateWidget', {
        'balance': balanceStr,
        'monthCost': costStr,
        'totalTokens': tokenStr,
      });
    } catch (_) {}
  }

  String _formatToken(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}
