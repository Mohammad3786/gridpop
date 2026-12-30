/// Result of showing a rewarded or interstitial ad.
enum AdOutcome { completed, skippedByPolicy, skippedAdsRemoved, dismissed }

/// Ads abstraction ready for Google AdMob drop-in.
///
/// Enforces PRD section 2.5 monetization and fairness policy:
/// - No interstitials in the first 3 runs (`gamesPlayed < 3`).
/// - At most one interstitial every 3 minutes.
/// - Rewarded ads are strictly opt-in; never interrupt a move.
/// - Remove ads disables banners/interstitials and makes revive instant.
abstract interface class AdsService {
  Future<AdOutcome> maybeShowInterstitial({
    required int gamesPlayed,
    required bool adsRemoved,
  });

  Future<AdOutcome> showRewardedRevive({required bool adsRemoved});

  DateTime? get lastInterstitialAt;
}

/// Offline simulation implementation obeying exact fairness cooldown rules.
class FairOfflineAdsService implements AdsService {
  FairOfflineAdsService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const int minRunsBeforeInterstitial = 3;
  static const Duration interstitialCooldown = Duration(minutes: 3);

  final DateTime Function() _clock;
  DateTime? _lastInterstitialAt;

  @override
  DateTime? get lastInterstitialAt => _lastInterstitialAt;

  @override
  Future<AdOutcome> maybeShowInterstitial({
    required int gamesPlayed,
    required bool adsRemoved,
  }) async {
    if (adsRemoved) return AdOutcome.skippedAdsRemoved;
    if (gamesPlayed < minRunsBeforeInterstitial) {
      return AdOutcome.skippedByPolicy;
    }

    final now = _clock();
    final last = _lastInterstitialAt;
    if (last != null && now.difference(last) < interstitialCooldown) {
      return AdOutcome.skippedByPolicy;
    }

    _lastInterstitialAt = now;
    // Offline build has no live ad SDK; simulate instant polite transition.
    return AdOutcome.completed;
  }

  @override
  Future<AdOutcome> showRewardedRevive({required bool adsRemoved}) async {
    if (adsRemoved) return AdOutcome.skippedAdsRemoved;
    // Brief non-blocking placeholder delay so player perceives the optional revive flow.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return AdOutcome.completed;
  }
}
