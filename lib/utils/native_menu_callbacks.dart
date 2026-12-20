import 'dart:convert';
import 'dart:typed_data';

/// The callback of each menu a native view was sent, by version (#259).
///
/// A native menu that is open keeps the entries it opened with, while its
/// widget may be rebuilt with new entries and a new callback. Each menu sent
/// carries a version, the native view reports the version of the menu a
/// choice came from, and the choice runs the callback of that menu: the one
/// it was sent with, or a newer one given while its entries stayed the same.
class NativeMenuCallbacks<C> {
  /// The menus kept, newest last. A menu that stays open while its entries
  /// change more often than this falls back to the newest callback.
  static const int kept = 64;

  int _version = 0;
  String? _key;
  final Map<int, C> _callbacks = {};

  /// The version of the newest menu.
  int get version => _version;

  /// Records the menu encoded as [encoded], whose choices run [callback].
  ///
  /// Returns whether its entries differ from the newest menu's: it then has
  /// a new [version] and is to be sent. Otherwise the newest menu's choices
  /// run [callback] from now on.
  bool update(Object? encoded, C callback) {
    final key = keyOf(encoded);
    final changed = key != _key || _callbacks.isEmpty;
    if (changed) {
      _key = key;
      _version++;
      while (_callbacks.length >= kept) {
        _callbacks.remove(_callbacks.keys.first);
      }
    }
    _callbacks[_version] = callback;
    return changed;
  }

  /// The newest menu's choices run [callback] from now on: for a rebuild
  /// that kept the very same entries.
  void refresh(C callback) {
    if (_callbacks.isNotEmpty) _callbacks[_version] = callback;
  }

  /// The callback for a choice from the menu with [version], as the native
  /// view reports it: the newest menu's when the version is unknown.
  C? callbackFor(Object? version) {
    final v = version is num ? version.toInt() : null;
    if (v != null && _callbacks.containsKey(v)) return _callbacks[v];
    return _callbacks[_version];
  }

  /// Compares encoded menus: their entries carry no callback, so the
  /// encoding tells whether they changed. Icon bytes count by content.
  static String keyOf(Object? encoded) => jsonEncode(
    encoded,
    toEncodable: (o) => o is TypedData
        ? 'bytes:${o.lengthInBytes}:'
              '${Object.hashAll(o.buffer.asUint8List(o.offsetInBytes, o.lengthInBytes))}'
        : o.toString(),
  );
}

/// The callback to run for a choice from a menu that showed [shownItems] and
/// was opened with [shownCallback] (#259): the newest one, [currentCallback],
/// while the widget still has the very same [currentItems]; otherwise the one
/// the menu opened with.
C menuCallback<C>({
  required Object? shownItems,
  required C shownCallback,
  required Object? currentItems,
  required C currentCallback,
}) => identical(shownItems, currentItems) ? currentCallback : shownCallback;
