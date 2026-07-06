import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ConfigProvider extends ChangeNotifier {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const _tokenKey = 'platform_token';
  static const _balanceKey = 'balance_data';
  static const _refreshIntervalKey = 'refresh_interval';
  static const _autoRefreshKey = 'auto_refresh';

  String? _token;
  int _refreshIntervalSeconds = 60;
  bool _autoRefreshEnabled = true;
  String? _balanceJson;

  String? get token => _token;
  int get refreshIntervalSeconds => _refreshIntervalSeconds;
  bool get autoRefreshEnabled => _autoRefreshEnabled;
  bool get isConfigured => _token != null && _token!.isNotEmpty;
  String? get balanceJson => _balanceJson;

  Future<void> loadConfig() async {
    _token = await _storage.read(key: _tokenKey);
    _balanceJson = await _storage.read(key: _balanceKey);
    final interval = await _storage.read(key: _refreshIntervalKey);
    if (interval != null) {
      _refreshIntervalSeconds = int.tryParse(interval) ?? 60;
    }
    final auto = await _storage.read(key: _autoRefreshKey);
    if (auto != null) {
      _autoRefreshEnabled = auto == 'true';
    }
    notifyListeners();
  }

  Future<void> saveToken(String token) async {
    _token = token.trim();
    await _storage.write(key: _tokenKey, value: _token);
    notifyListeners();
  }

  Future<void> clearToken() async {
    _token = null;
    _balanceJson = null;
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _balanceKey);
    notifyListeners();
  }

  Future<void> saveBalanceJson(String json) async {
    _balanceJson = json;
    await _storage.write(key: _balanceKey, value: json);
  }

  Future<void> setRefreshInterval(int seconds) async {
    _refreshIntervalSeconds = seconds;
    await _storage.write(key: _refreshIntervalKey, value: seconds.toString());
    notifyListeners();
  }

  Future<void> setAutoRefresh(bool enabled) async {
    _autoRefreshEnabled = enabled;
    await _storage.write(key: _autoRefreshKey, value: enabled.toString());
    notifyListeners();
  }
}
