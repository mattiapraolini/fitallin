import 'package:flutter/material.dart';

class LockedBanner extends StatelessWidget {
  const LockedBanner({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme
            .of(context)
            .cardColor
            .withOpacity(.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme
            .of(context)
            .dividerColor
            .withOpacity(.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 20, color: Colors.white70),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                text,
                style: Theme
                    .of(context)
                    .textTheme
                    .bodyMedium
            ),
          ),
        ],
      ),
    );
  }
}