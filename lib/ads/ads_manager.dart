import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/app_config.dart';
import '../theme.dart';

/// Central place for every ad in the app.
///
/// Ad unit IDs come from .env in live mode. Test mode always uses Google's public TEST IDs.
///
/// Pages only call the static methods here, for example:
///   AdsManager.showInterstitial(onClosed: ...)
///   AdsManager.showRewarded(onRewarded: ...)
///   const BannerAdView()
///   const NativeAdView()
class AdsManager {
  AdsManager._();

  // Ad unit IDs: live IDs from .env when ENVIRONMENT=live, otherwise Google's test IDs.
  static String get _appOpenId =>
      AppConfig.adId('ADMOB_APP_OPEN_ID', 'ca-app-pub-3940256099942544/9257395921');
  static String get _bannerId =>
      AppConfig.adId('ADMOB_BANNER_ID', 'ca-app-pub-3940256099942544/6300978111');
  static String get _interstitialId =>
      AppConfig.adId('ADMOB_INTERSTITIAL_ID', 'ca-app-pub-3940256099942544/1033173712');
  static String get _rewardedId =>
      AppConfig.adId('ADMOB_REWARDED_ID', 'ca-app-pub-3940256099942544/5224354917');
  static String get _nativeId =>
      AppConfig.adId('ADMOB_NATIVE_ID', 'ca-app-pub-3940256099942544/2247696110');

  /// Show a native ad after every N sections inside a chapter.
  static const int nativeAdEvery = 4;

  static AppOpenAd? _appOpen;
  static InterstitialAd? _interstitial;
  static RewardedAd? _rewarded;

  static bool _appOpenShowing = false;
  static bool _fullscreenShowing = false; // interstitial or rewarded on screen

  // After an interstitial or rewarded ad closes, the app resumes. Ignore app-open
  // ads for a short time after that, so they don't pop up when a chapter opens.
  static DateTime? _suppressAppOpenUntil;

  static void _markFullscreenClosed() {
    _fullscreenShowing = false;
    _suppressAppOpenUntil = DateTime.now().add(const Duration(seconds: 30));
  }

  /// Call once before runApp.
  static Future<void> init() async {
    await MobileAds.instance.initialize();
    loadInterstitial();
    loadRewarded();
  }

  // ---------------------------------------------------------------------------
  // 1. App open ad: shown on launch and when the app comes back to the foreground.
  // ---------------------------------------------------------------------------

  static void loadAppOpen({bool showWhenLoaded = false}) {
    AppOpenAd.load(
      adUnitId: _appOpenId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          if (showWhenLoaded) showAppOpenIfAvailable();
        },
        onAdFailedToLoad: (_) => _appOpen = null,
      ),
    );
  }

  static void showAppOpenIfAvailable() {
    final ad = _appOpen;
    final suppressed = _suppressAppOpenUntil != null &&
        DateTime.now().isBefore(_suppressAppOpenUntil!);
    if (suppressed) return;
    if (ad == null || _appOpenShowing || _fullscreenShowing) {
      if (ad == null) loadAppOpen();
      return;
    }
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => _appOpenShowing = true,
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _appOpen = null;
        _appOpenShowing = false;
        loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _appOpen = null;
        _appOpenShowing = false;
        loadAppOpen();
      },
    );
    _appOpen = null;
    ad.show();
  }

  // ---------------------------------------------------------------------------
  // 5. Interstitial: full-screen, shown when a chapter is opened.
  // ---------------------------------------------------------------------------

  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: _interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  /// Shows the interstitial if one is ready. [onClosed] always runs exactly once,
  /// so the caller can continue to the next screen either way.
  static void showInterstitial({required VoidCallback onClosed, VoidCallback? onShown}) {
    final ad = _interstitial;
    if (ad == null) {
      loadInterstitial();
      onClosed();
      return;
    }
    _interstitial = null;
    _fullscreenShowing = true;
    var closed = false;
    void finish() {
      if (closed) return;
      closed = true;
      _markFullscreenClosed();
      onClosed();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitial();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        loadInterstitial();
        finish();
      },
    );
    onShown?.call();
    ad.show();
  }

  /// Interstitial before a chapter opens. Each chapter shows it at most once every
  /// [chapterAdCooldown], so tapping the same chapter card again within 5 minutes
  /// opens it directly. Stored in memory, so it resets when the app restarts.
  static const chapterAdCooldown = Duration(minutes: 5);
  static final Map<String, DateTime> _chapterAdShownAt = {};

  static void showChapterInterstitial(String chapterId, {required VoidCallback onClosed}) {
    final last = _chapterAdShownAt[chapterId];
    if (last != null && DateTime.now().difference(last) < chapterAdCooldown) {
      onClosed();
      return;
    }
    showInterstitial(
      onClosed: onClosed,
      onShown: () => _chapterAdShownAt[chapterId] = DateTime.now(),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Rewarded: the user watches it to get a hint in the chapter quiz.
  // ---------------------------------------------------------------------------

  static void loadRewarded() {
    RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (_) => _rewarded = null,
      ),
    );
  }

  /// Whether a rewarded ad is ready right now.
  static bool get rewardedReady => _rewarded != null;

  /// Shows the rewarded ad. [onRewarded] runs only if the user watched it to the end.
  /// [onUnavailable] runs if no ad is ready or it fails to show.
  static void showRewarded({
    required VoidCallback onRewarded,
    required VoidCallback onUnavailable,
  }) {
    final ad = _rewarded;
    if (ad == null) {
      loadRewarded();
      onUnavailable();
      return;
    }
    _rewarded = null;
    _fullscreenShowing = true;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewarded();
        _markFullscreenClosed();
        if (earned) onRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        loadRewarded();
        _markFullscreenClosed();
        onUnavailable();
      },
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
  }
}

// ---------------------------------------------------------------------------
// 2. Banner: fixed at the bottom of every screen (placed in MaterialApp builder).
// ---------------------------------------------------------------------------

class BannerAdView extends StatefulWidget {
  const BannerAdView({super.key});

  @override
  State<BannerAdView> createState() => _BannerAdViewState();
}

class _BannerAdViewState extends State<BannerAdView> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ad = BannerAd(
      adUnitId: AdsManager._bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _loaded = true),
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          setState(() => _loaded = false);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return Container(
      color: Colors.white,
      width: double.infinity,
      alignment: Alignment.center,
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Native: a card that sits between chapter sections.
// ---------------------------------------------------------------------------

class NativeAdView extends StatefulWidget {
  const NativeAdView({super.key});

  @override
  State<NativeAdView> createState() => _NativeAdViewState();
}

class _NativeAdViewState extends State<NativeAdView> {
  NativeAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ad = NativeAd(
      adUnitId: AdsManager._nativeId,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: Colors.white,
        cornerRadius: 16,
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.ink,
          size: 15,
          style: NativeTemplateFontStyle.bold,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.muted,
          size: 12,
        ),
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: AppColors.primary,
          size: 14,
          style: NativeTemplateFontStyle.bold,
        ),
      ),
      listener: NativeAdListener(
        onAdLoaded: (_) => setState(() => _loaded = true),
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          setState(() => _loaded = false);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: AdWidget(ad: _ad!),
    );
  }
}
