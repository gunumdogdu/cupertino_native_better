// Issue #226: `CNFoldable.start()` called before `runApp`, as in the report.
// On a cold launch on iPhone Duo (closed), the first `onStateChanged` brought
// the hinge and the reserved regions, then the reply to `start` replaced them
// with an older snapshot (no hinge, no regions), and nothing corrected it.
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue226
//
// The page lists every state the app received, with the time since `start`,
// and says whether the last one still has the hinge and the regions. Each
// state is also printed with an `ISSUE226` prefix.

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

final Stopwatch _clock = Stopwatch();
final List<String> _log = <String>[];
final ValueNotifier<int> _logVersion = ValueNotifier<int>(0);

String _describe(CNFoldableState s) {
  if (!s.isSupported) return 'unsupported';
  final hinge = s.hinge?.status.name ?? 'no hinge';
  return '$hinge, ${s.regions.length} regions';
}

void _record(String line) {
  _log.add(line);
  _logVersion.value++;
  debugPrint('ISSUE226 $line');
}

/// Call before `runApp`, as the report's repro does.
void issue226StartEarly() {
  _clock.start();
  CNFoldable.state.addListener(() {
    _record(
      '${_clock.elapsedMilliseconds} ms: ${_describe(CNFoldable.state.value)}',
    );
  });
  CNFoldable.start();
}

class Issue226FoldableColdStartTestPage extends StatelessWidget {
  const Issue226FoldableColdStartTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#226 Foldable cold start'),
      ),
      child: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: _logVersion,
          builder: (context, _, _) {
            final state = CNFoldable.state.value;
            final ok = state.hinge != null && state.regions.isNotEmpty;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Now: ${_describe(state)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ok
                      ? 'OK: the hinge and the regions are there.'
                      : 'Missing the hinge or the regions (#226 on a closed Duo).',
                  style: TextStyle(
                    fontSize: 15,
                    color: ok
                        ? CupertinoColors.systemGreen.resolveFrom(context)
                        : CupertinoColors.systemRed.resolveFrom(context),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'States received, in order:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                for (final line in _log)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(line),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
