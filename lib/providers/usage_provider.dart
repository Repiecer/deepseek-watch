import 'package:flutter/foundation.dart';
import '../models/usage.dart';
import '../services/usage_service.dart';
import '../services/widget_service.dart';

class UsageProvider extends ChangeNotifier {
  final UsageService _service = UsageService();
  UsageResult? _usage;
  String? _error;
  bool _isLoading = false;
  int _selectedMonth = 0;
  int _selectedYear = 0;

  UsageResult? get usage => _usage;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> fetchUsage(String token, {int? month, int? year}) async {
    final now = DateTime.now();
    _selectedMonth = month ?? now.month;
    _selectedYear = year ?? now.year;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _usage = await _service.fetchUsage(
        token,
        _selectedMonth,
        _selectedYear,
      );
      WidgetService.instance.setUsage(_usage);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }
}
