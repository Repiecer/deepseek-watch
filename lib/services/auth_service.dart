import 'package:dio/dio.dart';
import '../utils/constants.dart';

class AuthService {
  Future<bool> verifyUsageToken(String token, int month, int year) async {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Authorization': 'Bearer $token',
        'User-Agent': ApiConstants.userAgent,
        'x-app-version': ApiConstants.appVersion,
        'Accept': '*/*',
      },
    ));

    try {
      final url =
          '${ApiConstants.platformBaseUrl}${ApiConstants.usageAmountPath}?month=$month&year=$year';
      final response = await dio.get(url);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
