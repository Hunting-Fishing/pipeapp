import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_components.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_action_menu.dart';
import 'marketplace_dispatch_directory.dart';
import 'marketplace_dispatch_my_requests_page.dart';
import 'marketplace_dispatch_request_service_page.dart';
import 'marketplace_navigation.dart';
import 'pipebuyer_ios_kit.dart';

enum DispatchSection {
  dashboard,
  requestService,
  directory,
  jobs,
}

enum DispatchAccountRole {
  customerOnly,
  providerOnly,
  customerAndProvider,
}

Future<String?> _openDispatchRequestService(BuildContext context) =>
    Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        fullscreenDialog: true,
        builder: (_) => const MarketplaceDispatchRequestServicePage(),
      ),
    );

Future<void> _openMyDispatchRequests(BuildContext context) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const MarketplaceDispatchMyRequestsPage(),
      ),
    );

class DispatchAccountState {
  const DispatchAccountState({
    required this.role,
    required this.providerRegistered,
    required this.providerStatus,
  });

  final DispatchAccountRole role;
  final bool providerRegistered;
  final String providerStatus;

  factory DispatchAccountState.fromCarrierProfile({
    required bool exists,
    Map<String, dynamic>? data,
  }) {
    if (!exists) {
      return const DispatchAccountState(
        role: DispatchAccountRole.customerOnly,
        providerRegistered: false,
        providerStatus: '',
      );
    }

    final profile = data ?? const <String, dynamic>{};
    final rawRoles = profile['dispatchRoles'] ?? profile['roles'];
    final roles = rawRoles is Iterable
        ? rawRoles
            .map((value) => value.toString().trim().toLowerCase())
            .where((value) => value.isNotEmpty)
            .toSet()
        : const <String>{};
    final hasExplicitRoles = roles.isNotEmpty;
    final customer = roles.contains('customer');
    final provider = roles.contains('provider') || exists;

    final role = hasExplicitRoles && provider && !customer
        ? DispatchAccountRole.providerOnly
        : provider
            ? DispatchAccountRole.customerAndProvider
            : DispatchAccountRole.customerOnly;

    return DispatchAccountState(
      role: role,
      providerRegistered: provider,
      providerStatus: '${profile['status'] ?? ''}'.trim(),
    );
  }

  bool get isProvider => providerRegistered;

  bool get canRequestServices => role != DispatchAccountRole.providerOnly;

  String get roleLabel => switch (role) {
        DispatchAccountRole.customerOnly => 'Customer',
        DispatchAccountRole.providerOnly => 'Provider',
        DispatchAccountRole.customerAndProvider => 'Customer + Provider',
      };

  String get providerActionLabel =>
      providerRegistered ? 'Company Profile' : 'List your business';

  String get providerStatusLabel {
    if (!providerRegistered) return 'Not listed';
    return switch (providerStatus) {
      'active' => 'Provider active',
      'pending_review' => 'Review pending',
      'changes_requested' => 'Changes requested',
      'suspended' => 'Provider suspended',
      'rejected' => 'Application rejected',
      _ => 'Provider account',
    };
  }
}

class MarketplaceDispatchNavigation extends StatefulWidget {
  const MarketplaceDispatchNavigation({
    super.key,
    required this.selected,
    required this.accountState,
    required this.onSelected,
    required this.onProviderAction,
  });

  final DispatchSection selected;
  final DispatchAccountState accountState;
  final ValueChanged<DispatchSection> onSelected;
  final VoidCallback onProviderAction;

  @override
  State<MarketplaceDispatchNavigation> createState() =>
      _MarketplaceDispatchNavigationState();
}

