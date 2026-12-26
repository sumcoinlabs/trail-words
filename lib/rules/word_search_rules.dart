/// Straight-line word selection for a letter grid.
library;

class GridPos {
  const GridPos(this.row, this.col);

  final int row;
  final int col;

  @override
  bool operator ==(Object other) =>
      other is GridPos && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);
}

class WordPlacement {
  const WordPlacement({
    required this.word,
    required this.start,
    required this.rowStep,
    required this.colStep,
  });

  final String word;
  final GridPos start;
  final int rowStep;
  final int colStep;

  GridPos get firstLetter => start;
}

/// Level one uses a 6x6 grid and five trail-kit words written for this prototype.
const levelOneSize = 6;

const levelOneWords = <String>['BOOT', 'MAP', 'TENT', 'ROPE', 'PACK'];

const levelOneTheme = 'Trail kit';

/// Hand-placed so each listed word sits on one straight line.
const levelOneGrid = <List<String>>[
  ['P', 'B', 'O', 'O', 'T', 'M'],
  ['A', 'R', 'O', 'P', 'E', 'A'],
  ['C', 'T', 'E', 'N', 'T', 'P'],
  ['K', 'H', 'I', 'K', 'E', 'L'],
  ['S', 'U', 'N', 'D', 'R', 'Y'],
  ['W', 'A', 'V', 'E', 'F', 'G'],
];

const levelOnePlacements = <WordPlacement>[
  WordPlacement(word: 'PACK', start: GridPos(0, 0), rowStep: 1, colStep: 0),
  WordPlacement(word: 'BOOT', start: GridPos(0, 1), rowStep: 0, colStep: 1),
  WordPlacement(word: 'MAP', start: GridPos(0, 5), rowStep: 1, colStep: 0),
  WordPlacement(word: 'ROPE', start: GridPos(1, 1), rowStep: 0, colStep: 1),
  WordPlacement(word: 'TENT', start: GridPos(2, 1), rowStep: 0, colStep: 1),
];

bool inBounds(List<List<String>> grid, GridPos pos) {
  return pos.row >= 0 &&
      pos.col >= 0 &&
      pos.row < grid.length &&
      pos.col < grid.first.length;
}

/// Cells from [start] to [end] when they share a row, column, or diagonal.
List<GridPos>? straightPath(GridPos start, GridPos end) {
  final dRow = end.row - start.row;
  final dCol = end.col - start.col;
  if (dRow == 0 && dCol == 0) return [start];

  final steps = dRow.abs() > dCol.abs() ? dRow.abs() : dCol.abs();
  if (steps == 0) return [start];

  final aligned = dRow == 0 || dCol == 0 || dRow.abs() == dCol.abs();
  if (!aligned) return null;

  final rowStep = dRow == 0 ? 0 : dRow ~/ dRow.abs();
  final colStep = dCol == 0 ? 0 : dCol ~/ dCol.abs();
  return [
    for (var i = 0; i <= steps; i++)
      GridPos(start.row + rowStep * i, start.col + colStep * i),
  ];
}

String lettersAlong(List<List<String>> grid, List<GridPos> path) {
  return path.map((pos) => grid[pos.row][pos.col]).join();
}

/// A selection counts when it spells a listed word forwards or backwards.
String? matchWord(String selected, Iterable<String> words) {
  final forward = selected.toUpperCase();
  final backward = forward.split('').reversed.join();
  for (final word in words) {
    if (word == forward || word == backward) return word;
  }
  return null;
}

bool isWordWin(Set<String> found, Iterable<String> words) {
  final needed = words.toSet();
  return needed.isNotEmpty && needed.every(found.contains);
}

bool placementSpells(List<List<String>> grid, WordPlacement placement) {
  final letters = StringBuffer();
  for (var i = 0; i < placement.word.length; i++) {
    final pos = GridPos(
      placement.start.row + placement.rowStep * i,
      placement.start.col + placement.colStep * i,
    );
    if (!inBounds(grid, pos)) return false;
    letters.write(grid[pos.row][pos.col]);
  }
  return letters.toString() == placement.word;
}
