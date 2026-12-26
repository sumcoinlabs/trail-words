import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trail_words/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('start screen opens trail stop one', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TrailWordsApp());
    await tester.pumpAndSettle();

    expect(find.text('Trail Words'), findsOneWidget);
    await tester.tap(find.text('Walk to trail stop one'));
    await tester.pumpAndSettle();
    expect(find.text('Stop one · Trail kit'), findsOneWidget);
    expect(find.text('BOOT'), findsOneWidget);
  });
}
