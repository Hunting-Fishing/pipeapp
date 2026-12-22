import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';

import '/auth/base_auth_user_provider.dart';

import '/flutter_flow/flutter_flow_util.dart';

import '/marketplace/oil_gas_marketplace.dart';
import '/marketplace/marketplace_about_page.dart';
import '/marketplace/marketplace_auctions_page.dart';
import '/marketplace/marketplace_auth_action_page.dart';
import '/marketplace/marketplace_deep_links.dart';
import '/marketplace/marketplace_dispatch_page.dart';
import '/marketplace/marketplace_dispatch_membership_page.dart';
import '/marketplace/marketplace_messages_page.dart';
import '/marketplace/marketplace_public_information.dart';
import '/marketplace/marketplace_public_profile_page.dart';
import '/marketplace/marketplace_payout_settings.dart';
import '/marketplace/marketplace_stripe_connect_return_page.dart';
import '/marketplace/marketplace_tax_compliance_admin_page.dart';
import '/marketplace/marketplace_tax_profile_page.dart';
import '/marketplace/pipebuyer_contact_center_dashboard.dart';
import '/marketplace/pipebuyer_insurance_admin_page.dart';
import '/marketplace/pipebuyer_insurance_hub_page.dart';
import '/marketplace/pipebuyer_real_estate_hub_page.dart';
import '/marketplace/pipebuyer_insurance_provider_apply_page.dart';
import '/marketplace/pipebuyer_list_services_page.dart';
import '/marketplace/pipebuyer_partner_admin_page.dart';
import '/marketplace/pipebuyer_partner_with_us_page.dart';
import '/marketplace/pipebuyer_shop_admin_page.dart';
import '/marketplace/pipebuyer_shop_store_page.dart';
import '/marketplace/pipebuyer_shop_vendor_apply_page.dart';
import '/marketplace/pipebuyer_yellow_pages_directory_page.dart';

export 'package:go_router/go_router.dart';

export 'serialization_util.dart';

const kTransitionInfoKey = '__transition_info__';

GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class AppStateNotifier extends ChangeNotifier {
  AppStateNotifier._();

  static AppStateNotifier? _instance;
  static AppStateNotifier get instance => _instance ??= AppStateNotifier._();

  BaseAuthUser? initialUser;
  BaseAuthUser? user;
  bool showSplashImage = true;
  String? _redirectLocation;

  /// Determines whether the app will refresh and build again when a sign
  /// in or sign out happens. This is useful when the app is launched or on an unexpected logout. However, this must be turned off when we
  /// intend to sign in/out and then navigate or perform any actions after.
  /// Otherwise, this will trigger a refresh and interrupt the action(s).
  bool notifyOnAuthChange = true;

  bool get loading => user == null || showSplashImage;
  bool get loggedIn => user?.loggedIn ?? false;
  bool get initiallyLoggedIn => initialUser?.loggedIn ?? false;
  bool get shouldRedirect => loggedIn && _redirectLocation != null;

  String getRedirectLocation() => _redirectLocation!;
  bool hasRedirect() => _redirectLocation != null;
  void setRedirectLocationIfUnset(String loc) => _redirectLocation ??= loc;
  void clearRedirectLocation() => _redirectLocation = null;

  /// Mark as not needing to notify on a sign in / out when we intend
  /// to perform subsequent actions (such as navigation) afterwards.
  /// Otherwise, this will trigger a refresh and interrupt the action(s).
  void updateNotifyOnAuthChange(bool notify) => notifyOnAuthChange = notify;

  void update(BaseAuthUser newUser) {
    final shouldUpdate =
        user?.uid == null || newUser.uid == null || user?.uid != newUser.uid;
    initialUser ??= newUser;
    user = newUser;
    // Refresh the app on auth change unless explicitly marked otherwise.
    // No need to update unless the user has changed.
    if (notifyOnAuthChange && shouldUpdate) {
      notifyListeners();
    }
    // Once again mark the notifier as needing to notify on auth change
    // (in order to catch any future updates).
    updateNotifyOnAuthChange(true);
  }

  void stopShowingSplashImage() {
    showSplashImage = false;
    notifyListeners();
  }
}

