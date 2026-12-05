import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/eco_place_model.dart';
import '../models/reward_model.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';

class RestaurantsScreen extends StatelessWidget {
  const RestaurantsScreen({super.key});

  void _showRestaurantDetails(BuildContext context, RestaurantItem item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(AppAssets.cupIcon, fit: BoxFit.contain),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${item.distance} away',
                        style: TextStyle(fontSize: 13, color: secondaryColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              item.description,
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
            const SizedBox(height: 14),
            _InfoLine(icon: Icons.eco_outlined, text: item.ecoPerk),
            const SizedBox(height: 8),
            _InfoLine(icon: Icons.location_on_outlined, text: item.address),
            const SizedBox(height: 8),
            _InfoLine(icon: Icons.access_time_rounded, text: item.hours),
            const SizedBox(height: 18),
            CustomButton(
              text: 'Use 10 Points for 10% Off',
              icon: Icons.confirmation_number_outlined,
              onPressed: () async {
                final pointsProvider = context.read<PointsProvider>();
                final authProvider = context.read<AuthProvider>();
                if (pointsProvider.balance < 10) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'You need ${10 - pointsProvider.balance} more points. Scan a product to earn +10!',
                      ),
                    ),
                  );
                  return;
                }

                final reward = RewardItem(
                  id: 'cafe_${item.id}',
                  title: '10% Off at ${item.name}',
                  subtitle: item.ecoPerk,
                  pointsCost: 10,
                );
                final voucher = await pointsProvider.redeemReward(reward);
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!context.mounted) return;

                if (voucher != null) {
                  authProvider.syncPointsBalance(pointsProvider.balance);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Redeemed at ${item.name}! Code: ${voucher.code}',
                      ),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 10),
            CustomButton(
              text: 'Close',
              isOutlined: true,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = RestaurantItem.sampleRestaurants;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;
    final bannerBg =
        isDark ? AppColors.darkSurfaceElevated : AppColors.lightGreen;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Restaurants & Cafés'),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          itemCount: places.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final item = places[index];
            return CustomCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    height: 110,
                    decoration: BoxDecoration(
                      color: bannerBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          AppAssets.cupIcon,
                          width: 42,
                          height: 42,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            item.ecoPerk,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.distance,
                    style: TextStyle(fontSize: 13, color: secondaryColor),
                  ),
                  const SizedBox(height: 14),
                  CustomButton(
                    text: 'View',
                    onPressed: () => _showRestaurantDetails(context, item),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLine({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primaryGreen),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
