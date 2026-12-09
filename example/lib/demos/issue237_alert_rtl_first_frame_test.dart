// Issue #237: on iOS 27 a right-to-left CNAlert first appeared left to
// right, and switched only after a touch.
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue237 \
//     [--dart-define=AUTO=true] [--dart-define=SCENARIO=sheet]
//
// The page is right to left. AUTO shows the alert (or, with SCENARIO=sheet,
// the action sheet) 1.5 s after launch, so it can be captured before any
// touch.

import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

class Issue237AlertRtlFirstFrameTestPage extends StatefulWidget {
  const Issue237AlertRtlFirstFrameTestPage({
    super.key,
    this.auto = false,
    this.sheet = false,
  });

  final bool auto;
  final bool sheet;

  @override
  State<Issue237AlertRtlFirstFrameTestPage> createState() =>
      _Issue237AlertRtlFirstFrameTestPageState();
}

class _Issue237AlertRtlFirstFrameTestPageState
    extends State<Issue237AlertRtlFirstFrameTestPage> {
  BuildContext? _inner;

  @override
  void initState() {
    super.initState();
    if (widget.auto) {
      Timer(const Duration(milliseconds: 1500), () {
        final context = _inner;
        if (context == null || !context.mounted) return;
        widget.sheet ? _showSheet(context) : _showAlert(context);
      });
    }
  }

  void _showAlert(BuildContext context) {
    CNAlert.show<void>(
      context: context,
      title: 'العنوان',
      message: 'نص الرسالة',
      actions: const [
        CNAlertAction(label: 'موافق', isDefault: true),
        CNAlertAction(label: 'إلغاء', isCancel: true),
      ],
    );
  }

  void _showSheet(BuildContext context) {
    CNActionSheet.show<void>(
      context: context,
      title: 'العنوان',
      message: 'نص الرسالة',
      actions: const [
        CNActionSheetAction(label: 'الأول'),
        CNActionSheetAction(label: 'الثاني'),
      ],
      cancelLabel: 'إلغاء',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(
          middle: Text('#237 RTL alert'),
        ),
        child: Builder(
          builder: (context) {
            _inner = context;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoButton.filled(
                    onPressed: () => _showAlert(context),
                    child: const Text('Alert'),
                  ),
                  const SizedBox(height: 16),
                  CupertinoButton.filled(
                    onPressed: () => _showSheet(context),
                    child: const Text('Action sheet'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