String _resolveInitialRouterLocation() {
  if (kIsWeb) {
    final path = Uri.base.path.isNotEmpty ? Uri.base.path : '/';
    if (path != '/' || Uri.base.queryParameters.isNotEmpty) {
      return Uri(
        path: path,
        queryParameters:
            Uri.base.queryParameters.isEmpty ? null : Uri.base.queryParameters,
      ).toString();
    }
  }
  return '/';
}

GoRouter createRouter(AppStateNotifier appStateNotifier) => GoRouter(
      initialLocation: _resolveInitialRouterLocation(),
      debugLogDiagnostics: true,
      refreshListenable: appStateNotifier,
      navigatorKey: appNavigatorKey,
      errorBuilder: (context, state) => const OilGasMarketplaceApp(),
      redirect: (context, state) {
        final actionMode = state.uri.queryParameters['mode']?.trim();
        final actionCode = state.uri.queryParameters['oobCode']?.trim() ?? '';
        if ((state.uri.path == '/' || state.uri.path == '/__/auth/action') &&
            actionCode.isNotEmpty &&
            isFirebaseAuthActionMode(actionMode)) {
          return Uri(
            path: MarketplaceDeepLinks.authActionPath,
            queryParameters: state.uri.queryParameters,
          ).toString();
        }
        final connectAction =
            state.uri.queryParameters['connect']?.trim().toLowerCase();
        if (state.uri.path == '/' &&
            (connectAction == 'return' || connectAction == 'refresh')) {
          return Uri(
            path: '/account/seller-payouts',
            queryParameters: {'connect': connectAction!},
          ).toString();
        }
        final paymentAction =
            state.uri.queryParameters['payment']?.trim().toLowerCase();
        if (state.uri.path == '/' &&
            (paymentAction == 'success' || paymentAction == 'cancel')) {
          final forwarded = <String, String>{};
          for (final entry in state.uri.queryParameters.entries) {
            if (entry.key != 'payment' && entry.value.trim().isNotEmpty) {
              forwarded[entry.key] = entry.value.trim();
            }
          }
          return Uri(
            path: paymentAction == 'success'
                ? '/payments/success'
                : '/payments/cancel',
            queryParameters: forwarded.isEmpty ? null : forwarded,
          ).toString();
        }
        return null;
      },
      routes: [
        FFRoute(
          name: '_initialize',
          path: '/',
          builder: (context, _) => const OilGasMarketplaceApp(),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.authActionRouteName,
          path: MarketplaceDeepLinks.authActionPath,
          builder: (context, params) => MarketplaceAuthActionPage(
            mode: params.getParam<String>('mode', ParamType.string) ?? '',
            oobCode: params.getParam<String>('oobCode', ParamType.string) ?? '',
            continueUrl:
                params.getParam<String>('continueUrl', ParamType.string),
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.listingRouteName,
          path: '/listings/:listingId',
          builder: (context, params) => MarketplaceListingRoutePage(
            listingId:
                params.getParam<String>('listingId', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.auctionRouteName,
          path: '/auctions/:listingId',
          builder: (context, params) => MarketplaceAuctionRoutePage(
            listingId:
                params.getParam<String>('listingId', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.profileRouteName,
          path: '/profiles/:userUid',
          builder: (context, params) => MarketplacePublicProfilePage(
            userUid: params.getParam<String>('userUid', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.conversationRouteName,
          path: '/conversations/:conversationId',
          requireAuth: true,
          builder: (context, params) {
            final conversationId =
                params.getParam<String>('conversationId', ParamType.string) ??
                    '';
            return MarketplaceConversationRoutePage(
              key: ValueKey(conversationId),
              conversationId: conversationId,
            );
          },
        ),
        FFRoute(
          name: MarketplaceDeepLinks.dispatchJobRouteName,
          path: '/dispatch/jobs/:jobId',
          requireAuth: true,
          builder: (context, params) => MarketplaceDispatchJobRoutePage(
            jobId: params.getParam<String>('jobId', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: 'dispatchMembership',
          path: '/payments/dispatch',
          requireAuth: true,
          builder: (context, params) => MarketplaceDispatchMembershipPage(
            initialPromotionCode:
                params.getParam<String>('promo', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: 'paymentSuccess',
          path: '/payments/success',
          builder: (context, params) => MarketplacePaymentReturnPage(
            success: true,
            flow: params.getParam<String>('flow', ParamType.string),
            requestId: params.getParam<String>('requestId', ParamType.string),
            transactionId: params.getParam<String>('tx', ParamType.string),
          ),
        ),
        FFRoute(
          name: 'paymentCancel',
          path: '/payments/cancel',
          builder: (context, params) => MarketplacePaymentReturnPage(
            success: false,
            flow: params.getParam<String>('flow', ParamType.string),
            requestId: params.getParam<String>('requestId', ParamType.string),
            transactionId: params.getParam<String>('tx', ParamType.string),
          ),
        ),
        FFRoute(
          name: 'marketplaceSellerPayouts',
          path: '/account/seller-payouts',
          requireAuth: true,
          builder: (context, params) {
            final connectAction = params
                    .getParam<String>('connect', ParamType.string)
                    ?.trim()
                    .toLowerCase() ??
                '';
            if (connectAction == 'return' || connectAction == 'refresh') {
              return MarketplaceStripeConnectReturnPage(
                connectAction: connectAction,
              );
            }
            return const MarketplacePayoutSettingsPage();
          },
        ),
        FFRoute(
          name: 'marketplaceTaxProfile',
          path: '/account/tax-profile',
          requireAuth: true,
          builder: (context, params) => const MarketplaceTaxProfilePage(),
        ),
        FFRoute(
          name: 'marketplaceTaxComplianceAdmin',
          path: '/admin/tax-compliance',
          requireAuth: true,
          builder: (context, params) =>
              const MarketplaceTaxComplianceAdminPage(),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.servicesDirectoryRouteName,
          path: MarketplaceDeepLinks.servicesDirectoryPath,
          builder: (context, params) => PipeBuyerYellowPagesDirectoryPage(
            initialQuery: params.getParam<String>('q', ParamType.string) ?? '',
            initialCategoryCode:
                params.getParam<String>('category', ParamType.string) ?? '',
            initialCountryCode:
                params.getParam<String>('country', ParamType.string) ?? '',
            initialViewMode:
                params.getParam<String>('view', ParamType.string) == 'lines'
                    ? YellowPagesViewMode.lines
                    : YellowPagesViewMode.grid,
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.listServicesRouteName,
          path: MarketplaceDeepLinks.listServicesPath,
          builder: (context, params) => PipeBuyerListServicesPage(
            claimedCompanyId:
                params.getParam<String>('claim', ParamType.string),
            initialPromotionCode:
                params.getParam<String>('promo', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.contactCenterRouteName,
          path: MarketplaceDeepLinks.contactCenterPath,
          requireAuth: true,
          builder: (context, params) => PipeBuyerContactCenterDashboard(
            initialSearchQuery:
                params.getParam<String>('q', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.partnerWithUsRouteName,
          path: MarketplaceDeepLinks.partnerWithUsPath,
          builder: (context, params) {
            final section =
                params.getParam<String>('section', ParamType.string);
            return PipeBuyerPartnerWithUsPage(
              initialSection: switch (section) {
                'showcase' => PartnerPageSection.showcase,
                'apply' => PartnerPageSection.apply,
                _ => PartnerPageSection.overview,
              },
              initialCategoryFilter:
                  params.getParam<String>('category', ParamType.string) ?? '',
            );
          },
        ),
        FFRoute(
          name: MarketplaceDeepLinks.partnerApplyRouteName,
          path: MarketplaceDeepLinks.partnerApplyPath,
          builder: (context, params) => const PipeBuyerPartnerWithUsPage(
            initialSection: PartnerPageSection.apply,
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.partnerAdminRouteName,
          path: MarketplaceDeepLinks.partnerAdminPath,
          requireAuth: true,
          builder: (context, params) => const PipeBuyerPartnerAdminPage(),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.insuranceHubRouteName,
          path: MarketplaceDeepLinks.insuranceHubPath,
          builder: (context, params) {
            final tabParam =
                params.getParam<String>('tab', ParamType.string)?.trim() ?? '';
            final initialTab = switch (tabParam) {
              'apply' || 'rates' => InsuranceHubTab.applyForRates,
              'my-apps' ||
              'carriers' =>
                InsuranceHubTab.myApplicationsAndCarriers,
              _ => InsuranceHubTab.browseProviders,
            };
            return PipeBuyerInsuranceHubPage(
              initialTab: initialTab,
              initialQuery:
                  params.getParam<String>('q', ParamType.string) ?? '',
              initialCoverageLine:
                  params.getParam<String>('line', ParamType.string) ?? '',
              initialCountryCode:
                  params.getParam<String>('country', ParamType.string) ?? '',
            );
          },
        ),
        FFRoute(
          name: MarketplaceDeepLinks.insuranceProviderApplyRouteName,
          path: MarketplaceDeepLinks.insuranceProviderApplyPath,
          builder: (context, params) =>
              const PipeBuyerInsuranceProviderApplyPage(),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.insuranceAdminRouteName,
          path: MarketplaceDeepLinks.insuranceAdminPath,
          requireAuth: true,
          builder: (context, params) => const PipeBuyerInsuranceAdminPage(),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.realEstateHubRouteName,
          path: MarketplaceDeepLinks.realEstateHubPath,
          builder: (context, params) {
            final tabParam =
                params.getParam<String>('tab', ParamType.string)?.trim() ?? '';
            return PipeBuyerRealEstateHubPage(
              initialTab: tabParam == 'apply' ? 1 : 0,
            );
          },
        ),
        FFRoute(
          name: MarketplaceDeepLinks.shopStoreRouteName,
          path: MarketplaceDeepLinks.shopStorePath,
          builder: (context, params) => PipeBuyerShopStorePage(
            initialQuery: params.getParam<String>('q', ParamType.string) ?? '',
            initialCategoryCode:
                params.getParam<String>('category', ParamType.string) ?? '',
            initialBrand:
                params.getParam<String>('brand', ParamType.string) ?? '',
            initialSourceCode:
                params.getParam<String>('source', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.shopVendorApplyRouteName,
          path: MarketplaceDeepLinks.shopVendorApplyPath,
          builder: (context, params) => PipeBuyerShopVendorApplyPage(
            initialTrack: params.getParam<String>('track', ParamType.string) ??
                'industrial_distributor',
            initialBrand:
                params.getParam<String>('brand', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.shopVendorApplyAliasRouteName,
          path: MarketplaceDeepLinks.shopVendorApplyAliasPath,
          builder: (context, params) => PipeBuyerShopVendorApplyPage(
            initialTrack: params.getParam<String>('track', ParamType.string) ??
                'industrial_distributor',
            initialBrand:
                params.getParam<String>('brand', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.shopAdminRouteName,
          path: MarketplaceDeepLinks.shopAdminPath,
          requireAuth: true,
          builder: (context, params) => PipeBuyerShopAdminPage(
            initialSection:
                params.getParam<String>('tab', ParamType.string) ?? '',
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.aboutRouteName,
          path: MarketplaceDeepLinks.aboutPath,
          builder: (context, params) => const MarketplaceAboutPage(),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.privacyRouteName,
          path: MarketplaceDeepLinks.privacyPath,
          builder: (context, params) => const MarketplacePublicInformationPage(
            kind: MarketplacePublicInformationKind.privacy,
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.termsRouteName,
          path: MarketplaceDeepLinks.termsPath,
          builder: (context, params) => const MarketplacePublicInformationPage(
            kind: MarketplacePublicInformationKind.terms,
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.supportRouteName,
          path: MarketplaceDeepLinks.supportPath,
          builder: (context, params) => const MarketplacePublicInformationPage(
            kind: MarketplacePublicInformationKind.support,
          ),
        ),
        FFRoute(
          name: MarketplaceDeepLinks.accountDeletionRouteName,
          path: MarketplaceDeepLinks.accountDeletionPath,
          builder: (context, params) => const MarketplacePublicInformationPage(
            kind: MarketplacePublicInformationKind.accountDeletion,
          ),
        ),
      ].map((r) => r.toRoute(appStateNotifier)).toList(),
    );

extension NavParamExtensions on Map<String, String?> {
  Map<String, String> get withoutNulls => Map.fromEntries(
        entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key, e.value!)),
      );
}

extension NavigationExtensions on BuildContext {
  void goNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : goNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void pushNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : pushNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void safePop() {
    // If there is only one route on the stack, navigate to the initial
    // page instead of popping.
    if (canPop()) {
      pop();
    } else {
      go('/');
    }
  }
}

extension GoRouterExtensions on GoRouter {
  AppStateNotifier get appState => AppStateNotifier.instance;
  void prepareAuthEvent([bool ignoreRedirect = false]) =>
      appState.hasRedirect() && !ignoreRedirect
          ? null
          : appState.updateNotifyOnAuthChange(false);
  bool shouldRedirect(bool ignoreRedirect) =>
      !ignoreRedirect && appState.hasRedirect();
  void clearRedirectLocation() => appState.clearRedirectLocation();
  void setRedirectLocationIfUnset(String location) =>
      appState.updateNotifyOnAuthChange(false);
}

extension _GoRouterStateExtensions on GoRouterState {
  Map<String, dynamic> get extraMap =>
      extra != null ? extra as Map<String, dynamic> : {};
  Map<String, dynamic> get allParams => <String, dynamic>{}
    ..addAll(pathParameters)
    ..addAll(uri.queryParameters)
    ..addAll(extraMap);
  TransitionInfo get transitionInfo => extraMap.containsKey(kTransitionInfoKey)
      ? extraMap[kTransitionInfoKey] as TransitionInfo
      : TransitionInfo.appDefault();
}

class FFParameters {
  FFParameters(this.state, [this.asyncParams = const {}]);

  final GoRouterState state;
  final Map<String, Future<dynamic> Function(String)> asyncParams;

  Map<String, dynamic> futureParamValues = {};

  // Parameters are empty if the params map is empty or if the only parameter
  // present is the special extra parameter reserved for the transition info.
  bool get isEmpty =>
      state.allParams.isEmpty ||
      (state.allParams.length == 1 &&
          state.extraMap.containsKey(kTransitionInfoKey));
  bool isAsyncParam(MapEntry<String, dynamic> param) =>
      asyncParams.containsKey(param.key) && param.value is String;
  bool get hasFutures => state.allParams.entries.any(isAsyncParam);
  Future<bool> completeFutures() => Future.wait(
        state.allParams.entries.where(isAsyncParam).map((param) async {
          final doc = await asyncParams[param.key]!(param.value)
              .onError((_, __) => null);
          if (doc != null) {
            futureParamValues[param.key] = doc;
            return true;
          }
          return false;
        }),
      ).onError((_, __) => [false]).then((v) => v.every((e) => e));

  dynamic getParam<T>(
    String paramName,
    ParamType type, {
    bool isList = false,
    List<String>? collectionNamePath,
    StructBuilder<T>? structBuilder,
  }) {
    if (futureParamValues.containsKey(paramName)) {
      return futureParamValues[paramName];
    }
    if (!state.allParams.containsKey(paramName)) {
      return null;
    }
    final param = state.allParams[paramName];
    // Got parameter from `extras`, so just directly return it.
    if (param is! String) {
      return param;
    }
    // Return serialized value.
    return deserializeParam<T>(
      param,
      type,
      isList,
      collectionNamePath: collectionNamePath,
      structBuilder: structBuilder,
    );
  }
}

class FFRoute {
  const FFRoute({
    required this.name,
    required this.path,
    required this.builder,
    this.requireAuth = false,
    this.asyncParams = const {},
    this.routes = const [],
  });

  final String name;
  final String path;
  final bool requireAuth;
  final Map<String, Future<dynamic> Function(String)> asyncParams;
  final Widget Function(BuildContext, FFParameters) builder;
  final List<GoRoute> routes;

  GoRoute toRoute(AppStateNotifier appStateNotifier) => GoRoute(
        name: name,
        path: path,
        redirect: (context, state) {
          if (appStateNotifier.shouldRedirect) {
            final redirectLocation = appStateNotifier.getRedirectLocation();
            appStateNotifier.clearRedirectLocation();
            return redirectLocation;
          }

          if (requireAuth && !appStateNotifier.loggedIn) {
            appStateNotifier.setRedirectLocationIfUnset(state.uri.toString());
            return '/';
          }
          return null;
        },
        pageBuilder: (context, state) {
          fixStatusBarOniOS16AndBelow(context);
          final ffParams = FFParameters(state, asyncParams);
          final page = ffParams.hasFutures
              ? FutureBuilder(
                  future: ffParams.completeFutures(),
                  builder: (context, _) => builder(context, ffParams),
                )
              : builder(context, ffParams);
          final child = page; // Web/native startup owns the loading surface.

          final transitionInfo = state.transitionInfo;
          return transitionInfo.hasTransition
              ? CustomTransitionPage(
                  key: state.pageKey,
                  name: state.name,
                  child: child,
                  transitionDuration: transitionInfo.duration,
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) =>
                          PageTransition(
                    type: transitionInfo.transitionType,
                    duration: transitionInfo.duration,
                    reverseDuration: transitionInfo.duration,
                    alignment: transitionInfo.alignment,
                    child: child,
                  ).buildTransitions(
                    context,
                    animation,
                    secondaryAnimation,
                    child,
                  ),
                )
              : MaterialPage(
                  key: state.pageKey, name: state.name, child: child);
        },
        routes: routes,
      );
}

class TransitionInfo {
  const TransitionInfo({
    required this.hasTransition,
    this.transitionType = PageTransitionType.fade,
    this.duration = const Duration(milliseconds: 300),
    this.alignment,
  });

  final bool hasTransition;
  final PageTransitionType transitionType;
  final Duration duration;
  final Alignment? alignment;

  static TransitionInfo appDefault() =>
      const TransitionInfo(hasTransition: false);
}

class RootPageContext {
  const RootPageContext(this.isRootPage, [this.errorRoute]);
  final bool isRootPage;
  final String? errorRoute;

  static bool isInactiveRootPage(BuildContext context) {
    final rootPageContext = context.read<RootPageContext?>();
    final isRootPage = rootPageContext?.isRootPage ?? false;
    final location = GoRouterState.of(context).uri.toString();
    return isRootPage &&
        location != '/' &&
        location != rootPageContext?.errorRoute;
  }

  static Widget wrap(Widget child, {String? errorRoute}) =>
      Provider.value(value: RootPageContext(true, errorRoute), child: child);
}

extension GoRouterLocationExtension on GoRouter {
  String getCurrentLocation() {
    final RouteMatch lastMatch = routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : routerDelegate.currentConfiguration;
    return matchList.uri.toString();
  }
}
