import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 34 : 42,
          height: compact ? 34 : 42,
          decoration: BoxDecoration(
            color: AppTheme.forest,
            borderRadius: BorderRadius.circular(compact ? 11 : 14),
          ),
          child: Icon(
            Icons.hive_rounded,
            color: Colors.white,
            size: compact ? 21 : 26,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'CraftHive',
          style: TextStyle(
            color: AppTheme.ink,
            fontSize: compact ? 19 : 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
