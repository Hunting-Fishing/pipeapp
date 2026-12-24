import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import 'dispatch_promotion_code_field.dart';
import 'marketplace_command_client.dart';
import 'marketplace_dispatch_subscription_checkout.dart';
import 'marketplace_policy_center.dart';
import 'pipebuyer_ios_kit.dart';

bool dispatchMembershipStatusActive(Map<String, dynamic>? data) =>
    data != null && data['active'] == true;

bool dispatchHostedStripeSurfaceAllowed({required bool isWeb}) => isWeb;

String dispatchMembershipPromotionHint(String plan) {
  if (!dispatchPromotionCodeEntryAvailable(plan)) return '';
  return 'Have a promo code? Apply it here before payment.';
}

String dispatchMembershipPaidThrough(Map<String, dynamic>? data) {
  final millis = (data?['currentPeriodEndMillis'] as num?)?.toInt();
  if (millis == null || millis <= 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}

Map<String, dynamic> _stringMap(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

String dispatchSubscriptionPriceLabel(
  Map<String, dynamic>? catalog,
  String plan,
) {
  final plans = _stringMap(catalog?['plans']);
  final entry = _stringMap(plans[plan]);
  final amountMinor = (entry['amountMinor'] as num?)?.toInt();
  final amount = amountMinor != null
      ? amountMinor / 100
      : (entry['amount'] as num?)?.toDouble();
  if (amount == null || amount < 0) return 'Price unavailable';
  final currency = '${entry['currency'] ?? 'CAD'}'.toUpperCase();
  final interval = '${entry['interval'] ?? ''}'.trim().toLowerCase();
  if (interval.isEmpty) return 'Price unavailable';
  final amountText = amount == amount.roundToDouble()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
  final prefix = currency == 'CAD' ? 'CA\$' : '$currency \$';
  return '$prefix$amountText / $interval';
}

class MarketplaceDispatchMembershipPage extends StatefulWidget {
  const MarketplaceDispatchMembershipPage({
    super.key,
    this.initialPromotionCode = '',
  });

  final String initialPromotionCode;

  @override
  State<MarketplaceDispatchMembershipPage> createState() =>
      _MarketplaceDispatchMembershipPageState();
}

class _MarketplaceDispatchMembershipPageState
    extends State<MarketplaceDispatchMembershipPage> {
  final _commands = MarketplaceCommandClient();
  final _checkoutPromoController = TextEditingController();
  final _existingPromoController = TextEditingController();
  late Future<Map<String, dynamic>> _status;
  late Future<Map<String, dynamic>> _catalog;
  String? _busyPlan;
  bool _portalBusy = false;
  bool _checkoutPromoBusy = false;
  bool _existingPromoBusy = false;
  String _checkoutPromoSummary = '';
  String _existingPromoSummary = '';

  @override
  void initState() {
    super.initState();
    final initialPromo = widget.initialPromotionCode.trim();
    if (initialPromo.isNotEmpty) {
      _checkoutPromoController.text = initialPromo;
      _checkoutPromoSummary = initialPromo.toLowerCase() == 'pipebuyer2026'
          ? '100% off for your first 6 months (select Monthly plan)'
          : 'Promo code pre-filled for checkout';
    }
    _status = _loadStatus();
    _catalog = dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb)
        ? _loadCatalog()
        : Future.value(const {});
  }

  @override
  void dispose() {
    _checkoutPromoController.dispose();
    _existingPromoController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadStatus() =>
      _commands.execute('getDispatchSubscriptionStatus', const {});

  Future<Map<String, dynamic>> _loadCatalog() =>
      _commands.execute('getDispatchSubscriptionCatalog', const {});

  void _refresh() {
    setState(() {
      _status = _loadStatus();
      if (dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb)) {
        _catalog = _loadCatalog();
      }
    });
  }

  Future<void> _openPolicies() async {
    if (!dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb)) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MarketplacePolicyCenterPage(),
      ),
    );
    if (mounted) _refresh();
  }

  void _checkoutPromoChanged(String value) {
    if (_checkoutPromoSummary.isEmpty) return;
    setState(() => _checkoutPromoSummary = '');
  }

  void _existingPromoChanged(String value) {
    if (_existingPromoSummary.isEmpty) return;
    setState(() => _existingPromoSummary = '');
  }

  Future<void> _applyCheckoutPromo() async {
    if (!dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb) ||
        _checkoutPromoBusy ||
        _busyPlan != null ||
        _portalBusy) {
      return;
    }
    final code = _checkoutPromoController.text.trim();
    if (code.isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Enter a promo code first.',
        tone: PipeStatusTone.info,
      );
      return;
    }
    setState(() {
      _checkoutPromoBusy = true;
      _checkoutPromoSummary = '';
    });
    try {
      final result = await _commands.execute(
        'createDispatchSubscriptionCheckout',
        <String, Object?>{'plan': 'monthly', 'promotionCode': code},
        timeout: const Duration(seconds: 45),
      );
      if (result['promotionCodeApplied'] != true) {
        throw StateError('Stripe did not confirm that promo code.');
      }
      final summary = '${result['promotionCodeSummary'] ?? ''}'.trim();
      if (!mounted) return;
      setState(() {
        _checkoutPromoSummary = summary.isEmpty
            ? 'Promo code accepted by Stripe.'
            : 'Promo applied — $summary.';
      });
      PipeFeedback.show(
        context,
        message: _checkoutPromoSummary,
        tone: PipeStatusTone.success,
      );
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback:
              'That promo code could not be applied. Check it and try again.',
        ),
        tone: PipeStatusTone.error,
      );
    } finally {
      if (mounted) setState(() => _checkoutPromoBusy = false);
    }
  }

  Future<void> _checkout(String plan) async {
    if (!dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb) ||
        _busyPlan != null ||
        _portalBusy ||
        _checkoutPromoBusy) {
      return;
    }
    setState(() => _busyPlan = plan);
    try {
      final code =
          plan == 'monthly' ? _checkoutPromoController.text.trim() : '';
      final payload = <String, Object?>{'plan': plan};
      if (code.isNotEmpty) payload['promotionCode'] = code;
      final result = await _commands.execute(
        'createDispatchSubscriptionCheckout',
        payload,
        timeout: const Duration(seconds: 45),
      );
      if (code.isNotEmpty && result['promotionCodeApplied'] != true) {
        throw StateError('Stripe did not confirm that promo code.');
      }
      final uri = Uri.tryParse('${result['checkoutUrl'] ?? ''}');
      final host = uri?.host.toLowerCase() ?? '';
      if (uri == null ||
          uri.scheme != 'https' ||
          !(host == 'stripe.com' || host.endsWith('.stripe.com'))) {
        throw StateError('Stripe did not return a valid membership checkout.');
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        throw StateError('Secure Stripe Checkout could not be opened.');
      }
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback: 'Dispatch membership checkout could not be started.',
        ),
        tone: PipeStatusTone.error,
      );
      _refresh();
    } finally {
      if (mounted) setState(() => _busyPlan = null);
    }
  }

  Future<void> _applyExistingPromotion() async {
    if (!dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb) ||
        _existingPromoBusy ||
        _portalBusy ||
        _busyPlan != null) {
      return;
    }
    final code = _existingPromoController.text.trim();
    if (code.isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Enter a promo code first.',
        tone: PipeStatusTone.info,
      );
      return;
    }
    setState(() {
      _existingPromoBusy = true;
      _existingPromoSummary = '';
    });
    try {
      final result = await _commands.execute(
        'applyDispatchSubscriptionPromotionCode',
        <String, Object?>{'promotionCode': code},
        timeout: const Duration(seconds: 30),
      );
      if (result['applied'] != true) {
        throw StateError('Stripe did not confirm that promo code.');
      }
      final summary = '${result['promotionSummary'] ?? ''}'.trim();
      if (!mounted) return;
      setState(() {
        _existingPromoSummary = summary.isEmpty
            ? 'Promo applied to future eligible invoices.'
            : 'Promo applied — $summary. Future eligible invoices will use it.';
      });
      PipeFeedback.show(
        context,
        message: _existingPromoSummary,
        tone: PipeStatusTone.success,
      );
      _refresh();
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback:
              'That promo code could not be applied to this subscription.',
        ),
        tone: PipeStatusTone.error,
      );
    } finally {
      if (mounted) setState(() => _existingPromoBusy = false);
    }
  }

  Future<void> _openPortal() async {
    if (!dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb) ||
        _portalBusy ||
        _busyPlan != null ||
        _existingPromoBusy) {
      return;
    }
    setState(() => _portalBusy = true);
    try {
      final result = await _commands.execute(
        'createDispatchSubscriptionPortalSession',
        const {},
        timeout: const Duration(seconds: 30),
      );
      final uri = Uri.tryParse('${result['portalUrl'] ?? ''}');
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.toLowerCase() != 'billing.stripe.com') {
        throw StateError(
            'Stripe did not return a valid billing management link.');
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        throw StateError('Stripe subscription management could not be opened.');
      }
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback: 'Dispatch subscription management is unavailable.',
        ),
        tone: PipeStatusTone.error,
      );
      _refresh();
    } finally {
      if (mounted) setState(() => _portalBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to manage Dispatch membership.')),
      );
    }
    final hostedStripeAllowed =
        dispatchHostedStripeSurfaceAllowed(isWeb: kIsWeb);
    return Scaffold(
      backgroundColor: PipeBuyerIosTokens.canvas,
      appBar: buildIosAppBar(
        title: 'Dispatch membership',
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IosHeaderIconButton(
                tooltip: 'Refresh membership status',
                onPressed: _refresh,
                icon: Icons.refresh_rounded,
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _status,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final active = dispatchMembershipStatusActive(data);
          final plan = '${data?['plan'] ?? ''}'.trim().toLowerCase();
          final paidThrough = dispatchMembershipPaidThrough(data);
          final paymentIssue = data?['paymentIssue'] == true;
          final cancelAtPeriodEnd = data?['cancelAtPeriodEnd'] == true;
          final managementAvailable =
              hostedStripeAllowed && data?['managementAvailable'] == true;
          final loading = snapshot.connectionState == ConnectionState.waiting;
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _MembershipStatusCard(
                active: active,
                plan: plan,
                paidThrough: paidThrough,
                paymentIssue: paymentIssue,
                cancelAtPeriodEnd: cancelAtPeriodEnd,
                managementAvailable: managementAvailable,
                managementBusy: _portalBusy,
                loading: loading,
                error: snapshot.hasError,
                onRetry: _refresh,
                onManage: _openPortal,
              ),
              if (active &&
                  hostedStripeAllowed &&
                  !loading &&
                  !snapshot.hasError) ...[
                const SizedBox(height: 16),
                _ExistingSubscriptionPromotionCard(
                  monthly: plan == 'monthly',
                  controller: _existingPromoController,
                  busy: _existingPromoBusy,
                  appliedSummary: _existingPromoSummary,
                  onChanged: _existingPromoChanged,
                  onApply: _applyExistingPromotion,
                ),
              ],
              const SizedBox(height: 16),
              if (!hostedStripeAllowed)
                const IosGroupedCard(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IosIconTile(
                        icon: Icons.shield_outlined,
                        color: PipeBuyerIosTokens.blue,
                        background: PipeBuyerIosTokens.blueSoft,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Subscription purchasing is unavailable in this app build',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: PipeBuyerIosTokens.navy,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Existing active Dispatch memberships continue to work. New purchases and Stripe billing-management controls stay disabled here until the required native-store billing path is implemented.',
                              style: TextStyle(color: PipeBuyerIosTokens.slate),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else if (!active) ...[
                const Text(
                  'Choose your Dispatch membership',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Joining Dispatch is free. A paid membership is required before a carrier submits bids. Stripe securely handles recurring billing.',
                ),
                const SizedBox(height: 16),
                FutureBuilder<Map<String, dynamic>>(
                  future: _catalog,
                  builder: (context, catalogSnapshot) {
                    final catalog = catalogSnapshot.data;
                    final checkoutAvailable =
                        catalog?['checkoutAvailable'] == true;
                    final policyReviewRequired =
                        catalog?['policyAcceptanceRequired'] == true;
                    final catalogUnavailable = catalogSnapshot.hasError ||
                        catalogSnapshot.connectionState ==
                            ConnectionState.waiting;
                    final statusUnavailable = snapshot.hasError ||
                        snapshot.connectionState == ConnectionState.waiting;
                    final checkoutDisabled = _busyPlan != null ||
                        _portalBusy ||
                        _checkoutPromoBusy ||
                        statusUnavailable ||
                        catalogUnavailable ||
                        !checkoutAvailable;
                    final cards = [
                      _PlanCard(
                        title: 'Dispatch Monthly',
                        price:
                            dispatchSubscriptionPriceLabel(catalog, 'monthly'),
                        description:
                            'Flexible recurring Dispatch carrier bidding access.',
                        promotionHint:
                            dispatchMembershipPromotionHint('monthly'),
                        promotionEntry: DispatchPromotionCodeField(
                          controller: _checkoutPromoController,
                          busy: _checkoutPromoBusy,
                          enabled: !checkoutDisabled,
                          appliedSummary: _checkoutPromoSummary,
                          onChanged: _checkoutPromoChanged,
                          onApply: _applyCheckoutPromo,
                          helperText:
                              'Apply it here before payment. If you leave it blank, Stripe Checkout also has a promo-code entry.',
                        ),
                        icon: Icons.calendar_month_outlined,
                        busy: _busyPlan == 'monthly',
                        disabled: checkoutDisabled,
                        onPressed: () => _checkout('monthly'),
                      ),
                      _PlanCard(
                        title: 'Dispatch Yearly',
                        price:
                            dispatchSubscriptionPriceLabel(catalog, 'yearly'),
                        description:
                            'Annual recurring Dispatch carrier bidding access.',
                        icon: Icons.calendar_today_outlined,
                        busy: _busyPlan == 'yearly',
                        disabled: checkoutDisabled,
                        onPressed: () => _checkout('yearly'),
                      ),
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (catalogSnapshot.hasError)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Current subscription pricing could not be verified from the server. Payment is disabled until pricing is available.',
                            ),
                          )
                        else if (!catalogUnavailable &&
                            policyReviewRequired) ...[
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Review and accept the current Pipe Buyer policies before starting Dispatch billing. No charge has been created.',
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: _openPolicies,
                              icon: const Icon(Icons.fact_check_outlined),
                              label: const Text('Review current policies'),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ] else if (!catalogUnavailable && !checkoutAvailable)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Dispatch subscription checkout is currently held by Pipe Buyer payment-readiness controls.',
                            ),
                          ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth >= 720) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: cards[0]),
                                  const SizedBox(width: 14),
                                  Expanded(child: cards[1]),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                cards[0],
                                const SizedBox(height: 12),
                                cards[1],
                              ],
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                IosGroupedCard(
                  color: PipeBuyerIosTokens.blueSoft,
                  borderColor: PipeBuyerIosTokens.blueBorder,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.lock_outline,
                        color: PipeBuyerIosTokens.blue,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pipe Buyer never accepts a subscription amount from the app. The server selects the approved Stripe Price ID, Stripe validates any promo code, and Stripe confirms payment by signed webhook before membership is treated as paid.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class MarketplacePaymentReturnPage extends StatelessWidget {
  const MarketplacePaymentReturnPage({
    super.key,
    required this.success,
    this.flow,
    this.requestId,
    this.transactionId,
  });

  final bool success;
  final String? flow;
  final String? requestId;
  final String? transactionId;

  @override
  Widget build(BuildContext context) {
    final normalizedFlow = (flow ?? '').trim().toLowerCase();
    final isDirectory = normalizedFlow == 'yellow_pages';
    final isMarketplace =
        normalizedFlow == 'marketplace' || normalizedFlow == 'external_fee';
    final isVip = normalizedFlow == 'vip';

    final String bodyText;
    if (isDirectory) {
      bodyText = success
          ? 'Your Oilfield Directory priority subscription has been submitted to Stripe${requestId != null && requestId!.isNotEmpty ? " (Ref #$requestId)" : ""}. Once Stripe confirms your payment via signed server webhook and our directory team verifies your listing, your priority placement activates automatically.'
          : 'Checkout was cancelled before payment completed. Your Oilfield Directory listing request remains saved, and you can resume payment anytime.';
    } else if (isMarketplace) {
      bodyText = success
          ? 'Stripe received your marketplace payment submission${transactionId != null && transactionId!.isNotEmpty ? " (Tx #$transactionId)" : ""}. Pipe Buyer updates transaction settlement status as soon as the signed Stripe webhook confirms payment.'
          : 'Checkout was cancelled and your card was not charged. You can return to your marketplace transaction whenever you are ready.';
    } else if (isVip) {
      bodyText = success
          ? 'Stripe received your Pipe Buyer VIP checkout submission. VIP access activates automatically once the signed Stripe webhook confirms your paid invoice.'
          : 'VIP checkout was cancelled and no subscription charge was made.';
    } else {
      bodyText = success
          ? 'Pipe Buyer does not grant paid access from this browser redirect. Your membership becomes active only after Stripe confirms the paid invoice through the signed server webhook.'
          : 'Pipe Buyer does not mark a membership paid when checkout is cancelled. You can return to membership options whenever you are ready.';
    }

    final String ctaLabel = isDirectory
        ? 'Return to Oilfield Directory'
        : (isMarketplace || isVip
            ? 'Return to Pipe Buyer'
            : 'View Dispatch membership');

    return Scaffold(
      backgroundColor: PipeBuyerIosTokens.canvas,
      appBar: buildIosAppBar(
        title: success ? 'Payment submitted' : 'Payment cancelled',
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: IosGroupedCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    success ? Icons.verified_outlined : Icons.cancel_outlined,
                    size: 54,
                    color: success
                        ? PipeBuyerIosTokens.green
                        : PipeBuyerIosTokens.slate,
                  ),
                    const SizedBox(height: 14),
                    Text(
                      success
                          ? 'Stripe received your checkout submission'
                          : 'Checkout was cancelled',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      bodyText,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () {
                        final router = GoRouter.maybeOf(context);
                        if (isDirectory && router != null) {
                          router.go('/services');
                          return;
                        }
                        if ((isMarketplace || isVip) && router != null) {
                          router.go('/');
                          return;
                        }
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) =>
                                const MarketplaceDispatchMembershipPage(),
                          ),
                        );
                      },
                      icon: Icon(
                        isDirectory
                            ? Icons.menu_book_rounded
                            : Icons.workspace_premium_outlined,
                      ),
                      label: Text(ctaLabel),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back'),
                    ),
                  ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MembershipStatusCard extends StatelessWidget {
  const _MembershipStatusCard({
    required this.active,
    required this.plan,
    required this.paidThrough,
    required this.paymentIssue,
    required this.cancelAtPeriodEnd,
    required this.managementAvailable,
    required this.managementBusy,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onManage,
  });

  final bool active;
  final String plan;
  final String paidThrough;
  final bool paymentIssue;
  final bool cancelAtPeriodEnd;
  final bool managementAvailable;
  final bool managementBusy;
  final bool loading;
  final bool error;
  final VoidCallback onRetry;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) => IosGroupedCard(
        color: active
            ? PipeBuyerIosTokens.greenSoft
            : PipeBuyerIosTokens.orangeSoft,
        borderColor: active
            ? PipeBuyerIosTokens.greenBorder
            : PipeBuyerIosTokens.orangeBorder,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              active ? Icons.verified_outlined : Icons.info_outline,
              color: active
                  ? PipeBuyerIosTokens.green
                  : PipeBuyerIosTokens.orange,
            ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loading
                          ? 'Checking membership…'
                          : error
                              ? 'Membership status unavailable'
                              : active
                                  ? 'Dispatch membership active'
                                  : 'No active paid membership',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    if (active)
                      Text(
                        '${plan.trim().isEmpty ? 'Dispatch' : plan.trim()}${paidThrough.isEmpty ? '' : ' • paid through $paidThrough'}',
                      ),
                    if (active && paymentIssue) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Stripe reported a payment issue. Your already-paid access remains valid only through the paid-through date shown above.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (active && cancelAtPeriodEnd) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Renewal is cancelled at period end. Dispatch access remains available through the paid-through date shown above.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (managementAvailable && !loading && !error) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: managementBusy ? null : onManage,
                        icon: managementBusy
                            ? const SizedBox.square(
                                dimension: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.manage_accounts_outlined),
                        label: Text(
                          managementBusy
                              ? 'Opening Stripe…'
                              : 'Manage billing with Stripe',
                        ),
                      ),
                    ],
                    if (error)
                      TextButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                  ],
                ),
              ),
            ],
        ),
      );
}