class _MarketplaceDispatchNavigationState
    extends State<MarketplaceDispatchNavigation> {
  bool _openingRequestService = false;

  @override
  void initState() {
    super.initState();
    _scheduleLegacyRequestInterception();
  }

  @override
  void didUpdateWidget(covariant MarketplaceDispatchNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _scheduleLegacyRequestInterception();
    }
  }

  void _scheduleLegacyRequestInterception() {
    if (widget.selected != DispatchSection.requestService ||
        _openingRequestService) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          widget.selected != DispatchSection.requestService ||
          _openingRequestService) {
        return;
      }
      await _launchRequestService(resetSelection: true);
    });
  }

  Future<void> _launchRequestService({required bool resetSelection}) async {
    if (_openingRequestService) return;
    setState(() => _openingRequestService = true);
    try {
      await _openDispatchRequestService(context);
    } finally {
      if (mounted) {
        setState(() => _openingRequestService = false);
        if (resetSelection) widget.onSelected(DispatchSection.dashboard);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleSelection = widget.selected == DispatchSection.requestService
        ? DispatchSection.dashboard
        : widget.selected;
    const segments = [
      ButtonSegment(
        value: DispatchSection.dashboard,
        icon: Icon(Icons.dashboard_outlined),
        label: Text('Dashboard'),
      ),
      ButtonSegment(
        value: DispatchSection.requestService,
        icon: Icon(Icons.add_road_outlined),
        label: Text('Request Service'),
      ),
      ButtonSegment(
        value: DispatchSection.directory,
        icon: Icon(Icons.business_outlined),
        label: Text('Directory'),
      ),
      ButtonSegment(
        value: DispatchSection.jobs,
        icon: Icon(Icons.work_outline),
        label: Text('Jobs'),
      ),
    ];
    void select(DispatchSection next) {
      if (next == DispatchSection.requestService) {
        _launchRequestService(resetSelection: false);
        return;
      }
      widget.onSelected(next);
    }

    final navigation = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<DispatchSection>(
        showSelectedIcon: false,
        segments: segments,
        selected: {visibleSelection},
        onSelectionChanged: (value) => select(value.first),
      ),
    );

    final searchServicesAction = OutlinedButton.icon(
      onPressed: () => MarketplaceNavigation.openSearchServices(context),
      icon: const Icon(Icons.manage_search_rounded),
      label: const Text('Search for Services'),
    );
    final myRequestsAction = OutlinedButton.icon(
      onPressed: () => _openMyDispatchRequests(context),
      icon: const Icon(Icons.assignment_outlined),
      label: const Text('My Requests'),
    );
    final providerAction = OutlinedButton.icon(
      onPressed: widget.onProviderAction,
      icon: Icon(
        widget.accountState.providerRegistered
            ? Icons.business_center_outlined
            : Icons.add_business_outlined,
      ),
      label: Text(widget.accountState.providerActionLabel),
    );
    final roleBadge = PipeBuyerStatusBadge(
      label: widget.accountState.roleLabel,
      icon: widget.accountState.providerRegistered
          ? Icons.swap_horiz_rounded
          : Icons.person_outline,
      tone: widget.accountState.providerRegistered
          ? PipeBuyerStatusTone.premium
          : PipeBuyerStatusTone.info,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          const gap = 8.0;
          final largeType = MediaQuery.textScalerOf(context).scale(14) > 19;
          final width = constraints.maxWidth >= 286 && !largeType
              ? (constraints.maxWidth - gap) / 2
              : constraints.maxWidth;
          final actions = [
            MarketplaceMenuAction(
              label: 'Dashboard',
              icon: Icons.dashboard_outlined,
              asset: 'pipe_buyer_directory_options.webp',
              selected: visibleSelection == DispatchSection.dashboard,
              onTap: () => select(DispatchSection.dashboard),
            ),
            MarketplaceMenuAction(
              label: 'Request Service',
              icon: Icons.add_road_outlined,
              asset: 'pipe_buyer_action_dispatch.webp',
              selected: false,
              onTap: () => select(DispatchSection.requestService),
            ),
            MarketplaceMenuAction(
              label: 'Directory',
              icon: Icons.business_outlined,
              asset: 'pipe_buyer_directory_town.webp',
              selected: visibleSelection == DispatchSection.directory,
              onTap: () => select(DispatchSection.directory),
            ),
            MarketplaceMenuAction(
              label: 'Jobs',
              icon: Icons.work_outline,
              asset: 'pipe_buyer_directory_sort.webp',
              selected: visibleSelection == DispatchSection.jobs,
              onTap: () => select(DispatchSection.jobs),
            ),
            MarketplaceMenuAction(
              label: 'Search for Services',
              icon: Icons.manage_search_rounded,
              asset: 'pipe_buyer_action_service_search.webp',
              selected: false,
              onTap: () => MarketplaceNavigation.openSearchServices(context),
            ),
            MarketplaceMenuAction(
              label: 'My Requests',
              icon: Icons.assignment_outlined,
              asset: 'pipe_buyer_action_wanted.webp',
              selected: false,
              onTap: () => _openMyDispatchRequests(context),
            ),
            MarketplaceMenuAction(
              label: widget.accountState.providerActionLabel,
              icon: Icons.add_business_outlined,
              asset: 'pipe_buyer_action_list_services.webp',
              selected: false,
              onTap: widget.onProviderAction,
            ),
          ];
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final action in actions)
              SizedBox(
                  width: width,
                  child: MarketplaceActionTile(
                    action: action,
                    compact: true,
                  )),
            roleBadge,
          ]);
        }
        if (constraints.maxWidth < 1320) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              navigation,
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  searchServicesAction,
                  myRequestsAction,
                  providerAction,
                  roleBadge,
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: navigation),
            const SizedBox(width: 12),
            searchServicesAction,
            const SizedBox(width: 8),
            myRequestsAction,
            const SizedBox(width: 8),
            roleBadge,
            const SizedBox(width: 8),
            providerAction,
          ],
        );
      },
    );
  }
}

