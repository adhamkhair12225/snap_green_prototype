import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Instruction row with a clean green checkmark icon and text.
class CheckmarkItem extends StatelessWidget {
  final String text;
  final IconData icon;

  const CheckmarkItem({
    super.key,
    required this.text,
    this.icon = Icons.check_circle_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: AppColors.primaryGreen,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
