import 'dart:io';
import 'package:flutter/material.dart';
import '../models/scan_result_model.dart';
import '../utils/constants.dart';
import '../widgets/checkmark_item.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';

class UsageGuideScreen extends StatelessWidget {
  final ScanResultModel? scanResult;

  const UsageGuideScreen({
    super.key,
    this.scanResult,
  });

  @override
  Widget build(BuildContext context) {
    final item = scanResult ?? ScanResultModel.defaultPlasticBottle();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageBg = isDark ? AppColors.darkSurface : AppColors.lightGreen;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usage Guide'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image
              Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: imageBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.borderLight,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: item.imagePath.isNotEmpty
                    ? Image.file(
                        File(item.imagePath),
                        fit: BoxFit.cover,
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.local_drink_outlined,
                            size: 64,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${item.productName} (${item.materialType})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 20),

              _GuideSection(
                title: 'How to Use',
                icon: Icons.info_outline_rounded,
                steps: item.usageSteps,
              ),
              const SizedBox(height: 14),
              _GuideSection(
                title: 'Cleaning Instructions',
                icon: Icons.cleaning_services_outlined,
                steps: item.cleaningSteps,
              ),
              const SizedBox(height: 14),
              _GuideSection(
                title: 'Safety Instructions',
                icon: Icons.health_and_safety_outlined,
                steps: item.safetySteps,
              ),
              const SizedBox(height: 24),

              CustomButton(
                text: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> steps;

  const _GuideSection({
    required this.title,
    required this.icon,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryGreen, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...steps.map((step) => CheckmarkItem(text: step)),
        ],
      ),
    );
  }
}
