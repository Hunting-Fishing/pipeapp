import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'pipebuyer_ios_kit.dart';

const _navy = Color(0xFF0A2136);
const _orange = Color(0xFFC74A00);
const _border = Color(0xFFD8E6F2);
const _chipSurface = Color(0xFFF4F7FA);

/// Native entry point. All authentication and navigation stay in the auth page.
class MarketplaceMobileWelcome extends StatelessWidget {
  const MarketplaceMobileWelcome({
    super.key,
    required this.onSignUp,
    required this.onSignIn,
    required this.canDismiss,
    required this.providers,
    required this.status,
    this.onBrowseServices,
    this.onOpenTerms,
    this.onOpenPrivacy,
  });

  final VoidCallback? onSignUp;
  final VoidCallback? onSignIn;
  final bool canDismiss;
  final Widget providers;
  final String? status;
  final VoidCallback? onBrowseServices;
  final VoidCallback? onOpenTerms;
  final VoidCallback? onOpenPrivacy;

  @override
  Widget build(BuildContext context) {
    final busy = onSignUp == null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final width = bounds.maxWidth;
                  final compact = bounds.maxHeight < 740;
                  final topPadding = MediaQuery.paddingOf(context).top;
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: bounds.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _OilfieldHeader(
                                canDismiss: canDismiss && !busy,
                                topInset: topPadding,
                              ),
                              _content(context, width, compact),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: const [
                                Text(
                                  kPipeBuyerCopyrightLine,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 1),
                                IosVersionFooter(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: SizedBox(
                              height: (width * .14).clamp(
                                MediaQuery.paddingOf(context).bottom + 12,
                                72.0,
                              ),
                              width: width,
                              child: SvgPicture.asset(
                                'assets/images/pipe_buyer_auth_footer.svg',
                                fit: BoxFit.fill,
                                excludeFromSemantics: true,
                              ),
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

  Widget _content(BuildContext context, double width, bool compact) {
    final busy = onSignUp == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(width * .05, 4, width * .05, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Image.asset(
              'assets/images/pipe_buyer_logo_transparent.png',
              height: (width * .18).clamp(52, compact ? 62 : 74),
              semanticLabel: 'Pipe Buyer',
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text.rich(
              const TextSpan(
                text: 'Welcome to ',
                children: [
                  TextSpan(
                    text: 'Pipe Buyer',
                    style: TextStyle(color: _orange),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: (width * .065).clamp(22, 29),
                fontWeight: FontWeight.w900,
                letterSpacing: -.7,
                height: 1.12,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'North America’s marketplace for oilfield pipe, equipment, negotiations, and Dispatch.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF516275),
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          SizedBox(height: compact ? 10 : 14),
          const _Features(),
          SizedBox(height: compact ? 12 : 16),
          if (status != null) ...[
            PipeStatusSurface(
              message: status!,
              tone: PipeStatusTone.error,
              liveRegion: true,
            ),
            const SizedBox(height: 10),
          ],
          if (busy) ...[
            const LinearProgressIndicator(
              semanticsLabel: 'Signing in',
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: onSignUp,
            style: FilledButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: _shape,
              textStyle: _buttonText,
            ),
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
            label: const Text('Sign Up'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onSignIn,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _navy,
              minimumSize: const Size.fromHeight(50),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              side: const BorderSide(color: _border, width: 1.5),
              shape: _shape,
              textStyle: _buttonText,
            ),
            icon: const Icon(Icons.login_rounded, size: 20, color: _orange),
            label: const Text('Sign In'),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Row(
              children: [
                Expanded(child: Divider(color: _border, thickness: 1)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    'OR',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: _border, thickness: 1)),
              ],
            ),
          ),
          providers,
          if (onBrowseServices != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: busy ? null : onBrowseServices,
              style: TextButton.styleFrom(
                foregroundColor: _navy,
                minimumSize: const Size.fromHeight(44),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              icon: const Icon(
                Icons.manage_search_rounded,
                size: 18,
                color: _orange,
              ),
              label: const Text('Browse Services Directory first →'),
            ),
          ],
          const SizedBox(height: 6),
          _WelcomeLegalNotice(
            onOpenTerms: busy ? null : onOpenTerms,
            onOpenPrivacy: busy ? null : onOpenPrivacy,
          ),
        ],
      ),
    );
  }

  static const _buttonText = TextStyle(
    fontFamily: PipeBuyerTypography.uiFontFamily,
    fontSize: 16.5,
    fontWeight: FontWeight.w800,
  );
  static final _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
}

class _OilfieldHeader extends StatelessWidget {
  const _OilfieldHeader({
    required this.canDismiss,
    required this.topInset,
  });

  final bool canDismiss;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2.25,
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
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x88071938),
                  Color(0x22071938),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          SvgPicture.asset(
            'assets/images/pipe_buyer_auth_wave.svg',
            fit: BoxFit.fill,
            excludeFromSemantics: true,
          ),
          Positioned(
            top: topInset + 8,
            left: 16,
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _navy.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 13,
                      color: Color(0xFFFFA45E),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'OILFIELD COMMERCE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (canDismiss)
            Positioned(
              top: topInset + 4,
              right: 8,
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
    ('Buy', Icons.inventory_2_outlined, _navy),
    ('Sell', Icons.sell_outlined, _orange),
    ('Negotiate', Icons.handshake_outlined, _orange),
    ('Dispatch', Icons.local_shipping_outlined, _navy),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (label, icon, color) in _items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _chipSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 15),
                const SizedBox(width: 5),
                Text(
                  label,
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
  }
}

class _WelcomeLegalNotice extends StatelessWidget {
  const _WelcomeLegalNotice({
    required this.onOpenTerms,
    required this.onOpenPrivacy,
  });

  final VoidCallback? onOpenTerms;
  final VoidCallback? onOpenPrivacy;

  @override
  Widget build(BuildContext context) {
    const baseStyle = TextStyle(
      color: Color(0xFF64748B),
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      height: 1.35,
    );
    const linkStyle = TextStyle(
      color: _navy,
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      decoration: TextDecoration.underline,
    );

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 3,
      runSpacing: 2,
      children: [
        const Text('By continuing, you agree to our', style: baseStyle),
        InkWell(
          key: const Key('welcome-terms-link'),
          borderRadius: BorderRadius.circular(6),
          onTap: onOpenTerms,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 3, vertical: 4),
            child: Text('Terms', style: linkStyle),
          ),
        ),
        const Text('and', style: baseStyle),
        InkWell(
          key: const Key('welcome-privacy-link'),
          borderRadius: BorderRadius.circular(6),
          onTap: onOpenPrivacy,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 3, vertical: 4),
            child: Text('Privacy Policy', style: linkStyle),
          ),
        ),
      ],
    );
  }
}