class _ExistingSubscriptionPromotionCard extends StatelessWidget {
  const _ExistingSubscriptionPromotionCard({
    required this.monthly,
    required this.controller,
    required this.busy,
    required this.appliedSummary,
    required this.onChanged,
    required this.onApply,
  });

  final bool monthly;
  final TextEditingController controller;
  final bool busy;
  final String appliedSummary;
  final ValueChanged<String> onChanged;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) => IosGroupedCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                IosIconTile(
                  icon: Icons.local_offer_outlined,
                  color: PipeBuyerIosTokens.orange,
                  background: PipeBuyerIosTokens.orangeSoft,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Have a promo code?',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: PipeBuyerIosTokens.navy,
                    ),
                  ),
                ),
              ],
            ),
              const SizedBox(height: 8),
              Text(
                monthly
                    ? 'Already subscribed? Enter an eligible code here. Stripe applies accepted discounts to future eligible invoices; your current paid period is not refunded.'
                    : 'Promo-code self-service is currently limited to monthly Dispatch memberships so an offer cannot accidentally discount a full annual invoice. Annual promo eligibility can be reviewed separately.',
              ),
              if (monthly) ...[
                const SizedBox(height: 14),
                DispatchPromotionCodeField(
                  controller: controller,
                  busy: busy,
                  appliedSummary: appliedSummary,
                  onChanged: onChanged,
                  onApply: onApply,
                  applyLabel: 'Apply to subscription',
                  helperText:
                      'Stripe checks expiration, customer eligibility, redemption limits, and any first-purchase restriction before applying the code.',
                ),
              ],
            ],
        ),
      );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.description,
    this.promotionHint = '',
    this.promotionEntry,
    required this.icon,
    required this.busy,
    required this.disabled,
    required this.onPressed,
  });

  final String title;
  final String price;
  final String description;
  final String promotionHint;
  final Widget? promotionEntry;
  final IconData icon;
  final bool busy;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IosGroupedCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IosIconTile(
              icon: icon,
              color: PipeBuyerIosTokens.orange,
              background: PipeBuyerIosTokens.orangeSoft,
              size: 42,
              iconSize: 22,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w900,
                color: PipeBuyerIosTokens.navy,
              ),
            ),
              const SizedBox(height: 4),
              Text(
                price,
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(description),
              if (promotionHint.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.local_offer_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        promotionHint,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
              if (promotionEntry != null) ...[
                const SizedBox(height: 12),
                promotionEntry!,
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: disabled ? null : onPressed,
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_outline),
                  label: Text(
                    busy
                        ? 'Opening secure checkout…'
                        : 'Continue to Secure Payment',
                  ),
                ),
              ),
            ],
        ),
      );
}
