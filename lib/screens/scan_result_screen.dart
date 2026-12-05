import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/detection.dart';
import '../models/scan_result_model.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../widgets/detection_overlay.dart';
import 'recycling_guide_screen.dart';
import 'scan_screen.dart';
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
    if (_isConfirming || !widget.scanResult.hasDetections) return;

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
    final hasDetections = result.hasDetections;
    final detections = result.detections;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;
    final imageBg = isDark ? AppColors.darkSurface : AppColors.lightGreen;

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
                    // Original image with bounding box overlay
                    Container(
                      width: double.infinity,
                      height: 220,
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
                      child: DetectionOverlay(
                        imagePath: result.imagePath,
                        prediction: result.prediction,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (!hasDetections) ...[
                      _EmptyDetectionCard(secondaryColor: secondaryColor),
                    ] else ...[
                      // Primary detected material & summary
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
                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _StatusPill(
                            icon: Icons.verified_outlined,
                            text:
                                '${(result.primaryConfidence * 100).toStringAsFixed(1)}% Confidence',
                            isDark: isDark,
                          ),
                          _StatusPill(
                            icon: Icons.layers_outlined,
                            text:
                                '${result.detectionCount} ${result.detectionCount == 1 ? 'object' : 'objects'} detected',
                            isDark: isDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Individual detection rows when 1+ objects are detected
                      CustomCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Detected Items',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...List.generate(detections.length, (index) {
                              final Detection item = detections[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${item.label} (Class ${item.classId})',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${item.confidencePercent.toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Description & recycling info card
                      CustomCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result.description,
                              style:
                                  const TextStyle(fontSize: 14, height: 1.45),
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
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: hasDetections
                  ? CustomButton(
                      text: 'Confirm Scan (+10 Points)',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: _isConfirming,
                      onPressed: _confirmScan,
                    )
                  : CustomButton(
                      text: 'Try Another Image',
                      icon: Icons.camera_alt_outlined,
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const ScanScreen()),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDetectionCard extends StatelessWidget {
  final Color secondaryColor;

  const _EmptyDetectionCard({required this.secondaryColor});

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 46,
            color: AppColors.secondaryText,
          ),
          const SizedBox(height: 12),
          const Text(
            'No recyclable materials detected.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No points were awarded. Try taking another photo with clearer lighting and a supported item (Plastic, Can, Cardboard, Paper, Glass).',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: secondaryColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isDark;

  const _StatusPill({
    required this.icon,
    required this.text,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryGreen),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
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
