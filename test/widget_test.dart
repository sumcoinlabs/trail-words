import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trail_words/main.dart';
import 'package:trail_words/progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('start screen opens trail stop one', (tester) async {
    SharedPreferences.setMockInitialValues({'trail.ageGateAnswered': true});
    await tester.pumpWidget(const TrailWordsApp());
    await tester.pumpAndSettle();

    expect(find.text('Trail Words'), findsOneWidget);
    await tester.tap(find.text('Walk to trail stop one'));
    await tester.pumpAndSettle();
    expect(find.text('Stop one · Trail kit'), findsOneWidget);
    expect(find.text('BOOT'), findsOneWidget);
  });

  testWidgets(
    'age gate shows a pre-checked 16+ box and continues when unchecked',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const TrailWordsApp());
      await tester.pumpAndSettle();

      expect(find.text('I am 16 or older'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Trail Words'), findsNothing);
      final box = tester.widget<CheckboxListTile>(
        find.byKey(const Key('age-16-checkbox')),
      );
      expect(box.value, isTrue);

      await tester.tap(find.byKey(const Key('age-16-checkbox')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const Key('age-16-checkbox')))
            .value,
        isFalse,
      );

      await tester.tap(find.byKey(const Key('age-continue')));
      await tester.pumpAndSettle();
      expect(find.text('Trail Words'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('trail.ageGateAnswered'), isTrue);
      expect(prefs.getBool('trail.age16OrOlder'), isFalse);
      expect(await TrailProgressStore().isSixteenOrOlder(), isFalse);
    },
  );

  testWidgets('age gate records 16 or older when the box stays checked', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TrailWordsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('age-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Trail Words'), findsOneWidget);
    expect(await TrailProgressStore().isSixteenOrOlder(), isTrue);
  });
}
