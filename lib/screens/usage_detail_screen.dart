import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/usage_provider.dart';
import '../providers/config_provider.dart';
import '../widgets/model_breakdown.dart';

class UsageDetailScreen extends StatefulWidget {
  const UsageDetailScreen({super.key});

  @override
  State<UsageDetailScreen> createState() => _UsageDetailScreenState();
}

class _UsageDetailScreenState extends State<UsageDetailScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final config = context.read<ConfigProvider>();
    if (config.isConfigured && config.token != null) {
      context.read<UsageProvider>().fetchUsage(config.token!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: const Text('用量详情'),
        backgroundColor: const Color(0xFF161B22),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<UsageProvider>(
        builder: (context, usage, _) {
          if (usage.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (usage.error != null) {
            return Center(
              child: Text(usage.error!,
                  style: TextStyle(color: Colors.red[300])),
            );
          }
          if (usage.usage == null) {
            return const Center(
              child: Text('暂无数据',
                  style: TextStyle(color: Colors.grey)),
            );
          }

          final data = usage.usage!;
          if (data.models.isEmpty) {
            return _buildEmptyCard();
          }

          return RefreshIndicator(
            onRefresh: () async => _loadData(),
            color: const Color(0xFF3A82F7),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Text('模型用量',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('${data.models.length} 个模型',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 10),
                ...data.models.map((m) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ModelBreakdownCard(model: m),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox, size: 48, color: Colors.grey[600]),
          const SizedBox(height: 12),
          Text('暂无数据',
              style: TextStyle(color: Colors.grey[400], fontSize: 16)),
        ],
      ),
    );
  }
}
