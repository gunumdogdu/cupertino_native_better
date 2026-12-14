// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoColors;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../components/popup_menu_button.dart';
import '../style/icon_fit.dart';
import '../style/sf_symbol.dart';
import 'icon_renderer.dart';

/// What a selectable or expandable popup menu entry shows: the fields
/// [CNPopupMenuItem] and [CNPopupMenuSubmenu] have in common.
typedef PopupMenuEntryVisual = ({
  String label,
  String? subtitle,
  CNSymbol? icon,
  IconData? customIcon,
  CNIconFit customIconFit,
  CNImageAsset? imageAsset,
  Color? iconColor,
  bool enabled,
});

/// The visual fields of [entry], or null for a divider.
PopupMenuEntryVisual? popupMenuEntryVisual(CNPopupMenuEntry entry) {
  if (entry is CNPopupMenuItem) {
    return (
      label: entry.label,
      subtitle: entry.subtitle,
      icon: entry.icon,
      customIcon: entry.customIcon,
      customIconFit: entry.customIconFit,
      imageAsset: entry.imageAsset,
      iconColor: entry.iconColor,
      enabled: entry.enabled,
    );
  }
  if (entry is CNPopupMenuSubmenu) {
    return (
      label: entry.label,
      subtitle: entry.subtitle,
      icon: entry.icon,
      customIcon: entry.customIcon,
      customIconFit: entry.customIconFit,
      imageAsset: entry.imageAsset,
      iconColor: entry.iconColor,
      enabled: entry.enabled,
    );
  }
  return null;
}

/// What a rendered custom icon depends on. Rendered icons are kept by this
/// key, not by entry: items built in `build()` are new objects on every
/// build, and an unchanged icon must still be found in the next build's.
typedef PopupMenuIconKey = ({
  IconData icon,
  double size,
  Color color,
  CNIconFit fit,
});

/// The key of [entry]'s custom icon, or null when it has none to render (an
/// image asset takes precedence over a custom icon).
PopupMenuIconKey? popupMenuIconKey(CNPopupMenuEntry entry) {
  final visual = popupMenuEntryVisual(entry);
  final icon = visual?.customIcon;
  if (visual == null || visual.imageAsset != null || icon == null) {
    return null;
  }
  return (
    icon: icon,
    size: visual.icon?.size ?? 20.0,
    color: visual.iconColor ?? CupertinoColors.label,
    fit: visual.customIconFit,
  );
}

/// Every entry of [entries] and of their submenus, depth first.
Iterable<CNPopupMenuEntry> walkPopupMenuEntries(
  List<CNPopupMenuEntry> entries,
) sync* {
  for (final e in entries) {
    yield e;
    if (e is CNPopupMenuSubmenu) yield* walkPopupMenuEntries(e.items);
  }
}

