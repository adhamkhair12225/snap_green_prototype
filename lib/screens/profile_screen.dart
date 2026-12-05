import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/custom_card.dart';
import 'login_screen.dart';
import 'points_history_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback? onOpenRewards;

  const ProfileScreen({
    super.key,
    this.onOpenRewards,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColors.errorRed),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    context.read<PointsProvider>().clearMemoryState();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final pointsProvider = context.watch<PointsProvider>();
    final points = user?.pointsBalance ?? pointsProvider.balance;
    final totalScans = pointsProvider.totalScans;
    final activeVouchers = pointsProvider.activeVouchersCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: Column(
          children: [
            // Profile avatar matching reference
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? AppColors.darkSurface : AppColors.lightGreen,
                border: Border.all(color: AppColors.primaryGreen, width: 2),
              ),
              child: const Icon(
                Icons.person_rounded,
                size: 52,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              user?.username ?? 'GreenSnap User',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (user?.email.isNotEmpty ?? false) ...[
              const SizedBox(height: 4),
              Text(
                user!.email,
                style: TextStyle(fontSize: 14, color: secondaryColor),
              ),
            ],
            if (user?.phone.isNotEmpty ?? false) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.phone_outlined, size: 15, color: secondaryColor),
                  const SizedBox(width: 5),
                  Text(
                    user!.phone,
                    style: TextStyle(fontSize: 14, color: secondaryColor),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),

            // Profile points & activity summary card saved inside the user profile
            CustomCard(
              backgroundColor:
                  isDark ? AppColors.darkSurface : AppColors.lightGreen,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ProfileStat(
                    value: '$points',
                    label: 'Points',
                  ),
                  _ProfileStat(
                    value: '$totalScans',
                    label: 'Scans',
                  ),
                  _ProfileStat(
                    value: '$activeVouchers',
                    label: 'Vouchers',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            if (onOpenRewards != null) ...[
              _ProfileRow(
                icon: Icons.card_giftcard_rounded,
                title: 'Use My Points',
                onTap: onOpenRewards!,
              ),
              const SizedBox(height: 10),
            ],
            _ProfileRow(
              icon: Icons.event_note_outlined,
              title: 'My Activity',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PointsHistoryScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            _ProfileRow(
              icon: Icons.settings_outlined,
              title: 'Settings',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            _ProfileRow(
              icon: Icons.logout_rounded,
              title: 'Logout',
              isDestructive: true,
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileStat({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryGreen,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: secondaryColor),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;

  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;
    final iconColor =
        isDestructive ? AppColors.errorRed : AppColors.primaryGreen;

    return CustomCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDestructive ? AppColors.errorRed : null,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: secondaryColor),
        ],
      ),
    );
  }
}
