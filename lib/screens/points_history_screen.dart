import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/points_history_model.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/custom_card.dart';

class PointsHistoryScreen extends StatelessWidget {
  const PointsHistoryScreen({super.key});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year  $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final pointsProvider = context.watch<PointsProvider>();
    final history = pointsProvider.history;
    final isLoading = pointsProvider.isLoading;
    final errorMessage = pointsProvider.errorMessage;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Points History'),
      ),
      body: SafeArea(
        child: isLoading && history.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryGreen),
              )
            : RefreshIndicator(
                color: AppColors.primaryGreen,
                onRefresh: pointsProvider.refreshPoints,
                child: history.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 80,
                        ),
                        children: [
                          Icon(
                            errorMessage != null
                                ? Icons.cloud_off_rounded
                                : Icons.history_toggle_off_rounded,
                            size: 56,
                            color: errorMessage != null
                                ? AppColors.errorRed
                                : secondaryColor,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            errorMessage != null
                                ? 'Could Not Load History'
                                : 'No Scan History Yet',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            errorMessage ??
                                'Scan a recyclable item to earn 10 points and see it recorded here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                        itemCount: history.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = history[index];
                          return _HistoryCard(
                            item: item,
                            formattedDate: _formatDate(item.date),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final PointsHistoryItem item;
  final String formattedDate;

  const _HistoryCard({
    required this.item,
    required this.formattedDate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    final String titleText = item.materialLabels.isNotEmpty
        ? item.materialLabels.join(', ')
        : item.productName;

    final String detailsLine = item.isRedemption
        ? item.materialType
        : _buildScanMeta(item);

    return CustomCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.lightGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              item.isRedemption
                  ? Icons.card_giftcard_rounded
                  : Icons.recycling_rounded,
              color: AppColors.primaryGreen,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detailsLine.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    detailsLine,
                    style: TextStyle(fontSize: 12, color: secondaryColor),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '$formattedDate  •  ${item.status.toUpperCase()}',
                  style: TextStyle(fontSize: 11, color: secondaryColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: item.isRedemption
                  ? AppColors.errorRed.withValues(alpha: 0.12)
                  : (isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.lightGreen),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              item.points >= 0 ? '+${item.points} pts' : '${item.points} pts',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: item.isRedemption
                    ? AppColors.errorRed
                    : AppColors.primaryGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _buildScanMeta(PointsHistoryItem item) {
    final parts = <String>[];
    if (item.detectionCount > 0) {
      parts.add(
        '${item.detectionCount} ${item.detectionCount == 1 ? 'object' : 'objects'}',
      );
    }
    if (item.confidenceValues.isNotEmpty) {
      final confText = item.confidenceValues
          .map((c) => '${(c * 100).toStringAsFixed(1)}%')
          .join(', ');
      parts.add(confText);
    }
    return parts.join(' • ');
  }
}
