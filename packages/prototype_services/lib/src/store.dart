import 'package:material_ui/material_ui.dart';

import 'labels.dart';

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.title,
    required this.priceLabel,
  });

  final String id;
  final String title;
  final String priceLabel;
}

/// In-app purchase hook. A real store plugin can implement this later.
abstract class StoreGateway {
  /// Returns true when the simulated purchase completes.
  Future<bool> buy(BuildContext context, StoreProduct product);
}

class SimulatedStore implements StoreGateway {
  const SimulatedStore();

  @override
  Future<bool> buy(BuildContext context, StoreProduct product) async {
    final bought = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text(PrototypeLabels.testPurchase),
          content: Text(
            '${product.title}\n${product.priceLabel}\n\n'
            'This is a simulated checkout. No account is used and nothing is charged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel test purchase'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm test purchase'),
            ),
          ],
        );
      },
    );
    return bought ?? false;
  }
}
