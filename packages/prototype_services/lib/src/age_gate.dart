import 'package:material_ui/material_ui.dart';

/// Ad experience chosen on the first-launch age gate.
enum AdExperience {
  /// The "I am 16 or older" box was left checked.
  standard,

  /// The "I am 16 or older" box was unchecked.
  nonPersonalized,
}

/// Standard ads when the box was left checked, non-personalized otherwise.
AdExperience adExperienceForAge(bool? sixteenOrOlder) {
  return sixteenOrOlder == false
      ? AdExperience.nonPersonalized
      : AdExperience.standard;
}

/// Shows [child] once the age gate has been answered, otherwise the gate.
///
/// [loadAnswered] reports whether the player already pressed Continue, and
/// [saveAnswer] records the checkbox state (false when it was unchecked).
class AgeGateGate extends StatefulWidget {
  const AgeGateGate({
    super.key,
    required this.loadAnswered,
    required this.saveAnswer,
    required this.child,
  });

  final Future<bool> Function() loadAnswered;
  final Future<void> Function(bool sixteenOrOlder) saveAnswer;
  final Widget child;

  @override
  State<AgeGateGate> createState() => _AgeGateGateState();
}

class _AgeGateGateState extends State<AgeGateGate> {
  bool? _answered;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final answered = await widget.loadAnswered();
    if (mounted) setState(() => _answered = answered);
  }

  Future<void> _continue(bool sixteenOrOlder) async {
    await widget.saveAnswer(sixteenOrOlder);
    if (mounted) setState(() => _answered = true);
  }

  @override
  Widget build(BuildContext context) {
    final answered = _answered;
    if (answered == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    if (!answered) {
      return AgeGateScreen(onContinue: _continue);
    }
    return widget.child;
  }
}

/// First-launch screen with one pre-checked "I am 16 or older" box and one
/// Continue button. The player can uncheck the box and still continue.
class AgeGateScreen extends StatefulWidget {
  const AgeGateScreen({super.key, required this.onContinue});

  final Future<void> Function(bool sixteenOrOlder) onContinue;

  @override
  State<AgeGateScreen> createState() => _AgeGateScreenState();
}

class _AgeGateScreenState extends State<AgeGateScreen> {
  bool _sixteenOrOlder = true;
  bool _saving = false;

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.onContinue(_sixteenOrOlder);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Welcome',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Please confirm your age to continue. This is stored only on this device.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    key: const Key('age-16-checkbox'),
                    value: _sixteenOrOlder,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('I am 16 or older'),
                    onChanged: _saving
                        ? null
                        : (value) =>
                              setState(() => _sixteenOrOlder = value ?? false),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('age-continue'),
                    onPressed: _saving ? null : _submit,
                    child: const Text('Continue'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
