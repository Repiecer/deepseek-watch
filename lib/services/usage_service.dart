import 'package:dio/dio.dart';
import '../models/usage.dart';
import '../utils/constants.dart';

class UsageService {
  final Dio _dio;

  UsageService() : _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'User-Agent': ApiConstants.userAgent,
      'x-app-version': ApiConstants.appVersion,
      'Accept': '*/*',
    },
  ));

  Future<UsageResult> fetchUsage(String token, int month, int year) async {
    final amountUrl =
        '${ApiConstants.platformBaseUrl}${ApiConstants.usageAmountPath}?month=$month&year=$year';
    final costUrl =
        '${ApiConstants.platformBaseUrl}${ApiConstants.usageCostPath}?month=$month&year=$year';

    final amountData = await _getJson(amountUrl, token);
    final costData = await _getJson(costUrl, token);

    return _parseUsageData(amountData, costData);
  }

  Future<Map<String, dynamic>> _getJson(String url, String token) async {
    final response = await _dio.get(
      url,
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    if (response.statusCode == 200) {
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data;
      }
      throw Exception('用量数据格式异常');
    } else if (response.statusCode == 401) {
      throw Exception('用量 Token 无效或已过期，请重新获取');
    } else if (response.statusCode == 429) {
      throw Exception('请求过于频繁，请稍后再试');
    } else {
      throw Exception('用量接口错误：HTTP ${response.statusCode}');
    }
  }

  UsageResult _parseUsageData(
      Map<String, dynamic> amountData, Map<String, dynamic> costData) {
    final amountDataNode = amountData['data'];
    if (amountDataNode == null || amountDataNode is! Map<String, dynamic>) {
      throw Exception('用量数据解析失败：缺少 data 字段');
    }
    final amountBizData = amountDataNode['biz_data'];
    if (amountBizData == null || amountBizData is! Map<String, dynamic>) {
      throw Exception('用量数据解析失败：缺少 biz_data 字段');
    }

    final amountTotal =
        (amountBizData['total'] as List?)
            ?.map((e) => ModelUsage.fromJson(e as Map<String, dynamic>))
            .toList() ??
        <ModelUsage>[];
    final amountDays =
        (amountBizData['days'] as List?)
            ?.map((e) => DayUsage.fromJson(e as Map<String, dynamic>))
            .toList() ??
        <DayUsage>[];

    final costDataNode = costData['data'];
    if (costDataNode == null || costDataNode is! Map<String, dynamic>) {
      throw Exception('消费数据解析失败：缺少 data 字段');
    }
    final costBizList = costDataNode['biz_data'];
    if (costBizList == null || costBizList is! List) {
      throw Exception('消费数据解析失败：缺少 biz_data 字段');
    }

    final costBizData = costBizList.cast<Map<String, dynamic>>();
    final costTotalItem = costBizData.isNotEmpty ? costBizData.first : null;
    final costTotal = costTotalItem != null
        ? ((costTotalItem['total'] as List?)
                ?.map((e) =>
                    ModelUsage.fromJson(e as Map<String, dynamic>))
                .toList() ??
            <ModelUsage>[])
        : <ModelUsage>[];
    final costDays = costTotalItem != null
        ? ((costTotalItem['days'] as List?)
                ?.map((e) =>
                    DayUsage.fromJson(e as Map<String, dynamic>))
                .toList() ??
            <DayUsage>[])
        : <DayUsage>[];

    double costForModel(String model) {
      final found = costTotal.where((m) => m.model == model);
      if (found.isEmpty) return 0.0;
      return _costSum(found.first.usage);
    }

    final models = <UsageModelSummary>[];
    for (final mu in amountTotal) {
      final label = _modelLabel(mu.model);
      if (label == null) continue;
      final (key, name) = label;
      final (total, request, hit, miss, response) =
          _tokenBreakdown(mu.usage);
      models.add(UsageModelSummary(
        key: key,
        name: name,
        totalTokens: total,
        requestCount: request,
        cacheHitTokens: hit,
        cacheMissTokens: miss,
        responseTokens: response,
        cost: costForModel(mu.model),
      ));
    }

    final costByDate = <String, double>{};
    for (final day in costDays) {
      final dc = day.data.fold<double>(
          0.0, (sum, m) => sum + _costSum(m.usage));
      costByDate[day.date] = dc;
    }

    final days = <UsageDaySummary>[];
    for (final day in amountDays) {
      int flash = 0, flashHit = 0, flashMiss = 0, flashResp = 0;
      int pro = 0, proHit = 0, proMiss = 0, proResp = 0;
      int total = 0;

      for (final mu in day.data) {
        final (tokens, _, hit, miss, response) =
            _tokenBreakdown(mu.usage);
        total += tokens;
        switch (mu.model) {
          case 'deepseek-v4-flash':
            flash += tokens;
            flashHit += hit;
            flashMiss += miss;
            flashResp += response;
          case 'deepseek-v4-pro':
            pro += tokens;
            proHit += hit;
            proMiss += miss;
            proResp += response;
        }
      }

      days.add(UsageDaySummary(
        date: day.date,
        flashTokens: flash,
        flashCacheHit: flashHit,
        flashCacheMiss: flashMiss,
        flashResponse: flashResp,
        proTokens: pro,
        proCacheHit: proHit,
        proCacheMiss: proMiss,
        proResponse: proResp,
        totalTokens: total,
        totalCost: costByDate[day.date] ?? 0.0,
      ));
    }

    final monthCost = costTotal.fold<double>(
        0.0, (sum, m) => sum + _costSum(m.usage));

    return UsageResult(
      models: models,
      days: days,
      monthCost: monthCost,
    );
  }

  (String, String)? _modelLabel(String model) {
    switch (model) {
      case 'deepseek-v4-flash':
        return ('flash', 'V4 Flash');
      case 'deepseek-v4-pro':
        return ('pro', 'V4 Pro');
      default:
        return null;
    }
  }

  (int, int, int, int, int) _tokenBreakdown(List<UsageEntry> usage) {
    int total = 0, request = 0, hit = 0, miss = 0, response = 0;
    for (final entry in usage) {
      final value = (double.tryParse(entry.amount) ?? 0.0).round();
      switch (entry.kind) {
        case 'REQUEST':
          request = value;
        case 'PROMPT_CACHE_HIT_TOKEN':
          hit = value;
          total += value;
        case 'PROMPT_CACHE_MISS_TOKEN':
          miss = value;
          total += value;
        case 'RESPONSE_TOKEN':
          response = value;
          total += value;
        case 'PROMPT_TOKEN':
          total += value;
      }
    }
    return (total, request, hit, miss, response);
  }

  double _costSum(List<UsageEntry> usage) {
    return usage
        .where((e) => e.kind != 'REQUEST')
        .fold(0.0, (sum, e) => sum + (double.tryParse(e.amount) ?? 0.0));
  }
}
