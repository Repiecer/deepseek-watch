import 'package:dio/dio.dart';
import '../models/balance.dart';
import '../utils/constants.dart';

class BalanceService {
  Future<BalanceResult> fetchBalance(String token) async {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    ));

    final response = await dio.get(ApiConstants.balanceUrl);

    if (response.statusCode == 200) {
      return BalanceResult.fromJson(response.data as Map<String, dynamic>);
    } else if (response.statusCode == 401) {
      throw Exception('Token 无效或已过期，请重新登录');
    } else if (response.statusCode == 429) {
      throw Exception('请求过于频繁，请稍后再试');
    } else {
      throw Exception('请求失败：HTTP ${response.statusCode}');
    }
  }
}
