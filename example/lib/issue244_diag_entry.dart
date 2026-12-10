import 'package:flutter/cupertino.dart'; // ignore: deprecated_member_use

import 'demos/issue244_duo_tab_bar_reduce_transparency_test.dart';

/// #244 diagnostic: `flutter run -t lib/issue244_diag_entry.dart` on the
/// iPhone Duo simulator, then turn Reduce Transparency on.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const CupertinoApp(
      debugShowCheckedModeBanner: false,
      home: Issue244DuoTabBarReduceTransparencyTestPage(),
    ),
  );
}
