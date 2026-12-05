import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/scan_result_model.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import 'recycling_guide_screen.dart';
import 'scan_success_screen.dart';
import 'usage_guide_screen.dart';

class ScanResultScreen extends StatefulWidget {
  final ScanResultModel scanResult;

  const ScanResultScreen({
    super.key,
    required this.scanResult,
  });

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  bool _isConfirming = false;

  Future<void> _confirmScan() async {
    if (_isConfirming) return;

    final pointsProvider = context.read<PointsProvider>();
    final authProvider = context.read<AuthProvider>();
    if (pointsProvider.isScanAlreadyAwarded(widget.scanResult.scanId)) {
      return;
    }

    setState(() => _isConfirming = true);
    final awarded =
        await pointsProvider.completeScanAndAwardPoints(widget.scanResult);

    if (!mounted) return;
    setState(() => _isConfirming = false);

    if (!awarded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pointsProvider.errorMessage ??
                'Points have already been awarded for this scan.',
          ),
        ),
      );
      return;
    }

    authProvider.syncPointsBalance(pointsProvider.balance);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ScanSuccessScreen(
          pointsEarned: AppConstants.pointsPerScan,
          currentBalance: pointsProvider.balance,
        ),
      ),
    );
  }

  void _showCommonlyUsedDialog() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Commonly Used In',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...widget.scanResult.commonlyUsedIn.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primaryGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Close',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.scanResult;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;
    final imageBg =
        isDark ? AppColors.darkSurface : AppColors.lightGreen;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Result'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    // Captured / selected image preview
                    Container(
                      width: double.infinity,
                      height: 190,
                      decoration: BoxDecoration(
                        color: imageBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.borderLight,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: result.imagePath.isNotEmpty
                          ? Image.file(
                              File(result.imagePath),
                              fit: BoxFit.cover,
                            )
                          : const Icon(
                              Icons.local_drink_outlined,
                              size: 72,
                              color: AppColors.primaryGreen,
                            ),
                    ),
                    const SizedBox(height: 16),

                    // Product title & material type
                    Text(
                      result.productName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.materialType,
                      style: TextStyle(fontSize: 15, color: secondaryColor),
                    ),
                    const SizedBox(height: 10),

                    // Honest prototype badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.science_outlined,
                            size: 17,
                            color: AppColors.primaryGreen,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Prototype Sample Result',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Description & recycling info card
                    CustomCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.description,
                            style: const TextStyle(fontSize: 14, height: 1.45),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            result.recyclingInfo,
                            style: TextStyle(
                              fontSize: 13,
                              color: secondaryColor,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Navigation rows matching reference
                    _ResultActionRow(
                      icon: Icons.menu_book_rounded,
                      title: 'Usage Guide',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                UsageGuideScreen(scanResult: result),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _ResultActionRow(
                      icon: Icons.recycling_rounded,
                      title: 'Recycling Guide',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                RecyclingGuideScreen(scanResult: result),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _ResultActionRow(
                      icon: Icons.category_outlined,
                      title: 'Commonly Used In',
                      onTap: _showCommonlyUsedDialog,
                    ),
                  ],
                ),
              ),
            ),

            // Always-visible Confirm Scan CTA (+10 Points)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: CustomButton(
                text: 'Confirm Scan (+10 Points)',
                icon: Icons.check_circle_outline_rounded,
                isLoading: _isConfirming,
                onPressed: _confirmScan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ResultActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return CustomCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryGreen, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: secondaryColor),
        ],
      ),
    );
  }
}
