import 'package:flutter/material.dart';
import '../models/usage.dart';

class ModelBreakdownCard extends StatelessWidget {
  final UsageModelSummary model;

  const ModelBreakdownCard({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF30363D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(model.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              Text('¥${model.cost.toStringAsFixed(4)}',
                  style: const TextStyle(
                      color: Color(0xFF3A82F7),
                      fontSize: 14,
                      fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statBlock('请求数', model.requestCount.toString()),
              _statBlock('总 Token', _format(model.totalTokens)),
              _statBlock('输出 Token', _format(model.responseTokens)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statBlock('缓存命中', _format(model.cacheHitTokens)),
              _statBlock('缓存未命中', _format(model.cacheMissTokens)),
              _statBlock('命中率', '${(model.cacheHitRate * 100).toStringAsFixed(1)}%'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBlock(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }

  String _format(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}
