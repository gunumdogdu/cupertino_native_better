import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

/// Issue #147 reproduction: changing a `CNPopupMenuButton`'s `buttonLabel`
/// recreates the native button, so it blinks out and its row jumps.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/147
/// Reported by @Ashhad08.
///
/// ### The claim
///
/// The platform view's key holds `buttonLabel` and every item label, so a
/// new label disposes of the native button and creates another, although
/// `setButtonTitle` and `setItems` can update it in place. For a frame the
/// button is gone and the row lays out without it ("Save" jumps right), and
/// the new button then goes through three widths.
///
/// ### How this screen proves it
///
/// The reporter's results header: "1,234 results", "Save", and a sort
/// button showing the chosen sort. The sort changes every 1.5 s (AUTO) or
/// from the menu. The line under it lists every x position "Save" takes,
/// frame by frame.
///
///  * **Bug:** on each change "Save" jumps to the right edge (the button is
///    gone for a frame) and back, through intermediate widths.
///  * **Fixed:** "Save" moves once per change, by the width difference
///    between the old and the new label.
///
/// ### Follow-up (2.5.1)
///
/// The reporter then found one frame per change where the new label is
/// laid out at the old width, so "Price (high)" wraps onto two lines, and
/// on a fresh mount one frame at the 80 pt fallback width ("New / est").
/// "Remount" swaps the row for a placeholder and back (AUTO does it three
/// times after the label changes, printing `CNB_SHOT 147-remount<n>`).
/// Record the screen and step through the frames around each change:
///
///  * **Bug:** one frame with the label on two lines, at a change and at a
///    remount.
///  * **Fixed:** the label is on one line in every frame.
class Issue147PopupLabelChangeTestPage extends StatefulWidget {
  const Issue147PopupLabelChangeTestPage({super.key, this.autoCycle = false});

  /// Changes the sort every 1.5 s and prints `CNB_SHOT <step>` and the
  /// positions "Save" took.
  final bool autoCycle;

  @override
  State<Issue147PopupLabelChangeTestPage> createState() =>
      _Issue147PopupLabelChangeTestPageState();
}

const _sorts = [
  'Newest',
  'Oldest',
  'Price (high)',
  'Price (low)',
  'Name',
  'Recently viewed',
];

class _Issue147PopupLabelChangeTestPageState
    extends State<Issue147PopupLabelChangeTestPage> {
  final GlobalKey _saveKey = GlobalKey();
  int _selected = 0;
  bool _rowShown = true;
  double? _saveX;
  final List<String> _positions = <String>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(_track);
    if (widget.autoCycle) _run();
  }

  /// Records every distinct x position of "Save", frame by frame.
  void _track(Duration _) {
    if (!mounted) return;
    final box = _saveKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final x = box.localToGlobal(Offset.zero).dx;
      if (x != _saveX) {
        _saveX = x;
        _positions.add(x.toStringAsFixed(0));
        if (_positions.length > 40) _positions.removeAt(0);
        setState(() {});
      }
    }
    WidgetsBinding.instance.addPostFrameCallback(_track);
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 4));
    for (var i = 1; i <= 4; i++) {
      if (!mounted) return;
      setState(() => _selected = i % 5);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
    debugPrint('CNB_147 save x positions: ${_positions.join(' ')}');
    debugPrint('CNB_SHOT 147-done');
    for (var i = 1; i <= 3; i++) {
      if (!mounted) return;
      setState(() => _rowShown = false);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      setState(() {
        _rowShown = true;
        // The last remount comes back with a label not measured before.
        if (i == 3) _selected = 5;
      });
      debugPrint('CNB_SHOT 147-remount$i');
      await Future<void>.delayed(const Duration(milliseconds: 1400));
    }
    debugPrint('CNB_147 save x positions: ${_positions.join(' ')}');
    debugPrint('CNB_SHOT 147-remount-done');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#147: Popup label change'),
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            if (!_rowShown)
              const SizedBox(
                height: 56,
                child: Center(child: CupertinoActivityIndicator()),
              )
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '1,234 results',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    Text(
                      'Save',
                      key: _saveKey,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CupertinoColors.systemIndigo,
                      ),
                    ),
                    const SizedBox(width: 16),
                    CNPopupMenuButton(
                      buttonLabel: _sorts[_selected],
                      buttonCustomIcon: CupertinoIcons.arrow_up_arrow_down,
                      buttonCustomIconColor: CupertinoColors.systemIndigo,
                      imagePadding: 4,
                      labelFontSize: 16,
                      labelFontWeight: FontWeight.w700,
                      labelColor: CupertinoColors.systemIndigo,
                      height: 24,
                      shrinkWrap: true,
                      buttonStyle: CNButtonStyle.plain,
                      keepsSourceVisible: true,
                      autoHideOnModal: false,
                      items: [
                        for (var i = 0; i < _sorts.length; i++)
                          CNPopupMenuItem(
                            label: _sorts[i],
                            checked: i == _selected,
                          ),
                      ],
                      onSelected: (i) => setState(() => _selected = i),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () async {
                  setState(() => _rowShown = false);
                  await Future<void>.delayed(const Duration(milliseconds: 600));
                  if (mounted) setState(() => _rowShown = true);
                },
                child: const Text('Remount the row'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '"Save" x: ${_positions.join(' ')}',
                style: const TextStyle(fontFamily: 'Menlo', fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Bug: "Save" jumps right and back on every change (the '
                'button is recreated). Fixed: it moves once, by the width '
                'difference of the labels.',
                style: TextStyle(fontSize: 14, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
