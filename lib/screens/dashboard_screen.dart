import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/usage.dart';
import '../providers/balance_provider.dart';
import '../providers/usage_provider.dart';
import '../providers/config_provider.dart';
import '../widgets/balance_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final config = context.read<ConfigProvider>();
    if (!config.isConfigured || config.token == null) return;
    final token = config.token!;
    context.read<UsageProvider>().fetchUsage(token);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: const Text('DeepSeek Watch',
            style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF161B22),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadData(),
        color: const Color(0xFF3A82F7),
        child: Consumer<ConfigProvider>(
          builder: (context, config, _) {
            if (!config.isConfigured) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const BalanceCard(
                    balance: null,
                    isLoading: false,
                    isConfigured: false,
                  ),
                ],
              );
            }
            return _buildContent();
          },
        ),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Consumer2<BalanceProvider, ConfigProvider>(
          builder: (context, balance, config, _) {
            return BalanceCard(
              balance: balance.defaultBalance,
              isLoading: balance.isLoading,
              error: balance.error,
              isConfigured: config.isConfigured,
            );
          },
        ),
        const SizedBox(height: 16),
        _buildUsageSection(),
      ],
    );
  }

  Widget _buildUsageSection() {
    return Consumer2<UsageProvider, ConfigProvider>(
      builder: (context, usage, config, _) {
        if (!config.isConfigured) {
          return const SizedBox.shrink();
        }

        if (usage.isLoading) {
          return const Center(
              child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ));
        }

        if (usage.error != null) {
          return _buildCard(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.error_outline,
                      size: 48, color: Colors.red[400]),
                  const SizedBox(height: 12),
                  Text('加载失败',
                      style: TextStyle(
                          color: Colors.red[300], fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(usage.error!,
                      style: TextStyle(
                          color: Colors.grey[500], fontSize: 13),
                      textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }

        final data = usage.usage!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('当月消费'),
            const SizedBox(height: 8),
            _buildCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('消费金额',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 14)),
                    Text('¥${data.monthCost.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Color(0xFF3A82F7),
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            if (data.days.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildSectionTitle('近 7 天消费金额'),
              const SizedBox(height: 8),
              _buildCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    height: 220,
                    child: _buildCostChart(data),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600));
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF30363D)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _buildCostChart(UsageResult data) {
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final unique = <String, UsageDaySummary>{};
    for (final d in data.days) {
      if (d.date.compareTo(todayStr) <= 0) {
        unique[d.date] = d;
      }
    }
    final validDays = unique.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final recentDays = validDays.length > 7
        ? validDays.sublist(validDays.length - 7)
        : validDays;

    if (recentDays.isEmpty) {
      return const Center(
        child: Text('暂无消费数据',
            style: TextStyle(color: Colors.grey)),
      );
    }

    final spots = <FlSpot>[];
    double maxCost = 0;
    for (int i = 0; i < recentDays.length; i++) {
      final cost = recentDays[i].totalCost;
      spots.add(FlSpot(i.toDouble(), cost));
      if (cost > maxCost) maxCost = cost;
    }
    if (maxCost == 0) maxCost = 1;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: const Color(0xFF30363D),
              strokeWidth: 0.5,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(),
          topTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                final adj = value - idx;
                if (adj.abs() > 0.1 ||
                    idx < 0 ||
                    idx >= recentDays.length) {
                  return const SizedBox.shrink();
                }
                final cost = recentDays[idx].totalCost;
                return Text('¥${cost.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: Color(0xFF3A82F7),
                        fontSize: 10,
                        fontWeight: FontWeight.w600));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                final adj = value - idx;
                if (adj.abs() > 0.1 ||
                    idx < 0 ||
                    idx >= recentDays.length) {
                  return const SizedBox.shrink();
                }
                final date = recentDays[idx].date;
                final parts = date.split('-');
                final day = parts.length == 3
                    ? int.tryParse(parts[2]) ?? idx
                    : idx;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('$day',
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 11)),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '¥${value.toInt()}',
                  style: const TextStyle(
                      color: Colors.white54, fontSize: 10),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (recentDays.length - 1).toDouble(),
        minY: 0,
        maxY: maxCost * 1.35,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: const Color(0xFF3A82F7),
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 3,
                  color: const Color(0xFF3A82F7),
                  strokeWidth: 0,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF3A82F7).withAlpha(40),
            ),
          ),
        ],
      ),
    );
  }
}
