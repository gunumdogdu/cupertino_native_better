import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as ui;
import 'package:flutter/cupertino.dart';

/// Issue #211: an app built on `package:cupertino_ui` (Flutter 3.47+) sets
/// its theme through cupertino_ui's own `CupertinoTheme`, a different type
/// from Flutter's. The CN widgets read only Flutter's, so they stayed light
/// with system blue.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/pull/211
/// Reported by @EssamGT.
///
/// ### How this screen proves it
///
/// The card below gets a dark theme with a red tint, or a light one with a
/// green tint, set through Flutter's `CupertinoTheme` or through
/// cupertino_ui's. Switch **Theme from** between the two:
///
///  * the native button, switch, slider, segmented control and progress
///    bar look the same either way: dark with red, or light with green;
///  * the line at the bottom shows what `ThemeHelper` reads;
///  * long-pressing **Long-press me** opens its menu. It used to throw
///    "No MaterialLocalizations found" in any `CupertinoApp`.
///
/// Below Flutter 3.44, cupertino_ui is a re-export of Flutter's library, so
/// both choices are the same theme.
class Issue211CupertinoUiThemeTestPage extends StatefulWidget {
  const Issue211CupertinoUiThemeTestPage({super.key});

  @override
  State<Issue211CupertinoUiThemeTestPage> createState() =>
      _Issue211CupertinoUiThemeTestPageState();
}

enum _Source { flutter, cupertinoUi }

class _Issue211CupertinoUiThemeTestPageState
    extends State<Issue211CupertinoUiThemeTestPage> {
  _Source _source = _Source.cupertinoUi;
  bool _dark = true;
  bool _switch = true;
  double _slider = 0.6;
  int _segment = 0;
  String _picked = '—';

  Widget _themed(Widget child) {
    final brightness = _dark ? Brightness.dark : Brightness.light;
    final tint = _dark
        ? CupertinoColors.systemRed
        : CupertinoColors.systemGreen;
    return switch (_source) {
      _Source.flutter => CupertinoTheme(
        data: CupertinoThemeData(brightness: brightness, primaryColor: tint),
        child: child,
      ),
      _Source.cupertinoUi => ui.CupertinoTheme(
        data: ui.CupertinoThemeData(brightness: brightness, primaryColor: tint),
        child: child,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#211: cupertino_ui theme'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Theme from'),
            const SizedBox(height: 6),
            CupertinoSlidingSegmentedControl<_Source>(
              groupValue: _source,
              onValueChanged: (v) => setState(() => _source = v ?? _source),
              children: const {
                _Source.flutter: Text('Flutter'),
                _Source.cupertinoUi: Text('cupertino_ui'),
              },
            ),
            const SizedBox(height: 12),
            const Text('Look'),
            const SizedBox(height: 6),
            CupertinoSlidingSegmentedControl<bool>(
              groupValue: _dark,
              onValueChanged: (v) => setState(() => _dark = v ?? _dark),
              children: const {
                true: Text('Dark, red'),
                false: Text('Light, green'),
              },
            ),
            const SizedBox(height: 16),
            _themed(
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _dark
                      ? const Color(0xFF1C1C1E)
                      : const Color(0xFFF2F2F7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CNButton(
                          label: 'Filled',
                          onPressed: () {},
                          config: const CNButtonConfig(
                            style: CNButtonStyle.filled,
                          ),
                        ),
                        const Spacer(),
                        CNSwitch(
                          value: _switch,
                          onChanged: (v) => setState(() => _switch = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CNSlider(
                      value: _slider,
                      onChanged: (v) => setState(() => _slider = v),
                    ),
                    const SizedBox(height: 12),
                    CNSegmentedControl(
                      labels: const ['One', 'Two', 'Three'],
                      selectedIndex: _segment,
                      onValueChanged: (i) => setState(() => _segment = i),
                    ),
                    const SizedBox(height: 16),
                    const CNProgressIndicator(value: 0.4),
                    const SizedBox(height: 16),
                    CNPopupGesture(
                      items: const [
                        CNPopupMenuItem(label: 'Copy'),
                        CNPopupMenuItem(label: 'Share'),
                      ],
                      onSelected: (i) => setState(() => _picked = '$i'),
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _dark
                              ? const Color(0xFF2C2C2E)
                              : CupertinoColors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Long-press me (picked: $_picked)',
                          style: TextStyle(
                            color: _dark
                                ? CupertinoColors.white
                                : CupertinoColors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Builder(
                      builder: (context) {
                        final primary = ThemeHelper.getPrimaryColor(context);
                        return Text(
                          'ThemeHelper: ${ThemeHelper.isDark(context) ? 'dark' : 'light'}, '
                          'primary #${primary.toARGB32().toRadixString(16)}',
                          style: TextStyle(
                            fontFamily: 'Menlo',
                            fontSize: 12,
                            color: _dark
                                ? CupertinoColors.white
                                : CupertinoColors.black,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
