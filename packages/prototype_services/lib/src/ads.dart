import 'package:material_ui/material_ui.dart';

import 'labels.dart';

/// Rewarded and interstitial placements.
///
/// A real mediation SDK can implement this later. The prototype uses
/// [SimulatedAds], which only shows a labeled dialog.
abstract class AdGateway {
  /// Returns true when the player earned the reward.
  Future<bool> showRewarded(
    BuildContext context, {
    required String placement,
    required String rewardLabel,
  });

  /// Full-screen break. Callers must not invoke this at launch or during level one.
  Future<void> showInterstitial(
    BuildContext context, {
    required String placement,
  });
}

/// Level-one and launch guard around the interstitial slot.
class InterstitialSlot {
  InterstitialSlot(this._ads);

  final AdGateway _ads;

  /// The slot exists, but level one and app launch never present it.
  Future<void> showAfterLevel(
    BuildContext context, {
    required int completedLevel,
  }) async {
    if (completedLevel <= 1) {
      return;
    }
    await _ads.showInterstitial(
      context,
      placement: 'after_level_$completedLevel',
    );
  }
}

class SimulatedAds implements AdGateway {
  const SimulatedAds();

  @override
  Future<bool> showRewarded(
    BuildContext context, {
    required String placement,
    required String rewardLabel,
  }) async {
    final earned = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text(PrototypeLabels.testAd),
          content: Text(
            'Simulated rewarded ad for "$placement".\n\n'
            'Watching grants: $rewardLabel.\n\n'
            'No ad network is contacted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Close test ad'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Finish test ad'),
            ),
          ],
        );
      },
    );
    return earned ?? false;
  }

  @override
  Future<void> showInterstitial(
    BuildContext context, {
    required String placement,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(PrototypeLabels.testAd),
          content: Text(
            'Simulated interstitial for "$placement".\n\n'
            'No ad network is contacted.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close test ad'),
            ),
          ],
        );
      },
    );
  }
}
