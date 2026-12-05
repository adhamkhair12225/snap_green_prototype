import 'dart:io';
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
    final history = context.watch<PointsProvider>().history;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Points History'),
      ),
      body: SafeArea(
        child: history.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 56,
                        color: secondaryColor,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'No Points History Yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Complete a product scan to earn your first 10 points.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: secondaryColor),
                      ),
                    ],
                  ),
                ),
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

    final hasImageFile =
        item.imagePath.isNotEmpty && File(item.imagePath).existsSync();

    return CustomCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 56,
              height: 56,
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.lightGreen,
              child: hasImageFile
                  ? Image.file(
                      File(item.imagePath),
                      fit: BoxFit.cover,
                    )
                  : Icon(
                      item.isRedemption
                          ? Icons.card_giftcard_rounded
                          : Icons.recycling_rounded,
                      color: AppColors.primaryGreen,
                      size: 28,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formattedDate,
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
              ],
            ),
          ),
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
}
