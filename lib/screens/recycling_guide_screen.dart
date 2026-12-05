import 'package:flutter/material.dart';
import '../models/scan_result_model.dart';
import '../utils/constants.dart';
import '../widgets/checkmark_item.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import 'collection_points_screen.dart';

class _MaterialGuideData {
  final String materialName;
  final String codeLabel;
  final String summary;
  final List<String> steps;

  const _MaterialGuideData({
    required this.materialName,
    required this.codeLabel,
    required this.summary,
    required this.steps,
  });
}

class RecyclingGuideScreen extends StatefulWidget {
  final ScanResultModel? scanResult;

  const RecyclingGuideScreen({
    super.key,
    this.scanResult,
  });

  @override
  State<RecyclingGuideScreen> createState() => _RecyclingGuideScreenState();
}

class _RecyclingGuideScreenState extends State<RecyclingGuideScreen> {
  static const List<_MaterialGuideData> _guides = [
    _MaterialGuideData(
      materialName: 'PET Plastic',
      codeLabel: 'PET (Code 1)',
      summary:
          'Clear plastic bottles and food containers are widely accepted in plastic recycling.',
      steps: [
        'Empty all liquid and rinse lightly with water.',
        'Remove caps and labels if required locally.',
        'Flatten the bottle to save space.',
        'Put in the plastic recycling bin.',
      ],
    ),
    _MaterialGuideData(
      materialName: 'Aluminum',
      codeLabel: 'ALU (Code 41)',
      summary:
          'Aluminum cans can be recycled infinitely with minimal energy loss.',
      steps: [
        'Drain remaining beverage completely.',
        'Rinse quickly to keep bins clean.',
        'Keep the can free of food or paper trash.',
        'Put in the metal recycling bin.',
      ],
    ),
    _MaterialGuideData(
      materialName: 'Clear Glass',
      codeLabel: 'GL (Code 70)',
      summary:
          'Glass bottles and jars maintain full quality through repeated recycling.',
      steps: [
        'Empty and rinse the glass jar or bottle.',
        'Separate metal or plastic lids.',
        'Do not mix broken ceramics with glass.',
        'Place in the glass recycling bin.',
      ],
    ),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final scan = widget.scanResult;
    final isFromScan = scan != null;

    final String titleText =
        isFromScan ? scan.materialType : _guides[_selectedIndex].codeLabel;
    final String codeBadge = isFromScan
        ? 'Recycling Code ${scan.recyclingCode}'
        : _guides[_selectedIndex].materialName;
    final String summaryText =
        isFromScan ? scan.recyclingInfo : _guides[_selectedIndex].summary;
    final List<String> steps =
        isFromScan ? scan.recyclingSteps : _guides[_selectedIndex].steps;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recycling Guide'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              if (!isFromScan) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: List.generate(_guides.length, (index) {
                    final selected = _selectedIndex == index;
                    return ChoiceChip(
                      label: Text(_guides[index].materialName),
                      selected: selected,
                      selectedColor: AppColors.lightGreen,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.darkGreen
                            : (isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textDark),
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _selectedIndex = index),
                    );
                  }),
                ),
                const SizedBox(height: 18),
              ],

              // Recycling symbol matching reference
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightGreen.withValues(alpha: 0.7),
                ),
                padding: const EdgeInsets.all(22),
                child: Image.asset(
                  AppAssets.recycleIcon,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),

              Text(
                titleText,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  codeBadge,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                summaryText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: secondaryColor,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),

              CustomCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'How to Recycle',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...steps.map((step) => CheckmarkItem(text: step)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              CustomButton(
                text: 'Get Directions',
                icon: Icons.location_on_outlined,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CollectionPointsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
