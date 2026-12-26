import 'package:flutter_test/flutter_test.dart';
import 'package:prototype_services/prototype_services.dart';

void main() {
  test('prototype labels stay explicit', () {
    expect(PrototypeLabels.testAd, 'Test ad');
    expect(PrototypeLabels.testPurchase, 'Test purchase');
  });
}
