import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/balance.dart';

class BalanceCard extends StatelessWidget {
  final BalanceInfo? balance;
  final bool isLoading;
  final String? error;
  final bool isConfigured;

  const BalanceCard({
    super.key,
    this.balance,
    required this.isLoading,
    this.error,
    required this.isConfigured,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF161B22), Color(0xFF1B2332)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF30363D)),
      ),
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (!isConfigured) {
      return Column(
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              size: 48, color: Colors.grey[600]),
          const SizedBox(height: 12),
          Text('请先登录 DeepSeek 账号',
              style: TextStyle(color: Colors.grey[400], fontSize: 15)),
          const SizedBox(height: 4),
          Text('在设置中登录以获取余额和用量数据',
              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      );
    }

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Column(
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
          const SizedBox(height: 8),
          Text('获取失败',
              style: TextStyle(color: Colors.red[300], fontSize: 15)),
          Text(error!,
              style: TextStyle(color: Colors.grey[500], fontSize: 12)),
        ],
      );
    }

    if (balance == null) {
      return const Center(
        child: Text('暂无数据',
            style: TextStyle(color: Colors.grey)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('账户余额',
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF3A82F7).withAlpha(30),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(balance!.currency,
                  style: const TextStyle(
                      color: Color(0xFF3A82F7), fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text('${balance!.totalBalance}',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () async {
              final uri = Uri.parse('https://platform.deepseek.com/top_up');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.add_circle_outline, size: 16),
            label: const Text('充值'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF3A82F7),
              side: const BorderSide(color: Color(0xFF3A82F7), width: 0.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }
}
