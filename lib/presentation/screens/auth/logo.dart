import 'package:flutter/material.dart';
import 'package:gabonai/core/theme/app_typography.dart';

Widget buildLogo(BuildContext context) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Hero(
        tag: 'appLogo',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 158,
            width: 148,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .outline
                      .withValues(alpha: 0.2)),
            ),
            child: Image.asset(AppAssets.appLogo, fit: BoxFit.fill),
          ),
        ),
      ),
    ],
  );
}
