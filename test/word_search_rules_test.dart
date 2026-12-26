import 'package:flutter_test/flutter_test.dart';
import 'package:trail_words/rules/word_search_rules.dart';

void main() {
  test('level one grid is 6x6 and holds every listed word', () {
    expect(levelOneGrid, hasLength(levelOneSize));
    for (final row in levelOneGrid) {
      expect(row, hasLength(levelOneSize));
    }
    expect(levelOneWords, hasLength(5));
    for (final placement in levelOnePlacements) {
      expect(placementSpells(levelOneGrid, placement), isTrue);
    }
  });

  test('horizontal, vertical, and diagonal paths are accepted', () {
    expect(
      straightPath(const GridPos(0, 1), const GridPos(0, 4)),
      [
        const GridPos(0, 1),
        const GridPos(0, 2),
        const GridPos(0, 3),
        const GridPos(0, 4),
      ],
    );
    expect(
      straightPath(const GridPos(0, 0), const GridPos(3, 0))!.map(
        (pos) => levelOneGrid[pos.row][pos.col],
      ).join(),
      'PACK',
    );
    expect(
      straightPath(const GridPos(0, 0), const GridPos(2, 2)),
      [const GridPos(0, 0), const GridPos(1, 1), const GridPos(2, 2)],
    );
  });

  test('a bent selection is rejected', () {
    expect(straightPath(const GridPos(0, 0), const GridPos(1, 2)), isNull);
  });

  test('selection matches a listed word forwards or backwards', () {
    final path = straightPath(const GridPos(0, 4), const GridPos(0, 1))!;
    final letters = lettersAlong(levelOneGrid, path);
    expect(letters, 'TOOB');
    expect(matchWord(letters, levelOneWords), 'BOOT');
    expect(matchWord('BOOT', levelOneWords), 'BOOT');
    expect(matchWord('HIKE', levelOneWords), isNull);
  });

  test('win only when all five words are found', () {
    expect(isWordWin({'BOOT', 'MAP', 'TENT', 'ROPE'}, levelOneWords), isFalse);
    expect(
      isWordWin({'BOOT', 'MAP', 'TENT', 'ROPE', 'PACK'}, levelOneWords),
      isTrue,
    );
  });
}
