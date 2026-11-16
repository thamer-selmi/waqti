import 'package:flutter/material.dart';
import 'package:waqti/core/utils/l10n_extension.dart';

/// Temporary body for sections that are built in later steps.
class SectionPlaceholder extends StatelessWidget {
  const SectionPlaceholder({
    required this.title,
    required this.icon,
    required this.color,
    super.key,
  });

  final String title;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: color),
            const SizedBox(height: 16),
            Text(context.l10n.comingSoon),
          ],
        ),
      ),
    );
  }
}
