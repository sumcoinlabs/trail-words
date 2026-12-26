import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prototype_services/prototype_services.dart';

import 'progress_store.dart';
import 'rules/word_search_rules.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(const TrailWordsApp());
}

class TrailWordsApp extends StatelessWidget {
  const TrailWordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trail Words',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3D5C4A)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFE7D7B8),
      ),
      home: AgeGateGate(
        loadAnswered: () => TrailProgressStore().hasAnsweredAgeGate(),
        saveAnswer: (sixteenOrOlder) =>
            TrailProgressStore().saveAgeAnswer(sixteenOrOlder: sixteenOrOlder),
        child: const TrailStartScreen(),
      ),
    );
  }
}

class TrailStartScreen extends StatefulWidget {
  const TrailStartScreen({super.key});

  @override
  State<TrailStartScreen> createState() => _TrailStartScreenState();
}

class _TrailStartScreenState extends State<TrailStartScreen> {
  final _store = TrailProgressStore();
  TrailProgress? _progress;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final progress = await _store.load();
    if (mounted) setState(() => _progress = progress);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return Scaffold(
      body: TrailMapBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Trail Words',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF24382C),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Each stop on the hiking map hides a short word list. Drag across letters in a straight line.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.35),
                ),
                const Spacer(),
                if (progress?.completed == true)
                  const Text(
                    'Trail stop one is marked complete.',
                    textAlign: TextAlign.center,
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Optional 3-minute timer'),
                  value: progress?.timerEnabled ?? false,
                  onChanged: progress == null
                      ? null
                      : (value) async {
                          await _store.setTimerEnabled(value);
                          await _reload();
                        },
                ),
                FilledButton(
                  onPressed: progress == null
                      ? null
                      : () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  TrailPlayScreen(progress: progress),
                            ),
                          );
                          await _reload();
                        },
                  child: const Text('Walk to trail stop one'),
                ),
                const SizedBox(height: 12),
                const Text(
                  PrototypeLabels.simulationNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TrailPlayScreen extends StatefulWidget {
  const TrailPlayScreen({super.key, required this.progress});

  final TrailProgress progress;

  @override
  State<TrailPlayScreen> createState() => _TrailPlayScreenState();
}

class _TrailPlayScreenState extends State<TrailPlayScreen> {
  final _store = TrailProgressStore();
  final _ads = const SimulatedAds();
  final _shop = const SimulatedStore();
  late Set<String> _found;
  late int _hints;
  late bool _adsRemoved;
  late bool _timerOn;
  int _secondsLeft = 180;
  Timer? _timer;
  GridPos? _dragStart;
  GridPos? _dragEnd;
  GridPos? _revealed;
  String _note =
      'Drag across a word. Lines can run sideways, up, down, or diagonally.';
  bool _timeUp = false;

  @override
  void initState() {
    super.initState();
    _found = {...widget.progress.found};
    _hints = widget.progress.hints;
    _adsRemoved = widget.progress.adsRemoved;
    _timerOn = widget.progress.timerEnabled;
    if (_timerOn) _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _timeUp) return;
      if (_secondsLeft <= 1) {
        setState(() {
          _secondsLeft = 0;
          _timeUp = true;
        });
        _timer?.cancel();
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  List<GridPos> get _selection {
    final start = _dragStart;
    final end = _dragEnd;
    if (start == null || end == null) return const [];
    return straightPath(start, end) ?? [start];
  }

  GridPos? _cellAt(Offset local, Size size) {
    final cell = size.width / levelOneSize;
    final col = (local.dx / cell).floor();
    final row = (local.dy / cell).floor();
    final pos = GridPos(row, col);
    if (!inBounds(levelOneGrid, pos)) return null;
    return pos;
  }

  Future<void> _finishSelection() async {
    final path = _selection;
    setState(() {
      _dragStart = null;
      _dragEnd = null;
    });
    if (path.length < 2) return;
    final letters = lettersAlong(levelOneGrid, path);
    final word = matchWord(letters, levelOneWords);
    if (word == null || _found.contains(word)) {
      setState(() => _note = 'That line is not a new trail word.');
      return;
    }
    setState(() {
      _found.add(word);
      _revealed = null;
      _note = 'Found $word.';
    });
    await _store.saveFound(_found);
    if (isWordWin(_found, levelOneWords) && mounted) {
      _timer?.cancel();
      await _store.markCompleted();
      if (!mounted) return;
      // Interstitial slot exists, and level one never presents it.
      await InterstitialSlot(_ads).showAfterLevel(context, completedLevel: 1);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const TrailWinScreen()),
      );
    }
  }

  Future<void> _revealFirstLetter() async {
    WordPlacement? target;
    for (final placement in levelOnePlacements) {
      if (!_found.contains(placement.word)) {
        target = placement;
        break;
      }
    }
    if (target == null) return;
    setState(() {
      _revealed = target!.firstLetter;
      _note = 'The first letter of ${target.word} is marked.';
    });
  }

  Future<void> _useHint() async {
    if (_hints > 0) {
      setState(() => _hints -= 1);
      await _store.setHints(_hints);
      await _revealFirstLetter();
      return;
    }
    if (_adsRemoved) {
      await _revealFirstLetter();
      return;
    }
    final earned = await _ads.showRewarded(
      context,
      placement: 'trail_first_letter',
      rewardLabel: 'the first letter of one word',
    );
    if (earned && mounted) await _revealFirstLetter();
  }

  Future<void> _buy(StoreProduct product) async {
    final bought = await _shop.buy(context, product);
    if (!bought || !mounted) return;
    if (product.id == 'hint_pack') {
      setState(() => _hints += 3);
      await _store.setHints(_hints);
    } else if (product.id == 'remove_ads') {
      setState(() => _adsRemoved = true);
      await _store.setAdsRemoved(true);
    }
  }

  Future<void> _extraTime() async {
    final earned = await _ads.showRewarded(
      context,
      placement: 'trail_extra_time',
      rewardLabel: '60 more seconds',
    );
    if (!earned || !mounted) return;
    setState(() {
      _secondsLeft = 60;
      _timeUp = false;
    });
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selection.toSet();
    return Scaffold(
      body: TrailMapBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Expanded(
                      child: Text(
                        'Stop one · Trail kit',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_timerOn)
                      Text(_formatTime(_secondsLeft))
                    else
                      const Text('No timer'),
                  ],
                ),
                Text(_note, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final size = Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          );
                          return Semantics(
                            label: 'Letter grid',
                            child: GestureDetector(
                              onPanStart: (details) {
                                final cell = _cellAt(
                                  details.localPosition,
                                  size,
                                );
                                setState(() {
                                  _dragStart = cell;
                                  _dragEnd = cell;
                                });
                              },
                              onPanUpdate: (details) {
                                final cell = _cellAt(
                                  details.localPosition,
                                  size,
                                );
                                if (cell == null) return;
                                setState(() => _dragEnd = cell);
                              },
                              onPanEnd: (_) => _finishSelection(),
                              child: CustomPaint(
                                painter: _LetterGridPainter(
                                  selected: selected,
                                  found: _found,
                                  revealed: _revealed,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final word in levelOneWords)
                      Chip(
                        label: Text(
                          word,
                          style: TextStyle(
                            decoration: _found.contains(word)
                                ? TextDecoration.lineThrough
                                : null,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        backgroundColor: _found.contains(word)
                            ? const Color(0xFFD7C4A3)
                            : const Color(0xFFF4E6CC),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: _useHint,
                      child: Text(
                        _hints > 0
                            ? 'Reveal first letter ($_hints)'
                            : _adsRemoved
                            ? 'Reveal first letter'
                            : 'Test ad: reveal first letter',
                      ),
                    ),
                    if (!_adsRemoved) ...[
                      FilledButton(
                        onPressed: () => _buy(
                          const StoreProduct(
                            id: 'hint_pack',
                            title: 'Hint pack',
                            priceLabel: '\$1.99',
                          ),
                        ),
                        child: const Text('Test purchase: \$1.99 hint pack'),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _buy(
                          const StoreProduct(
                            id: 'remove_ads',
                            title: 'Remove Ads',
                            priceLabel: '\$1.99',
                          ),
                        ),
                        child: const Text('Test purchase: Remove Ads'),
                      ),
                    ],
                  ],
                ),
                if (_timeUp)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      children: [
                        const Text('The trail timer reached zero.'),
                        FilledButton(
                          onPressed: _extraTime,
                          child: const Text('Test ad: 60 more seconds'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _timerOn = false;
                              _timeUp = false;
                            });
                          },
                          child: const Text('Keep walking without the timer'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(1, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class TrailWinScreen extends StatelessWidget {
  const TrailWinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TrailMapBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Text(
                  'Trail stop one is clear',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                const Text(
                  'All five trail-kit words are marked on the map.',
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () async {
                    final store = TrailProgressStore();
                    await store.clearFound();
                    final progress = await store.load();
                    if (!context.mounted) return;
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => TrailPlayScreen(
                          progress: TrailProgress(
                            completed: progress.completed,
                            found: {},
                            hints: progress.hints,
                            adsRemoved: progress.adsRemoved,
                            timerEnabled: progress.timerEnabled,
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Replay level one'),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                  child: const Text('Back to start'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TrailMapBackdrop extends StatelessWidget {
  const TrailMapBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _MapPainter(), child: child);
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE7D7B8),
    );
    final contour = Paint()
      ..color = const Color(0x338A6A43)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var i = 0; i < 6; i++) {
      final path = Path()
        ..moveTo(0, size.height * (0.12 + i * 0.14))
        ..quadraticBezierTo(
          size.width * 0.4,
          size.height * (0.04 + i * 0.14),
          size.width,
          size.height * (0.16 + i * 0.13),
        );
      canvas.drawPath(path, contour);
    }
    final trail = Paint()
      ..color = const Color(0xFF8C4A32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final route = Path()
      ..moveTo(size.width * 0.12, size.height * 0.9)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.7,
        size.width * 0.55,
        size.height * 0.62,
      )
      ..quadraticBezierTo(
        size.width * 0.8,
        size.height * 0.52,
        size.width * 0.72,
        size.height * 0.28,
      );
    canvas.drawPath(route, trail);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LetterGridPainter extends CustomPainter {
  _LetterGridPainter({
    required this.selected,
    required this.found,
    required this.revealed,
  });

  final Set<GridPos> selected;
  final Set<String> found;
  final GridPos? revealed;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / levelOneSize;
    final board = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFFF6EBD6));
    canvas.drawRRect(
      board,
      Paint()
        ..color = const Color(0xFF6B4F35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final foundCells = <GridPos>{};
    for (final placement in levelOnePlacements) {
      if (!found.contains(placement.word)) continue;
      for (var i = 0; i < placement.word.length; i++) {
        foundCells.add(
          GridPos(
            placement.start.row + placement.rowStep * i,
            placement.start.col + placement.colStep * i,
          ),
        );
      }
    }

    for (var row = 0; row < levelOneSize; row++) {
      for (var col = 0; col < levelOneSize; col++) {
        final pos = GridPos(row, col);
        final rect = Rect.fromLTWH(
          col * cell,
          row * cell,
          cell,
          cell,
        ).deflate(3);
        Color fill = const Color(0x00FFFFFF);
        if (foundCells.contains(pos)) fill = const Color(0xFFD9C3A0);
        if (selected.contains(pos)) fill = const Color(0xFFC9845A);
        if (revealed == pos) fill = const Color(0xFFE2B15A);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          Paint()..color = fill,
        );

        final letter = levelOneGrid[row][col];
        final painter = TextPainter(
          text: TextSpan(
            text: letter,
            style: TextStyle(
              color: const Color(0xFF2C241C),
              fontSize: cell * 0.42,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(
          canvas,
          Offset(
            col * cell + (cell - painter.width) / 2,
            row * cell + (cell - painter.height) / 2,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LetterGridPainter oldDelegate) => true;
}
