import 'package:flutter/material.dart';

import 'pipe_buyer_theme.dart';

/// Keeps the wordmark and current section together on compact app bars.
class PipeBuyerBrandTitle extends StatelessWidget {
  const PipeBuyerBrandTitle({
    super.key,
    required this.title,
    required this.onHome,
    this.onDark = false,
  });

  final String title;
  final VoidCallback onHome;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = onDark ? Colors.white : PipeBuyerColors.ink;
    final logo =
        onDark ? 'pipe_buyer_logo_on_dark' : 'pipe_buyer_logo_transparent';
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Pipe Buyer home',
          child: Tooltip(
            message: 'Pipe Buyer home',
            excludeFromSemantics: true,
            child: InkWell(
              key: const Key('pipe-buyer-header-logo'),
              onTap: onHome,
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 68,
                height: 48,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 2,
                  ),
                  child: Image.asset(
                    'assets/images/$logo.png',
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) => Center(
                      child: Text(
                        'Pipe Buyer',
                        style: TextStyle(
                          color: foreground,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 1,
          height: 23,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: foreground.withValues(alpha: .25),
        ),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: foreground,
              fontSize: 17,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
