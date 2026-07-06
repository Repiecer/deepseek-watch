class BalanceInfo {
  final String currency;
  final String totalBalance;
  final String grantedBalance;
  final String toppedUpBalance;

  BalanceInfo({
    required this.currency,
    required this.totalBalance,
    required this.grantedBalance,
    required this.toppedUpBalance,
  });

  factory BalanceInfo.fromJson(Map<String, dynamic> json) {
    return BalanceInfo(
      currency: json['currency'] as String,
      totalBalance: json['total_balance'] as String,
      grantedBalance: json['granted_balance'] as String,
      toppedUpBalance: json['topped_up_balance'] as String,
    );
  }

  double get totalBalanceNum => double.tryParse(totalBalance) ?? 0.0;
  double get grantedBalanceNum => double.tryParse(grantedBalance) ?? 0.0;
  double get toppedUpBalanceNum => double.tryParse(toppedUpBalance) ?? 0.0;
}

class BalanceResult {
  final bool isAvailable;
  final List<BalanceInfo> balanceInfos;

  BalanceResult({
    required this.isAvailable,
    required this.balanceInfos,
  });

  factory BalanceResult.fromJson(Map<String, dynamic> json) {
    return BalanceResult(
      isAvailable: json['is_available'] as bool,
      balanceInfos: (json['balance_infos'] as List)
          .map((e) => BalanceInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  BalanceInfo? get defaultBalance => balanceInfos.isNotEmpty ? balanceInfos.first : null;
}
