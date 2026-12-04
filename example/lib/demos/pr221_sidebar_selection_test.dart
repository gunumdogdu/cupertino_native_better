import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// PR #221: a macOS sidebar selects a section header with a row.
///
/// PR: https://github.com/gunumdogdu/cupertino_native_better/pull/221
/// Reported and fixed by @kjm0202.
///
/// ### The bug
///
/// The native sidebar (`CNSidebar` and `CNTabBarNative`'s window sidebar)
/// tags each row with its index and gives each section an integer id from
/// zero. SwiftUI also tags a section with its id, so selecting row `n` also
/// selects section `n`'s header. AppKit draws one highlight across both:
/// the first row's highlight loses its rounded top corners, and in a sidebar
/// with titled sections the header is drawn selected too.
///
/// ### How this screen shows it
///
/// Two `CNSidebar`s: one whose first section has no title (the window
/// sidebar's layout) and one with two titled sections. Row 0 collides with
/// the first header, row 1 with the second; row 3 collides with nothing and
/// is the control. **Native tab bar** opens `CNTabBarNative`, whose sidebar
/// has one untitled section.
///
/// AUTO (probe `pr221`) selects rows 0, 1, 3 and 0 in both sidebars
/// (`CNB_SHOT pr221-sel<n>`), then opens the native tab bar and selects tabs
/// 0, 1 and 0 (`pr221-tabs<n>`).
class Pr221SidebarSelectionTestPage extends StatefulWidget {
  /// Creates the page.
  const Pr221SidebarSelectionTestPage({super.key, this.autoCycle = false});

  /// Runs the automatic sequence.
  final bool autoCycle;

  @override
  State<Pr221SidebarSelectionTestPage> createState() =>
      _Pr221SidebarSelectionTestPageState();
}

class _Pr221SidebarSelectionTestPageState
    extends State<Pr221SidebarSelectionTestPage> {
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  void dispose() {
    CNTabBarNative.disable();
    super.dispose();
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 4));
    for (final (i, row) in [0, 1, 3, 0].indexed) {
      setState(() => _selected = row);
      await Future<void>.delayed(const Duration(seconds: 2));
      debugPrint('CNB_SHOT pr221-sel$row${i == 3 ? 'b' : ''}');
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    await _openTabBar();
    await Future<void>.delayed(const Duration(seconds: 3));
    debugPrint('CNB_SHOT pr221-tabs0');
    await Future<void>.delayed(const Duration(seconds: 1));
    await CNTabBarNative.setSelectedIndex(1);
    await Future<void>.delayed(const Duration(seconds: 2));
    debugPrint('CNB_SHOT pr221-tabs1');
    await Future<void>.delayed(const Duration(seconds: 1));
    await CNTabBarNative.setSelectedIndex(0);
    await Future<void>.delayed(const Duration(seconds: 2));
    debugPrint('CNB_SHOT pr221-tabs0b');
    await Future<void>.delayed(const Duration(seconds: 1));
    await CNTabBarNative.disable();
    debugPrint('CNB_DONE pr221');
  }

  Future<void> _openTabBar() => CNTabBarNative.enable(
    tabs: const [
      CNTab(title: 'Home', sfSymbol: CNSymbol('house')),
      CNTab(title: 'Search', sfSymbol: CNSymbol('magnifyingglass')),
      CNTab(title: 'Settings', sfSymbol: CNSymbol('gear')),
    ],
  );

  Widget _sidebar(String caption, List<CNSidebarSection> sections) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(caption, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 8),
        SizedBox(
          width: CNSidebar.width,
          height: 260,
          child: CNSidebar(
            sections: sections,
            selectedIndex: _selected,
            onSelected: (i) => setState(() => _selected = i),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('PR #221: Sidebar selection'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Selected row: $_selected. Rows 0 and 1 share their index with '
              'a section; row 3 does not. Only the row should be highlighted, '
              'with four rounded corners.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _sidebar('Untitled first section', const [
                  CNSidebarSection(
                    items: [
                      CNSidebarItem(title: 'Inbox', sfSymbol: CNSymbol('tray')),
                      CNSidebarItem(title: 'Today', sfSymbol: CNSymbol('star')),
                      CNSidebarItem(
                        title: 'Upcoming',
                        sfSymbol: CNSymbol('calendar'),
                      ),
                    ],
                  ),
                  CNSidebarSection(
                    title: 'Library',
                    items: [
                      CNSidebarItem(title: 'Books', sfSymbol: CNSymbol('book')),
                      CNSidebarItem(
                        title: 'Music',
                        sfSymbol: CNSymbol('music.note'),
                      ),
                    ],
                  ),
                ]),
                _sidebar('Titled sections', const [
                  CNSidebarSection(
                    title: 'Favorites',
                    items: [
                      CNSidebarItem(title: 'Inbox', sfSymbol: CNSymbol('tray')),
                      CNSidebarItem(title: 'Today', sfSymbol: CNSymbol('star')),
                      CNSidebarItem(
                        title: 'Upcoming',
                        sfSymbol: CNSymbol('calendar'),
                      ),
                    ],
                  ),
                  CNSidebarSection(
                    title: 'Library',
                    items: [
                      CNSidebarItem(title: 'Books', sfSymbol: CNSymbol('book')),
                      CNSidebarItem(
                        title: 'Music',
                        sfSymbol: CNSymbol('music.note'),
                      ),
                    ],
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final i in [0, 1, 3])
                  CupertinoButton(
                    onPressed: () => setState(() => _selected = i),
                    child: Text('Row $i'),
                  ),
                CupertinoButton(
                  onPressed: _openTabBar,
                  child: const Text('Native tab bar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
