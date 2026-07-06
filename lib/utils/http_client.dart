import 'package:dio/dio.dart';
import 'constants.dart';

HttpClientAdapter createHttpClient() {
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  dio.interceptors.add(LogInterceptor(
    requestBody: false,
    responseBody: false,
    logPrint: (_) {},
  ));

  return dio.httpClientAdapter;
}

Dio createDio({String? bearerToken}) {
  final options = BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'User-Agent': ApiConstants.userAgent,
      'x-app-version': ApiConstants.appVersion,
      'Accept': '*/*',
    },
  );

  if (bearerToken != null && bearerToken.isNotEmpty) {
    options.headers?['Authorization'] = 'Bearer $bearerToken';
  }

  return Dio(options);
}
