class UsageEntry {
  final String kind;
  final String amount;

  UsageEntry({required this.kind, required this.amount});

  factory UsageEntry.fromJson(Map<String, dynamic> json) {
    return UsageEntry(
      kind: json['type'] as String,
      amount: json['amount'] as String,
    );
  }
}

class ModelUsage {
  final String model;
  final List<UsageEntry> usage;

  ModelUsage({required this.model, required this.usage});

  factory ModelUsage.fromJson(Map<String, dynamic> json) {
    return ModelUsage(
      model: json['model'] as String,
      usage: (json['usage'] as List)
          .map((e) => UsageEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DayUsage {
  final String date;
  final List<ModelUsage> data;

  DayUsage({required this.date, required this.data});

  factory DayUsage.fromJson(Map<String, dynamic> json) {
    return DayUsage(
      date: json['date'] as String,
      data: (json['data'] as List)
          .map((e) => ModelUsage.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class UsageModelSummary {
  final String key;
  final String name;
  final int totalTokens;
  final int requestCount;
  final int cacheHitTokens;
  final int cacheMissTokens;
  final int responseTokens;
  final double cost;

  UsageModelSummary({
    required this.key,
    required this.name,
    required this.totalTokens,
    required this.requestCount,
    required this.cacheHitTokens,
    required this.cacheMissTokens,
    required this.responseTokens,
    required this.cost,
  });

  double get cacheHitRate =>
      (cacheHitTokens + cacheMissTokens) > 0
          ? cacheHitTokens / (cacheHitTokens + cacheMissTokens)
          : 0.0;
}

class UsageDaySummary {
  final String date;
  final int flashTokens;
  final int flashCacheHit;
  final int flashCacheMiss;
  final int flashResponse;
  final int proTokens;
  final int proCacheHit;
  final int proCacheMiss;
  final int proResponse;
  final int totalTokens;
  final double totalCost;

  UsageDaySummary({
    required this.date,
    required this.flashTokens,
    required this.flashCacheHit,
    required this.flashCacheMiss,
    required this.flashResponse,
    required this.proTokens,
    required this.proCacheHit,
    required this.proCacheMiss,
    required this.proResponse,
    required this.totalTokens,
    required this.totalCost,
  });
}

class UsageResult {
  final List<UsageModelSummary> models;
  final List<UsageDaySummary> days;
  final double monthCost;

  UsageResult({
    required this.models,
    required this.days,
    required this.monthCost,
  });
}
