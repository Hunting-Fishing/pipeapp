import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_theme.dart';

const _navy = Color(0xFF071938);
const _orange = Color(0xFFEE5700);

/// Native entry point. All authentication and navigation stay in the auth page.
class MarketplaceMobileWelcome extends StatelessWidget {
  const MarketplaceMobileWelcome({
    super.key,
    required this.onSignUp,
    required this.onSignIn,
    required this.canDismiss,
    required this.providers,
    required this.status,
  });

  final VoidCallback? onSignUp;
  final VoidCallback? onSignIn;
  final bool canDismiss;
  final Widget providers;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final busy = onSignUp == null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final width = bounds.maxWidth;
                  final compact = bounds.maxHeight < 720;
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: bounds.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _OilfieldHeader(canDismiss: canDismiss && !busy),
                          _content(width, compact),
                          SizedBox(
                            height: (width * .22).clamp(
                              MediaQuery.paddingOf(context).bottom + 8,
                              double.infinity,
                            ),
                            width: width,
                            child: SvgPicture.asset(
                              'assets/images/pipe_buyer_auth_footer.svg',
                              fit: BoxFit.fill,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(double width, bool compact) {
    final busy = onSignUp == null;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: width * .043,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset(
            'assets/images/pipe_buyer_logo_transparent.png',
            height: (width * .245).clamp(
              64,
              compact ? 76 : 100,
            ),
            semanticLabel: 'Pipe Buyer',
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text.rich(
              const TextSpan(
                text: 'Welcome to ',
                children: [
                  TextSpan(
                    text: 'Pipe Buyer',
                    style: TextStyle(
                      color: _orange,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: (width * .066).clamp(21, 30),
                fontWeight: FontWeight.w800,
                letterSpacing: -.8,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Manage listings, negotiate offers,\nsubmit timed offers and access Dispatch.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PipeBuyerColors.slate,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.32,
            ),
          ),
          SizedBox(height: compact ? 10 : 17),
          const _Features(),
          SizedBox(height: compact ? 12 : 18),
          if (status != null) ...[
            PipeStatusSurface(
              message: status!,
              tone: PipeStatusTone.error,
              liveRegion: true,
            ),
            const SizedBox(height: 10),
          ],
          if (busy)
            const LinearProgressIndicator(
              semanticsLabel: 'Signing in',
            ),
          FilledButton.icon(
            onPressed: onSignUp,
            style: FilledButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: _shape,
              textStyle: _buttonText,
            ),
            icon: const Icon(
              Icons.person_add_alt_1_outlined,
            ),
            label: const Text('Sign Up'),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: onSignIn,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFD34800),
              minimumSize: const Size.fromHeight(48),
              side: const BorderSide(
                color: _orange,
                width: 1.6,
              ),
              shape: _shape,
              textStyle: _buttonText,
            ),
            icon: const Icon(Icons.person_outline),
            label: const Text('Sign In'),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(
              vertical: 9,
              horizontal: 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Divider(
                    color: Color(0xFF9FAEC1),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  child: Text(
                    'OR',
                    style: TextStyle(
                      color: PipeBuyerColors.slate,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(
                    color: Color(0xFF9FAEC1),
                  ),
                ),
              ],
            ),
          ),
          providers,
        ],
      ),
    );
  }

  static const _buttonText = TextStyle(
    fontFamily: PipeBuyerTypography.uiFontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w800,
  );
  static final _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );
}

class _OilfieldHeader extends StatelessWidget {
  const _OilfieldHeader({required this.canDismiss});
  final bool canDismiss;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2.34,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            bottom: 2,
            child: Image.asset(
              'assets/images/pipe_buyer_auth_oilfield.jpg',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          SvgPicture.asset(
            'assets/images/pipe_buyer_auth_wave.svg',
            fit: BoxFit.fill,
            excludeFromSemantics: true,
          ),
          Align(
            alignment: const Alignment(-.82, -.82),
            child: FractionallySizedBox(
              widthFactor: .56,
              heightFactor: .31,
              child: FittedBox(
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text.rich(
                      TextSpan(
                        text: 'The Marketplace for\nOilfield ',
                        children: [
                          TextSpan(
                            text: 'Pipe',
                            style: TextStyle(color: Color(0xFFFF932D)),
                          ),
                          TextSpan(text: ' & '),
                          TextSpan(
                            text: 'Materials',
                            style: TextStyle(color: Color(0xFFFF932D)),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                        height: 1.1,
                        shadows: [Shadow(blurRadius: 5, color: _navy)],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 60,
                      height: 4,
                      color: PipeBuyerColors.orange,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (canDismiss)
            Positioned(
              top: 4,
              right: 4,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: _navy.withValues(alpha: .78),
                  foregroundColor: Colors.white,
                ),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _Features extends StatelessWidget {
  const _Features();

  static const _items = [
    ('Buy', null, _navy),
    ('Sell', Icons.sell_outlined, _orange),
    ('Negotiate', Icons.handshake_outlined, _orange),
    ('Dispatch', Icons.local_shipping, _navy),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final columns =
            bounds.maxWidth >= MediaQuery.textScalerOf(context).scale(80) * 4
                ? 4
                : 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, icon, color) in _items)
              Container(
                width: (bounds.maxWidth - 8 * (columns - 1)) / columns,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F3F8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    if (icon == null)
                      SvgPicture.asset(
                        'assets/images/pipe_buyer_auth_pipe.svg',
                        height: 31,
                        excludeFromSemantics: true,
                      )
                    else
                      Icon(icon, color: color, size: 31),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