/// Encodes popup menu [entries] into the parallel arrays the native popup
/// menu views read.
///
/// Each item, submenu and divider takes one slot in every array, so a slot
/// is addressed by the entry's index in its list, dividers included: the
/// index `onSelected` reports, and each step of an `onPathSelected` path.
///
/// A level with no subtitle and no submenu encodes to exactly the keys it
/// always had. `subtitles`, `isSubmenu` and `submenus` are only added to a
/// level that uses them; `submenus` holds each submenu's own level, encoded
/// the same way, and null for the other slots.
///
/// [customIconBytes] holds the rendered [CNPopupMenuItem.customIcon] of each
/// entry, looked up by its [popupMenuIconKey]. [assetPaths] holds the resolved
/// path of each entry's image asset; an entry missing from it uses the raw
/// [CNImageAsset.assetPath].
///
/// `setItems` has never carried the top level's custom icons: the native
/// view keeps the ones it was created with, and a new custom icon recreates
/// the view. Pass [includeCustomIcons] false to encode a top level for it;
/// submenu levels always carry theirs, since `setItems` rebuilds them.
Map<String, Object?> encodePopupMenuEntries(
  List<CNPopupMenuEntry> entries, {
  required int? Function(Color? color) resolveColor,
  Map<PopupMenuIconKey, Uint8List?> customIconBytes = const {},
  Map<CNPopupMenuEntry, String> assetPaths = const {},
  bool includeCustomIcons = true,
  CNSymbol? checkedIcon,
}) {
  final labels = <String>[];
  final symbols = <String>[];
  final customIcons = <Uint8List?>[];
  final customIconColors = <int?>[];
  final imageAssetPaths = <String>[];
  final imageAssetData = <Uint8List?>[];
  final imageAssetFormats = <String>[];
  final isDivider = <bool>[];
  final enabled = <bool>[];
  final checked = <bool>[];
  final checkedImages = <bool>[];
  var usesCheckedImages = false;
  final isDestructive = <bool>[];
  final sizes = <double?>[];
  final colors = <int?>[];
  final modes = <String?>[];
  final palettes = <List<int?>?>[];
  final gradients = <bool?>[];
  final weights = <String?>[];
  var usesWeights = false;
  final subtitles = <String>[];
  final isSubmenu = <bool>[];
  final submenus = <Map<String, Object?>?>[];
  final keepsPresented = <bool>[];
  final submenuStyles = <String?>[];
  final elementSizes = <String?>[];
  var usesSubtitles = false;
  var usesSubmenus = false;
  var usesKeepsPresented = false;
  var usesSubmenuLayout = false;

  for (final e in entries) {
    final visual = popupMenuEntryVisual(e);
    if (visual == null) {
      // Only dividers take an empty slot; any other entry type was never
      // sent to the native view.
      if (e is! CNPopupMenuDivider) continue;
      labels.add('');
      symbols.add('');
      customIcons.add(null);
      customIconColors.add(null);
      imageAssetPaths.add('');
      imageAssetData.add(null);
      imageAssetFormats.add('');
      isDivider.add(true);
      enabled.add(false);
      checked.add(false);
      checkedImages.add(false);
      isDestructive.add(false);
      sizes.add(null);
      colors.add(null);
      modes.add(null);
      palettes.add(null);
      gradients.add(null);
      weights.add(null);
      subtitles.add('');
      isSubmenu.add(false);
      submenus.add(null);
      keepsPresented.add(false);
      submenuStyles.add(null);
      elementSizes.add(null);
      continue;
    }

    // A checked item with a checked icon shows that symbol as its image, in
    // place of the system checkmark and of its own icon (#168).
    final isChecked = e is CNPopupMenuItem && e.checked;
    final checkSymbol = isChecked ? (e.checkedIcon ?? checkedIcon) : null;
    if (checkSymbol != null) usesCheckedImages = true;
    final icon = checkSymbol ?? visual.icon;
    final asset = checkSymbol != null ? null : visual.imageAsset;
    labels.add(visual.label);
    symbols.add(icon?.name ?? '');
    customIcons.add(
      checkSymbol != null ? null : customIconBytes[popupMenuIconKey(e)],
    );
    customIconColors.add(resolveColor(visual.iconColor));
    if (asset != null) {
      final path = assetPaths[e] ?? asset.assetPath;
      imageAssetPaths.add(path);
      imageAssetData.add(asset.imageData);
      imageAssetFormats.add(
        asset.imageFormat ?? detectImageFormat(path, asset.imageData) ?? '',
      );
    } else {
      imageAssetPaths.add('');
      imageAssetData.add(null);
      imageAssetFormats.add('');
    }
    isDivider.add(false);
    enabled.add(visual.enabled);
    checked.add(isChecked);
    checkedImages.add(checkSymbol != null);
    isDestructive.add(e is CNPopupMenuItem && e.isDestructive);
    sizes.add(asset?.size ?? icon?.size);
    colors.add(resolveColor(asset?.color ?? icon?.color));
    modes.add(asset?.mode?.name ?? icon?.mode?.name);
    palettes.add(icon?.paletteColors?.map(resolveColor).toList());
    gradients.add(asset?.gradient ?? icon?.gradient);
    final weight = asset == null ? icon?.weight?.name : null;
    if (weight != null) usesWeights = true;
    weights.add(weight);

    final subtitle = visual.subtitle;
    if (subtitle != null && subtitle.isNotEmpty) usesSubtitles = true;
    subtitles.add(subtitle ?? '');
    final keeps = e is CNPopupMenuItem && e.keepsMenuPresented;
    if (keeps) usesKeepsPresented = true;
    keepsPresented.add(keeps);
    final style = e is CNPopupMenuSubmenu ? e.style : null;
    final size = e is CNPopupMenuSubmenu ? e.elementSize : null;
    final styleName = style == null || style == CNPopupMenuSubmenuStyle.nested
        ? null
        : style.name;
    final sizeName = size == null || size == CNPopupMenuElementSize.automatic
        ? null
        : size.name;
    if (styleName != null || sizeName != null) usesSubmenuLayout = true;
    submenuStyles.add(styleName);
    elementSizes.add(sizeName);
    if (e is CNPopupMenuSubmenu) {
      usesSubmenus = true;
      isSubmenu.add(true);
      submenus.add(
        encodePopupMenuEntries(
          e.items,
          resolveColor: resolveColor,
          customIconBytes: customIconBytes,
          assetPaths: assetPaths,
          checkedIcon: checkedIcon,
        ),
      );
    } else {
      isSubmenu.add(false);
      submenus.add(null);
    }
  }

  return {
    'labels': labels,
    'sfSymbols': symbols,
    if (includeCustomIcons) ...{
      'customIconBytes': customIcons,
      'customIconColors': customIconColors,
    },
    'imageAssetPaths': imageAssetPaths,
    'imageAssetData': imageAssetData,
    'imageAssetFormats': imageAssetFormats,
    'isDivider': isDivider,
    'enabled': enabled,
    'checked': checked,
    if (usesCheckedImages) 'checkedImage': checkedImages,
    'isDestructive': isDestructive,
    'sfSymbolSizes': sizes,
    'sfSymbolColors': colors,
    'sfSymbolRenderingModes': modes,
    'sfSymbolPaletteColors': palettes,
    'sfSymbolGradientEnabled': gradients,
    if (usesWeights) 'sfSymbolWeights': weights,
    if (usesSubtitles || usesSubmenus) 'subtitles': subtitles,
    if (usesSubmenus) ...{'isSubmenu': isSubmenu, 'submenus': submenus},
    if (usesKeepsPresented) 'keepsMenuPresented': keepsPresented,
    if (usesSubmenuLayout) ...{
      'submenuStyles': submenuStyles,
      'elementSizes': elementSizes,
    },
  };
}