class MarketplaceDispatchCustomerHome extends StatelessWidget {
  const MarketplaceDispatchCustomerHome({
    super.key,
    required this.onRequestService,
    required this.onBrowseDirectory,
    required this.onBrowseJobs,
    required this.onListBusiness,
  });

  // Retained as part of the existing constructor contract while R4 routes the
  // action to the dedicated review-before-submit page.
  final VoidCallback onRequestService;
  final VoidCallback onBrowseDirectory;
  final VoidCallback onBrowseJobs;
  final VoidCallback onListBusiness;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: PipeBuyerIosTokens.card,
              borderRadius: BorderRadius.circular(PipeBuyerIosTokens.cardRadius),
              border: Border.all(color: PipeBuyerIosTokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PipeBuyerStatusBadge(
                  label: 'PIPE BUYER DISPATCH',
                  icon: Icons.route_outlined,
                  tone: PipeBuyerStatusTone.premium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Find the service you need without starting another account.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: PipeBuyerIosTokens.navy,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Request transportation, browse industrial service providers, or list your own business in the Dispatch network.',
                  style: TextStyle(
                    color: PipeBuyerIosTokens.slate,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _openDispatchRequestService(context),
                      icon: const Icon(Icons.add_road_outlined),
                      label: const Text('Request Service'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PipeBuyerIosTokens.navy,
                        backgroundColor: PipeBuyerIosTokens.canvas,
                        side: const BorderSide(color: PipeBuyerIosTokens.border),
                      ),
                      onPressed: () =>
                          MarketplaceNavigation.openSearchServices(context),
                      icon: const Icon(Icons.manage_search_rounded),
                      label: const Text('Search for Services'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PipeBuyerIosTokens.navy,
                        backgroundColor: PipeBuyerIosTokens.canvas,
                        side: const BorderSide(color: PipeBuyerIosTokens.border),
                      ),
                      onPressed: onBrowseDirectory,
                      icon: const Icon(Icons.business_outlined),
                      label: const Text('Find Companies'),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: PipeBuyerIosTokens.orange,
                      ),
                      onPressed: onBrowseJobs,
                      icon: const Icon(Icons.work_outline),
                      label: const Text('Browse Jobs'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const PipeBuyerPageHeader(
            eyebrow: 'DISPATCH NETWORK',
            title: 'Choose what you need to do',
            subtitle:
                'Customers and service providers use the same Pipe Buyer account.',
            icon: Icons.hub_outlined,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 820;
              final width =
                  wide ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: PipeBuyerSectionCard(
                      title: 'I need a service',
                      subtitle:
                          'Start a Dispatch request or find a company by service and location.',
                      leading: const Icon(
                        Icons.search_outlined,
                        color: PipeBuyerColors.orange,
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _openDispatchRequestService(context),
                            icon: const Icon(Icons.add_road_outlined),
                            label: const Text('Request a service'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                MarketplaceNavigation.openSearchServices(
                              context,
                            ),
                            icon: const Icon(Icons.manage_search_rounded),
                            label: const Text('Search for Services'),
                          ),
                          OutlinedButton.icon(
                            onPressed: onBrowseDirectory,
                            icon: const Icon(Icons.business_outlined),
                            label: const Text('Browse directory'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: PipeBuyerSectionCard(
                      title: 'I provide services',
                      subtitle:
                          'Create or manage a provider profile for your company or owner/operator business.',
                      leading: const Icon(
                        Icons.business_center_outlined,
                        color: PipeBuyerColors.industrialBlue,
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: onListBusiness,
                            icon: const Icon(Icons.add_business_outlined),
                            label: const Text('List your business'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                MarketplaceNavigation.openListServices(context),
                            icon: const Icon(Icons.workspace_premium_outlined),
                            label: const Text('List Services (Priority Ad)'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      );
}

class MarketplaceDispatchDirectoryFoundation extends StatelessWidget {
  const MarketplaceDispatchDirectoryFoundation({
    super.key,
    required this.accountState,
    this.legacyProviderTools,
  });

  final DispatchAccountState accountState;
  final Widget? legacyProviderTools;

  @override
  Widget build(BuildContext context) => MarketplaceDispatchDirectoryPage(
        key: ValueKey(accountState.providerStatusLabel),
        legacyProviderTools: legacyProviderTools,
      );
}
