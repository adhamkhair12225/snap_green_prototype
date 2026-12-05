import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/reward_model.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import 'points_history_screen.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  Future<void> _handleRedeem(
    BuildContext context,
    RewardItem reward,
  ) async {
    final pointsProvider = context.read<PointsProvider>();
    final authProvider = context.read<AuthProvider>();

    if (pointsProvider.balance < reward.pointsCost) {
      final needed = reward.pointsCost - pointsProvider.balance;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You need $needed more points to redeem this reward.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Redeem Reward'),
        content: Text(
          'Use ${reward.pointsCost} points to get "${reward.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Redeem'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final voucher = await pointsProvider.redeemReward(reward);
    if (!context.mounted) return;

    if (voucher != null) {
      authProvider.syncPointsBalance(pointsProvider.balance);
      await _showVoucherDialog(context, voucher);
    } else if (pointsProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pointsProvider.errorMessage!)),
      );
    }
  }

  Future<void> _showVoucherDialog(
    BuildContext context,
    VoucherItem voucher,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Voucher Ready'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.confirmation_number_outlined,
              size: 46,
              color: AppColors.primaryGreen,
            ),
            const SizedBox(height: 12),
            Text(
              voucher.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                voucher.code,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: AppColors.darkGreen,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Show this code at participating GreenSnap cafés and partners.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          if (!voucher.isUsed)
            TextButton(
              onPressed: () async {
                await context
                    .read<PointsProvider>()
                    .markVoucherUsed(voucher.id);
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Voucher ${voucher.code} used!')),
                  );
                }
              },
              child: const Text('Use Now'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openQuickRedeemSheet(BuildContext context, int balance) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Use Your Points ($balance pts)',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...RewardItem.sampleRewards.map((reward) {
              final canAfford = balance >= reward.pointsCost;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.card_giftcard_rounded,
                  color: canAfford
                      ? AppColors.primaryGreen
                      : AppColors.secondaryText,
                ),
                title: Text(reward.title),
                subtitle: Text('${reward.pointsCost} pts'),
                trailing: TextButton(
                  onPressed: canAfford
                      ? () {
                          Navigator.of(ctx).pop();
                          _handleRedeem(context, reward);
                        }
                      : null,
                  child: Text(canAfford ? 'Redeem' : 'Locked'),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pointsProvider = context.watch<PointsProvider>();
    final balance = pointsProvider.balance;
    final totalScans = pointsProvider.totalScans;
    final vouchers = pointsProvider.vouchers;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'My Points',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),

            // Points summary card
            CustomCard(
              backgroundColor:
                  isDark ? AppColors.darkSurface : AppColors.lightGreen,
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.warningAmber.withValues(alpha: 0.2),
                    ),
                    child: const Icon(
                      Icons.star_rounded,
                      size: 40,
                      color: AppColors.warningAmber,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$balance',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const Text(
                    'Points',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Earned from $totalScans completed ${totalScans == 1 ? 'scan' : 'scans'}',
                    style: TextStyle(fontSize: 13, color: secondaryColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            CustomButton(
              text: 'Redeem Rewards',
              onPressed: () => _openQuickRedeemSheet(context, balance),
            ),
            const SizedBox(height: 12),

            // History navigation row
            CustomCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PointsHistoryScreen(),
                  ),
                );
              },
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  const Icon(
                    Icons.history_rounded,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'History',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${pointsProvider.history.length}',
                    style: TextStyle(fontSize: 13, color: secondaryColor),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, color: secondaryColor),
                ],
              ),
            ),

            if (vouchers.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'My Vouchers',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...vouchers.map(
                (voucher) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CustomCard(
                    onTap: () => _showVoucherDialog(context, voucher),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurfaceElevated
                                : AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.confirmation_number_outlined,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                voucher.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Code: ${voucher.code}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: voucher.isUsed
                                      ? secondaryColor
                                      : AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (voucher.isUsed)
                          Text(
                            'Used',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: secondaryColor,
                            ),
                          )
                        else
                          TextButton(
                            onPressed: () =>
                                _showVoucherDialog(context, voucher),
                            style: TextButton.styleFrom(
                              backgroundColor: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.lightGreen,
                              foregroundColor: AppColors.primaryGreen,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Use',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),
            const Text(
              'Available Rewards',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),

            ...RewardItem.sampleRewards.map((reward) {
              final canAfford = balance >= reward.pointsCost;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CustomCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.lightGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.card_giftcard_rounded,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reward.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              reward.subtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => _handleRedeem(context, reward),
                        style: TextButton.styleFrom(
                          backgroundColor: canAfford
                              ? AppColors.primaryGreen
                              : (isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.lightGreen),
                          foregroundColor: canAfford
                              ? AppColors.white
                              : AppColors.primaryGreen,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          '${reward.pointsCost} pts',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
