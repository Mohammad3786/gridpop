import 'package:flutter_test/flutter_test.dart';
import 'package:gridpop/services/ads_service.dart';
import 'package:gridpop/services/purchases_service.dart';
import 'package:gridpop/services/storage_service.dart';

void main() {
  group('Ads fairness policy', () {
    test(
      'no interstitial in first 3 runs, max 1 every 3 minutes after',
      () async {
        var now = DateTime.utc(2026, 12, 30, 12, 0, 0);
        final ads = FairOfflineAdsService(clock: () => now);

        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 0, adsRemoved: false),
          AdOutcome.skippedByPolicy,
        );
        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 1, adsRemoved: false),
          AdOutcome.skippedByPolicy,
        );
        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 2, adsRemoved: false),
          AdOutcome.skippedByPolicy,
        );

        // 3rd+ run allows interstitial
        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 3, adsRemoved: false),
          AdOutcome.completed,
        );

        // Immediately after: blocked by 3-minute cooldown
        now = now.add(const Duration(minutes: 2, seconds: 30));
        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 4, adsRemoved: false),
          AdOutcome.skippedByPolicy,
        );

        // After 3 minutes: allowed again
        now = now.add(const Duration(seconds: 31));
        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 5, adsRemoved: false),
          AdOutcome.completed,
        );
      },
    );

    test(
      'remove ads disables interstitials and skips rewarded ad for revive',
      () async {
        final ads = FairOfflineAdsService();
        expect(
          await ads.maybeShowInterstitial(gamesPlayed: 10, adsRemoved: true),
          AdOutcome.skippedAdsRemoved,
        );
        expect(
          await ads.showRewardedRevive(adsRemoved: true),
          AdOutcome.skippedAdsRemoved,
        );
      },
    );
  });

  group('Purchases & restore persistence', () {
    test(
      'restorePurchases recovers remove_ads from persisted receipt',
      () async {
        final storage = InMemoryStorageService();
        await storage.init();
        final purchases = OfflinePurchasesService(storage);

        expect(await purchases.restorePurchases(), isFalse);
        expect(await purchases.purchaseRemoveAds(), isTrue);
        expect(await purchases.restorePurchases(), isTrue);
      },
    );
  });
}
