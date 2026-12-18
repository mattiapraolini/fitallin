import 'package:flutter/material.dart';


class FreeDayView extends StatelessWidget {
  const FreeDayView({super.key, required this.dateLabel});

  final String? dateLabel;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dateLabel != null) ...[
              Text(
                dateLabel!,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              SizedBox(height: 12),
            ],
            Text(
              'Giorno libero',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}