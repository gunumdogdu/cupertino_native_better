<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/banner.png" width="100%" alt="cupertino_native_better: iOS 26, iOS 27 and iPhone Duo. The real iOS controls, in Flutter.">
</p>

<p align="center">
  <strong>The real iOS&nbsp;26 and iOS&nbsp;27 controls, in Flutter.</strong><br>
  Liquid Glass tab bars, buttons, menus, date pickers, sliders, switches, alerts and sheets, drawn by UIKit and SwiftUI themselves.
</p>

<p align="center">
  <a href="https://pub.dev/packages/cupertino_native_better"><img src="https://img.shields.io/pub/v/cupertino_native_better?color=0A84FF" alt="pub version"></a>
  <a href="https://pub.dev/packages/cupertino_native_better/score"><img src="https://img.shields.io/pub/points/cupertino_native_better?color=34C759" alt="pub points"></a>
  <a href="https://github.com/gunumdogdu/cupertino_native_better/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-8E8E93" alt="MIT license"></a>
  <a href="https://gunumdogdu.com/docs"><img src="https://img.shields.io/badge/docs-gunumdogdu.com-5E5CE6" alt="Documentation"></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_display.gif" width="250" alt="A Display and Brightness page built from the native segmented control, slider, switches and pop-up menu, switching to dark mode">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_files.gif" width="250" alt="A Files app on the native tab bar, with a pop-up menu that opens a Sort By submenu">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_music.gif" width="250" alt="A Music app on CNTabBarNative: the tab bar minimizes on scroll and the now-playing accessory moves inline">
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_photos.gif" width="250" alt="A Photos viewer: Liquid Glass buttons and a glass button group over two images, tinting themselves as you swipe">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_account.gif" width="250" alt="An account page opening the native alert and the native action sheet">
</p>

<p align="center"><sub>Every screen on this page is the example app, recorded on the iOS&nbsp;27 simulator. Nothing is mocked up.</sub></p>

## Why it looks right

- **Apple's own controls.** Each widget is a native UIKit or SwiftUI view, so the Liquid Glass, the animations, the menus and the haptics are the system's, and they keep up with every iOS release.
- **Liquid Glass everywhere it belongs.** Tab bars that minimize on scroll, glass buttons and button groups that blend, slider thumbs that turn to glass under your finger, menus with submenus, alerts and anchored action sheets.
- **iPhone Duo ready.** Tabs move to the vertical bar when folded and to a sidebar when open, and layouts can split at the hinge.
- **Light and dark for free.** Every control follows the app's brightness.
- **At home on the Mac.** On macOS the same widgets are AppKit's own buttons, sliders, menus, alert sheets and search fields, from macOS&nbsp;12.
- **Runs everywhere else, too.** Below iOS&nbsp;26 and on Android and the web, each widget falls back to its Cupertino counterpart, so one codebase covers every platform.
- **Accessible.** Native controls carry their VoiceOver names, values and traits.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/light_dark.png" width="520" alt="The Display and Brightness page in light and in dark mode">
</p>

## What's new in 2.3

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/macos_window_light.png" width="720" alt="A mail-style macOS window built with the package: a native sidebar with Inbox, Drafts, Sent, Junk and Archive, a unified window toolbar with buttons, a menu, a prominent New Message button and a search field, a message list drawn in Flutter, and a native inspector with a Details page">
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/ios_new_controls.png" width="720" alt="Four iPhone screens: a native popover with switches and Cancel and Apply buttons, a pop-up button's menu with a checkmark on the current size, native gauges with warning colours, star ratings and rings, and a Liquid Glass bottom toolbar with a badge">
</p>

- **The Mac window goes native.** On macOS, `CNTabBarNative` becomes the window's sidebar, `CNNativeSheet` its inspector, and the new `CNToolbar` its toolbar, around your unchanged Flutter content. See [Mac window](#mac-window-sidebar-toolbar-and-inspector).
- **`CNPopover`:** a native popover pointing at a widget, on iPhone, iPad and Mac. See [Popover](#popover).
- **`CNPopUpButton`:** the pop-up button that picks one value and shows it. See [Pop-up button](#pop-up-button).
- **`CNGauge`:** gauges and level indicators, with warning and critical zones and an editable rating. See [Gauge](#gauge).
- **`CNToolbar`:** the window toolbar on macOS, a Liquid Glass bottom toolbar on iOS. See [Toolbar](#toolbar).
- **`CNSidebar`:** a native sidebar list for your own layout; `CNTabRail` and `CNTabScaffold` use it on macOS.
- **Fixed:** #120 (`CNSegmentedControl` press-and-drag), `CNTabBarNative` left on screen when its page was popped in code, the empty tab bar of `CNSearchScaffold` on iOS.

## What's new in 2.2

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/macos_display_light_dark.png" width="640" alt="A macOS window with a Display and Brightness page in light and dark mode side by side, drawn with the native segmented control, slider and switches">
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/macos_buttons_before_after.png" width="640" alt="Before and after on macOS: in 2.1.2 buttons with titles were small circles with the title spilling out; in 2.2.0 they are native capsule buttons, and icon buttons are circles">
</p>

- **Native controls on every macOS.** Buttons, pop-up buttons, sliders, switches, steppers, date pickers, colour wells, segmented controls and the tab bar use their AppKit controls on macOS&nbsp;12 and later, not only on macOS&nbsp;26. The Liquid Glass styles still need macOS&nbsp;26. See [macOS](#macos).
- **macOS dialogs, menus and search.** `CNAlert` is an `NSAlert` sheet on the window, `CNActionSheet` a menu that drops down from its anchor, and `CNSearchBar` an `NSSearchField` that can keep recent searches.
- **Images on macOS.** Image assets, image bytes, SVGs and custom icons draw in `CNIcon`, `CNButton`, `CNPopupMenuButton`, `CNTabBar` and `CNGlassButtonGroup`.
- **#47 fixed:** a macOS app no longer hangs with a debugger attached.
- **`CNContextMenu`:** a native context menu for any widget. Right-click on macOS, long press on iOS. See [Context menu](#context-menu).
- **`CNProgressIndicator`:** a native progress bar or spinner, with a value or without one. See [Progress indicator](#progress-indicator).

## What's new in 2.1

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/native_sheet.gif" width="250" alt="A map with a native glass sheet over it: the sheet collapses to its tab bar, switches tabs, rises to half height, opens to full height and comes back">
</p>

- **`CNNativeSheet`:** a native sheet over your Flutter app, the kind a map app keeps open. It rests at a few heights, the screen behind it stays usable, and with more than one page it holds a native tab bar. At `CNSheetDetent.collapsed` it shrinks to a glass capsule that holds only the tab bar, as Find My's does. See [Native sheet](#native-sheet).
- **`CNListItem.leadingImage` and `trailingText`,** for a photo and a value such as a distance.

## What's new in 2.0

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_event.gif" width="190" alt="A New Event form: native compact date pickers, a stepper for invitees, a colour well for the calendar colour and pop-up menus">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_notes.gif" width="190" alt="Notes on the native tab bar: the + tab opens a menu that adds a note, and a menu with a formatting palette and items that keep it open">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_welcome.gif" width="190" alt="A welcome pager: each page's SF Symbol plays an effect, and native page dots follow the pages">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/scene_editor.gif" width="190" alt="A photo editor: clear glass buttons over a photo and an exposure slider with tick marks that fills from zero">
</p>

- **Four new native controls:** `CNDatePicker` (compact, inline and wheels), `CNStepper`, `CNColorWell`, which opens the system colour picker, and `CNPageControl`, which follows a `PageView`.
- **SF Symbol effects on `CNIcon`:** bounce, pulse, variable colour, wiggle, breathe, rotate, draw on and off, and animated symbol replacement.
- **Clear glass buttons** for controls over photos and video, and **`CNSlider` without a thumb, with tick marks**, or filling from a middle value.
- **Tab bar items that open a menu**, such as a "+" that asks what to create. Thanks [@johan-perso](https://github.com/johan-perso).
- **Palettes, inline sections and items that keep the menu open** in `CNPopupMenuButton` and in tab menus.
- **The iOS&nbsp;27 prominent tab** in `CNTabBarNative`.

2.0 removes three APIs deprecated since 1.3 and 1.5, and adds two `CNButtonStyle` values. If you used `PlatformVersion.initialize()`, `CNTabBarNative.checkIsEnabled()` or the old `CNTabBarNative` search callbacks, or `switch` over `CNButtonStyle`, see [Breaking changes](https://pub.dev/packages/cupertino_native_better/changelog#200). The full list is in the [changelog](https://pub.dev/packages/cupertino_native_better/changelog).

## Installation

```yaml
dependencies:
  cupertino_native_better: ^2.26.1
```

The deployment targets are iOS&nbsp;15.0 and macOS&nbsp;12.0. Liquid Glass needs iOS&nbsp;26 or macOS&nbsp;26. Below iOS&nbsp;26 the widgets fall back to Cupertino widgets; on macOS they stay AppKit controls on every version. See [Platform Fallbacks](#platform-fallbacks).

Apps built on Flutter's own `cupertino.dart` and `material.dart` and apps built on the `cupertino_ui` and `material_ui` packages both work: the widgets follow the nearest Cupertino theme from either, with no change to the minimum Flutter version (2.16.0).

## Quick start

```dart
import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

void main() => runApp(
  CupertinoApp(
    // Keeps Liquid Glass views below sheets and dialogs. Required.
    navigatorObservers: [CNTabBarRouteObserver()],
    home: const HomePage(),
  ),
);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _wifi = true;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CNButton(
              label: 'Get Started',
              config: const CNButtonConfig(style: CNButtonStyle.prominentGlass),
              onPressed: () {},
            ),
            CNSwitch(value: _wifi, onChanged: (v) => setState(() => _wifi = v)),
          ],
        ),
      ),
    );
  }
}
```

### Required Setup: register `CNTabBarRouteObserver`

iOS 26 Liquid Glass widgets are native `UIView`s composited under Flutter via hybrid composition. Without coordination, their drop shadow / soft-edge halo can bleed through any sheet or popup pushed over the page, and `CNTabBar` can render above modal content (e.g. making a `TextField` inside a sheet invisible).

`cupertino_native_better` ships a single `NavigatorObserver` that fixes this for the entire app. **Register it once** on your root navigator:

```dart
CupertinoApp(
  navigatorObservers: [CNTabBarRouteObserver()],
  // ...
)
// or
MaterialApp(
  navigatorObservers: [CNTabBarRouteObserver()],
  // ...
)
// GoRouter:
GoRouter(
  observers: [CNTabBarRouteObserver()],
  routes: [...],
)
```

With this single line:

- `CNTabBar` auto-hides while a full-screen sheet is on top (fixes Issue #31 z-order conflicts with Material `TextField`s).
- Every glass widget (`CNButton`, `CNPopupMenuButton`, `CNFloatingIsland`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar`, split-search `CNTabBar`) hides the part of its glow that a sheet, popup, dialog or page coming over it covers, and keeps its full glass everywhere else. No glow draws over the modal or the incoming page (Issues #29, #36, #156, #159).

For non-route overlays that the observer can't see (notably `Scaffold.showBottomSheet` — anchored to `ScaffoldState`, not pushed onto the Navigator), pair the show/close with the manual API:

```dart
final controller = Scaffold.of(context).showBottomSheet(...);
CNTabBarRouteObserver.markAnyModalActive();
controller.closed.whenComplete(CNTabBarRouteObserver.markAnyModalInactive);
```

> Without the observer registered, widgets still render fine — but the dynamic z-order/halo containment never engages, and you may see glass bleeding through modals. A page pushed over a glass widget, or popped off it, also leaves it flat for the whole transition, because only the observer can tell where the page is.

### Bottom sheets, popups and dialogs

The observer above also keeps CN-widgets right under modals (Issues #53, #124, #149):

- **A sheet over a CN-widget removes it.** While a bottom sheet, popup or dialog covers a CN-widget on the page below, the widget's platform view is removed (a same-size placeholder keeps its space) and created again when the modal has gone, so it can't bleed through the sheet. This is **position-aware**: only the widgets the sheet actually covers are removed, so an app-bar button stays up under a 40%-high sheet.
- **Widgets that stay keep their glass.** A CN-widget the sheet doesn't cover stays up, dimmed by the barrier like the rest of the page, with its full Liquid Glass. While the sheet, popup or dialog is within reach of it, only the part of its glow under the sheet is hidden. The rest keeps its full glass and shadow. A modal elsewhere leaves it its full glass while it fades in or out, and while it moves the page under it, as sheet packages that scale the page down do, also while their sheet is held mid-drag.
- **The modal's own content stays painted (2.12).** With two or more CN-widgets live under a sheet or dialog (a `CNTabBar` and a `CNSwitch` with `autoHideOnModal: false`, say), Flutter content the modal draws after a CN-widget of its own, like a Save button under a `CNSearchBar`, is painted as it should be. Inside a modal that clips its own content (a dialog card in a `ClipRRect`), content *between* two CN-widgets can still disappear when no live CN-widget sits under the clip; content after the last one is fine.

The observer measures where the sheet is from what the modal route paints, after every frame while it is up, so this works with `showModalBottomSheet`, `showCupertinoModalPopup`, `showDialog`, `CNBottomSheet` and sheet packages alike. For a sheet that isn't a route (`Scaffold.showBottomSheet`), wrap its content in `CNSheetGeometryProbe`, which publishes its rect, and call `CNTabBarRouteObserver.markAnyModalActive()` / `markAnyModalInactive()` around it:

```dart
final controller = Scaffold.of(context).showBottomSheet(
  (ctx) => CNSheetGeometryProbe(child: MySheet()),
);
CNTabBarRouteObserver.markAnyModalActive();
controller.closed.whenComplete(CNTabBarRouteObserver.markAnyModalInactive);
```

Each affected widget has an `autoHideOnModal: bool = true` parameter. With `autoHideOnModal: false` the widget stays up even under a sheet that covers it. While the sheet is over or near it, only the part of its glow under the sheet is hidden.

## Components

### Slider, switch and segmented control

The system's own controls, so the slider thumb turns to glass while you drag it and the switch stretches as it flips.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/slider.gif" width="420" alt="A native slider: the thumb turns to Liquid Glass while it is dragged"><br>
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/switch.gif" width="420" alt="A native switch flipping on"><br>
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/segmented_control.gif" width="420" alt="A native segmented control selecting Dark, which switches the page to dark mode">
</p>

On iOS&nbsp;26 the slider can also drop its thumb, draw tick marks and fill from a middle value.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/slider_ticks.gif" width="420" alt="A native slider with tick marks that fills from zero in both directions">
</p>

```dart
CNSlider(value: _brightness, onChanged: (v) => setState(() => _brightness = v))

CNSlider(
  value: _exposure, min: -100, max: 100,
  numberOfTicks: 21, neutralValue: 0, // fills from 0 in both directions
  onChanged: (v) => setState(() => _exposure = v),
)

CNSwitch(value: _trueTone, onChanged: (v) => setState(() => _trueTone = v))

CNSegmentedControl(
  labels: const ['Light', 'Dark', 'Automatic'],
  selectedIndex: _appearance,
  onValueChanged: (i) => setState(() => _appearance = i),
)
```

A media scrubber can seek on a tap and only once the finger lifts (2.5):

```dart
CNSlider(
  style: CNSliderStyle.thumbless,
  value: _position,
  seekOnTap: true, // a tap moves the value to the tapped point
  onChanged: (v) => setState(() => _position = v),
  onChangeEnd: seekTo, // once, when the drag or tap ends
)
```

The segment titles take a font of their own, on that control only, and new
`labels` update it in place, so a language switch changes the titles without
recreating it. It follows Flutter's `Directionality` too (2.5):

```dart
CNSegmentedControl(
  labels: arabic ? const ['الكل', 'غير مقروء'] : const ['All', 'Unread'],
  selectedIndex: _filter,
  onValueChanged: (i) => setState(() => _filter = i),
  labelFontFamily: 'Tajawal', // a pubspec.yaml font
  selectedLabelFontWeight: FontWeight.w700,
  selectedLabelColor: CupertinoColors.systemIndigo,
)
```

### Date picker, stepper and colour well

`UIDatePicker`, the system stepper and `UIColorWell`. The compact date picker opens its calendar from the pill, and the colour well opens the system colour picker with its grid, spectrum and eyedropper.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/date_picker.gif" width="360" alt="A native compact date picker opening its calendar popover and picking a new day">
</p>

```dart
CNDatePicker(
  value: _start,
  mode: CNDatePickerMode.dateAndTime,
  style: CNDatePickerStyle.compact,
  onChanged: (d) => setState(() => _start = d),
)

CNStepper(value: _guests, min: 1, max: 20, onChanged: (v) => setState(() => _guests = v))

CNColorWell(color: _color, supportsAlpha: false, onChanged: (c) => setState(() => _color = c))
```

### Symbol effects and page dots

`CNIcon` plays SF Symbol effects: while it is set, once per trigger, or when the symbol changes. `CNPageControl` is `UIPageControl`, kept in step with a `PageView`.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/symbol_effects.gif" width="360" alt="SF Symbols playing effects: a waveform with variable colour, a wiggling bell and breathing sparkles">
</p>

```dart
CNIcon(symbol: const CNSymbol('waveform'), effect: const CNSymbolEffect.variableColor())

CNIcon(
  symbol: const CNSymbol('bell.fill'),
  triggeredEffect: const CNSymbolEffect.wiggle(),
  effectTrigger: _unread, // plays each time it changes
)

CNPageControl(numberOfPages: 3, controller: _pageController)
```

### Pop-up menus with subtitles and submenus

A real `UIMenu`: subtitles, checkmarks, SF Symbols, destructive items and submenus nested as deep as you need.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/popup_menu.gif" width="300" alt="A native pop-up menu opening a Sort By submenu and re-sorting the list by name">
</p>

```dart
CNPopupMenuButton.icon(
  buttonIcon: const CNSymbol('ellipsis'),
  items: [
    const CNPopupMenuItem(label: 'New Folder', icon: CNSymbol('folder.badge.plus')),
    const CNPopupMenuDivider(),
    CNPopupMenuSubmenu(
      label: 'Sort By',
      subtitle: 'Date',
      icon: const CNSymbol('arrow.up.arrow.down'),
      items: [
        for (final name in ['Name', 'Kind', 'Date', 'Size'])
          CNPopupMenuItem(label: name, checked: name == 'Date'),
      ],
    ),
  ],
  onPathSelected: (path) {}, // [2, 0] = Sort By › Name
)
```

A submenu can also show its items in the parent menu, as a row of icons or as a section, and an item can keep the menu open.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/popup_menu_palette.gif" width="300" alt="A native menu with a row of formatting icons, a Sort By section and Larger Text, which keeps the menu open">
</p>

```dart
CNPopupMenuSubmenu(
  label: 'Format',
  style: CNPopupMenuSubmenuStyle.palette, // or .inline
  items: const [
    CNPopupMenuItem(label: 'Bold', icon: CNSymbol('bold')),
    CNPopupMenuItem(label: 'Italic', icon: CNSymbol('italic')),
  ],
),
const CNPopupMenuItem(label: 'Larger Text', icon: CNSymbol('textformat.size.larger'), keepsMenuPresented: true),
```

### Tab bar

`CNTabBar` is a native `UITabBar` for your own layout, with badges, image assets, a split mode and a separate search tab.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/tab_bar.gif" width="420" alt="The native tab bar switching between Recents, Shared and Browse">
</p>

```dart
CNTabBar(
  items: const [
    CNTabBarItem(label: 'Recents', icon: CNSymbol('clock'), activeIcon: CNSymbol('clock.fill')),
    CNTabBarItem(label: 'Shared', icon: CNSymbol('folder.badge.person.crop')),
    CNTabBarItem(label: 'Browse', icon: CNSymbol('folder'), activeIcon: CNSymbol('folder.fill')),
  ],
  currentIndex: _tab,
  onTap: (i) => setState(() => _tab = i),
  searchItem: const CNTabBarSearchItem(placeholder: 'Search'),
)
```

On macOS the bar is an `NSSegmentedControl` used as tabs, on every version, with the tabs role on macOS&nbsp;27. Each tab shows its symbol or image (`imageAsset`, SVGs too) and its label, the bar draws badges, and a `searchItem` becomes a trailing search tab that calls `onSearchActiveChanged(true)` instead of `onTap`, so the app shows its own search field. AppKit has no split bar and no item menus, so `split` is ignored and an item with `menuItems` is a plain tab. Action items (`onPressed`) run without being selected, as on iOS. `tint` colours the selection up to macOS&nbsp;26; the macOS&nbsp;27 tabs role draws its own neutral selection.

An item with `menuItems` opens a native menu instead of becoming the selected tab.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/tab_bar_menu.gif" width="320" alt="The + item of a split tab bar opening a native menu with New Note, New Checklist and an Import submenu">
</p>

```dart
CNTabBarItem(
  icon: const CNSymbol('plus'),
  menuItems: const [
    CNPopupMenuItem(label: 'New Note', icon: CNSymbol('square.and.pencil')),
    CNPopupMenuItem(label: 'New Checklist', icon: CNSymbol('checklist')),
  ],
),
// CNTabBar(onMenuSelected: (index, path) Ellipsis)
```

### Native tab bar with minimize on scroll

`CNTabBarNative` presents a SwiftUI `TabView`: the bar minimizes while you scroll, a bottom accessory rides above it, and the search tab is the system's.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/native_tab_bar.gif" width="420" alt="The native TabView: the tab bar minimizes on scroll, the now-playing accessory moves inline, then Library and Search open">
</p>

```dart
await CNTabBarNative.enable(
  asRoot: true,
  showCloseButton: false,
  bottomAccessory: const CNTabAccessory(text: 'Morning Run Mix', sfSymbol: CNSymbol('play.fill')),
  tabs: [
    CNTab(title: 'Home', sfSymbol: const CNSymbol('house.fill'), nativeList: homeList),
    CNTab(title: 'Library', sfSymbol: const CNSymbol('square.stack.fill'), badgeCount: 3, nativeList: libraryList),
    CNTab(title: 'Search', isSearchTab: true, nativeList: searchList),
  ],
);
```

On iOS&nbsp;27, `CNTab(isProminent: true)` sets one tab apart at the end of the bar, as a glass circle.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/prominent_tab.png" width="300" alt="The iOS 27 tab bar with a prominent Add tab drawn as a separate glass circle at the trailing end">
</p>

### Buttons and Liquid Glass

Glass, prominent glass and clear glass buttons, icon buttons with badges, and `CNGlassButtonGroup`, whose buttons share one piece of glass. The glass picks up the colour of whatever is behind it; clear glass, made for photos and video, lets even more of it through.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/glass_buttons.gif" width="420" alt="Liquid Glass buttons and a glass button group over a photo, tinting themselves as the photo changes">
</p>

```dart
CNButton.icon(icon: const CNSymbol('square.and.arrow.up'), onPressed: share)

CNButton(
  label: 'Done',
  tint: CupertinoColors.systemYellow,
  config: const CNButtonConfig(style: CNButtonStyle.prominentClearGlass),
  onPressed: done,
)

CNGlassButtonGroup(
  buttons: [
    CNButtonData.icon(icon: const CNSymbol('heart'), onPressed: like,
        config: const CNButtonDataConfig(glassEffectUnionId: 'actions')),
    CNButtonData.icon(icon: const CNSymbol('info.circle'), onPressed: info,
        config: const CNButtonDataConfig(glassEffectUnionId: 'actions')),
  ],
)
```

On macOS, `CNButton` and `CNPopupMenuButton` are AppKit buttons on every version: an icon-only button is a circle, a button with a title a capsule. On macOS&nbsp;26 the glass styles use AppKit's glass bezel, and `clearGlass` is a borderless button in a clear `NSGlassEffectView`; before macOS&nbsp;26 the buttons are push buttons, filled with the tint for the prominent styles. `CNGlassButtonGroup` is Liquid Glass on macOS&nbsp;26, with badges and menus, and a row of native buttons before that. Image assets, SVGs and custom icons draw in both.

An SF Symbol draws at the same size in a `CNGlassButtonGroup` button as in a `CNButton` with the same `CNSymbol.size` (2.21, #235).

AppKit glass takes its look from the window's light or dark appearance, not from what is behind it. Over a photo, set the label and icon colours yourself:

```dart
CNButton(
  label: 'Edit',
  icon: const CNSymbol('pencil', color: CupertinoColors.white),
  config: const CNButtonConfig(style: CNButtonStyle.glass, labelColor: CupertinoColors.white),
  onPressed: edit,
)
```

### Alerts and action sheets

`UIAlertController`, with text fields, cancel and destructive actions. On iOS&nbsp;26 an action sheet anchors to the control that opened it.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/alert.gif" width="330" alt="A native alert with Cancel and a destructive Sign Out action">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/action_sheet.gif" width="330" alt="A native action sheet anchored to the Delete Account row">
</p>

```dart
final result = await CNAlert.show<String>(
  context: context,
  title: 'Sign Out?',
  actions: const [
    CNAlertAction(label: 'Cancel', isCancel: true),
    CNAlertAction(label: 'Sign Out', value: 'out', isDestructive: true),
  ],
);
```

`fontFamily` draws the title, the message and the buttons in your font, at
the sizes and weights the system gives them, and `titleStyle`,
`messageStyle` and `actionStyle` override a part. The dialog follows
Flutter's `Directionality` (or `textDirection`), so in an Arabic app the
title and message align right and the buttons are mirrored. With
`throwOnFailure: true` a dialog that can't be presented throws a
`PlatformException` instead of returning `null` like a dismissal (2.5).

```dart
await CNAlert.show<String>(
  context: context,
  title: 'حذف الملاحظة؟',
  fontFamily: 'Tajawal', // a pubspec.yaml font
  titleStyle: const CNDialogTextStyle(fontWeight: FontWeight.w800),
  actions: const [
    CNAlertAction(label: 'إلغاء', isCancel: true),
    CNAlertAction(label: 'حذف', value: 'delete', isDestructive: true),
  ],
);
```

On macOS, with the same API, `CNAlert` is an `NSAlert` sheet on the window: the default action answers Return, the cancel action Escape, destructive actions are marked, and text fields (secure ones too) sit in the alert. `CNActionSheet` is an `NSMenu` that drops down from `anchorRect`, or an `NSAlert` sheet when there is no anchor; closing the menu resolves to `null`.

### Context menu

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/macos_context_menu.png" width="520" alt="A native macOS context menu opened by a right-click on a photo card, with icons, subtitles, an open Move to submenu, a Rotate section, a disabled Print item and a red Delete item">
</p>

`CNContextMenu` gives any widget a native context menu. On macOS a right-click, two-finger click or Control-click opens an `NSMenu` at the pointer, also in a window that is in the background. On iOS&nbsp;17.4 and later a long press opens the system menu at the pressed point. It takes the same entries as `CNPopupMenuButton` and reports the path of the chosen item.

```dart
CNContextMenu(
  items: const [
    CNPopupMenuItem(label: 'Copy', icon: CNSymbol('doc.on.doc')),
    CNPopupMenuItem(label: 'Share', subtitle: 'AirDrop, Messages, Mail', icon: CNSymbol('square.and.arrow.up')),
    CNPopupMenuDivider(),
    CNPopupMenuItem(label: 'Delete', icon: CNSymbol('trash'), isDestructive: true),
  ],
  onSelected: (path) {}, // [3] = Delete; dividers count
  child: const PhotoTile(),
)
```

On iOS, `showsPreview: true` lifts a picture of the child above the dimmed
screen with the menu beside it, as Photos or Messages do, and settles it back
when the menu closes (2.5). It lays a clear native view with a
`UIContextMenuInteraction` over the child (a tap still reaches the child), so
each such region is a platform view; `previewCornerRadius` matches the child's
corners.

To lift a different widget than the child, as Photos lifts the whole photo
from a square thumbnail, pass `previewBuilder` (2.15). The child rises, then
turns into that widget, at `previewSize` or its own size:

```dart
CNContextMenu(
  items: const [CNPopupMenuItem(label: 'Open')],
  onSelected: (path) {},
  showsPreview: true,
  previewCornerRadius: 16,
  previewBuilder: (context) => const ActivityDetailCard(),
  child: const ActivityTile(),
)
```

The widget is built in the menu's context and shown as a picture, so native
views inside it (other CN widgets) aren't drawn in it.

The child keeps its own gestures, so a button inside it still takes taps. On iOS, without `showsPreview`, the menu opens as a button's menu does, from the point you pressed, without a lifted preview of the child. Below iOS&nbsp;17.4, and on Android and the web, the menu is a `CupertinoActionSheet`. To open it from code, give it a `GlobalKey<CNContextMenuState>` and call `showMenu()`.

### Progress indicator

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/macos_progress.png" width="420" alt="Native macOS progress bars and spinners: determinate bars in blue and pink, an indeterminate bar, four bar sizes and spinners in four sizes">
</p>

`CNProgressIndicator` is a native progress bar or spinner: `NSProgressIndicator` on every macOS, `UIProgressView` and `UIActivityIndicatorView` on iOS&nbsp;26. Pass a `value` from 0 to 1 when the progress is known, or leave it `null`.

```dart
CNProgressIndicator(value: _uploaded, semanticLabel: 'Upload') // a bar that fills

CNProgressIndicator(style: CNProgressStyle.spinner, size: CNControlSize.small) // spins
```

iOS has no bar without a value and no spinner that fills, so both show the spinning indicator there. On macOS the spinning indicator is always grey; `tint` colours the bar and the filling circle. Below iOS&nbsp;26 a Flutter bar and `CupertinoActivityIndicator` stand in, and on Android and the web Material's indicators.

### Popover

`CNPopover` shows a native popover that points at a widget: `NSPopover` on macOS and a UIKit popover on iPhone and iPad, where it stays a popover instead of becoming a sheet. Its content is native and described by data: a title and message, `CNListItem` rows (with a checkmark for a choice list), switches that report changes while it stays open, and buttons. `show` returns the id of the chosen row or button, or `null` when the popover is dismissed.

```dart
final sortKey = GlobalKey();
// ...
CNButton(key: sortKey, label: 'Sort', onPressed: () async {
  final id = await CNPopover.show(
    context: context,
    anchorKey: sortKey,
    preferredEdge: CNPopoverEdge.bottom,
    content: CNPopoverContent(
      title: 'Sort By',
      rows: [
        CNPopoverRow(id: 'name', item: const CNListItem(title: 'Name', leadingSymbol: CNSymbol('textformat')), checked: sort == 'name'),
        CNPopoverRow(id: 'date', item: const CNListItem(title: 'Date Modified', leadingSymbol: CNSymbol('calendar')), checked: sort == 'date'),
      ],
      toggles: const [CNPopoverToggle(id: 'hidden', label: 'Show hidden files', value: false)],
    ),
    onToggleChanged: (id, value) {},
  );
  if (id != null) setState(() => sort = id);
})
```

A row with `readOnly: true` only shows information, such as a label and its `trailingText` value: it is not a button, a tap on it keeps the popover open, and VoiceOver reads it as text.

`CNPopover.show` completes once the popover has gone, so the app can present a browser, a share sheet or an alert from its result straight away.

To update the screen without waiting for the close animation, `onRowSelected` gets the tapped row's id as soon as it is tapped, about half a second before `show` answers (2.22, #243). Present things from the answer, as before.

For a long choice list, such as picking a year, `show` can style and place the rows (#223): `rowFontFamily`, `rowFontSize` and `rowFontWeight` set the rows' font (a family from `pubspec.yaml` works, and Dynamic Type still applies), `contentPadding` adds space around the content, and `scrollToSelectedItem: true` makes the popover appear already scrolled to the checked row. In a right-to-left app (from `Directionality`) the rows are mirrored.

```dart
await CNPopover.show(
  context: fieldKey.currentContext!,
  anchorKey: fieldKey,
  rowFontFamily: 'MyFont',
  rowFontSize: 17,
  rowFontWeight: FontWeight.w500,
  contentPadding: const EdgeInsets.symmetric(vertical: 8),
  scrollToSelectedItem: true,
  content: CNPopoverContent(rows: [
    for (final y in years)
      CNPopoverRow(id: '$y', item: CNListItem(title: '$y'), checked: y == selected),
  ]),
);
```

The lines between the rows and the space inside each row can match your own lists too (2.21, #233). `separatorStyle` takes `CNPopoverSeparatorStyle(startInset:, endInset:, thickness:, color:)`, `.fullWidth` or `.none` (iOS), `rowPadding` sets the space inside each row, and a row's `CNListItem` can set its own `titleFontSize`, `titleFontWeight` and `titleColor`:

```dart
await CNPopover.show(
  context: fieldKey.currentContext!,
  anchorKey: fieldKey,
  separatorStyle: const CNPopoverSeparatorStyle(startInset: 24, endInset: 24),
  rowPadding: const EdgeInsetsDirectional.symmetric(horizontal: 20, vertical: 12),
  content: CNPopoverContent(rows: [
    CNPopoverRow(id: 'new', item: const CNListItem(title: 'New', titleColor: CupertinoColors.systemPurple)),
    CNPopoverRow(id: 'open', item: const CNListItem(title: 'Open')),
  ]),
);
```

`gauges` adds labelled native bars under the message, such as storage used, and `throwOnFailure: true` makes `show` throw a `PlatformException` when the popover can't be shown, instead of returning `null` as for a dismissal (2.5):

```dart
await CNPopover.show(
  context: context,
  anchorKey: storageKey,
  throwOnFailure: true,
  content: const CNPopoverContent(
    title: 'iCloud',
    gauges: [CNPopoverGauge(label: 'Storage', value: 42, max: 128, valueText: '42 GB of 128 GB')],
  ),
);
```

It follows its anchor, and closes when the page changes, on a hot restart and with `CNPopover.dismiss()`. Escape closes it on macOS and Return presses the default button. Flutter widgets cannot go inside it. On Android and the web the same content shows in a Cupertino popup.

### Pop-up button

`CNPopUpButton` picks one value from a short list and shows it, unlike `CNPopupMenuButton`, which runs actions. It is an `NSPopUpButton` on macOS and, on iOS&nbsp;26, a button whose menu selects one item and marks it with a checkmark.

```dart
CNPopUpButton<String>(
  value: size,
  items: const [
    CNPopUpButtonItem(value: 's', label: 'Small', icon: CNSymbol('tortoise')),
    CNPopUpButtonItem(value: 'm', label: 'Medium'),
    CNPopUpButtonDivider(),
    CNPopUpButtonSection(title: 'More', items: [
      CNPopUpButtonItem(value: 'l', label: 'Large', enabled: false),
    ]),
  ],
  onChanged: (v) => setState(() => size = v), // null disables it
)
```

The value is controlled: if `onChanged` keeps the old value, the button goes back to it. It takes the `CNButton` styles, with glass on macOS&nbsp;26 and iOS&nbsp;26, and is as wide as the native control. Below iOS&nbsp;26 a Cupertino button opens an action sheet.

### Gauge

`CNGauge` shows a level. macOS calls it a level indicator and draws it with `NSLevelIndicator`; iOS draws it with SwiftUI's `Gauge`.

```dart
CNGauge(value: 72, max: 100, warningValue: 75, criticalValue: 90,
  label: 'Storage', currentValueLabel: '72 GB',
  minimumValueLabel: '0', maximumValueLabel: '100')

CNGauge(value: rating, max: 5, style: CNGaugeStyle.rating,
  onChanged: (v) => setState(() => rating = v)) // an editable star rating
```

| Style | macOS | iOS&nbsp;26 |
|---|---|---|
| `capacity` | `NSLevelIndicator`, continuous | `Gauge`, linear capacity |
| `discreteCapacity` | `NSLevelIndicator`, discrete, with tick marks | linear capacity, whole units |
| `relevancy` | `NSLevelIndicator`, relevancy | accessory linear capacity |
| `rating` | `NSLevelIndicator`, rating | SF Symbol stars |
| `circularCapacity`, `circular`, `linear` | SwiftUI `Gauge` (a level indicator on macOS&nbsp;12) | SwiftUI `Gauge` |

The bar and ring change colour at `warningValue` and `criticalValue`, also on a scale where low is bad. A gauge that only shows a value lets taps through to the row under it.

### Toolbar

`CNToolbar` is the Apple toolbar: at the top of the window on macOS, at the bottom of the screen on iPhone.

```dart
CNToolbar(title: 'Inbox', subtitle: '3 unread', items: [
  const CNToolbarSidebarToggle(),
  const CNToolbarSidebarTrackingSeparator(),
  CNToolbarSegmentedGroup(label: 'View', selectedIndices: {view}, onSelected: setView,
    segments: const [
      CNToolbarSegment(label: 'List', icon: CNSymbol('list.bullet')),
      CNToolbarSegment(label: 'Grid', icon: CNSymbol('square.grid.2x2')),
    ]),
  const CNToolbarSpace.flexible(),
  CNToolbarMenu(label: 'Sort', icon: const CNSymbol('arrow.up.arrow.down'), items: sortItems, onSelected: sort),
  CNToolbarButton(label: 'New Message', icon: const CNSymbol('square.and.pencil'),
    style: CNToolbarItemStyle.prominent, badge: const CNToolbarBadge.count(3), onPressed: compose),
  CNToolbarSearch(placeholder: 'Search mail', onChanged: filter),
])
```

On macOS the widget takes no room: while it is mounted the window gets an `NSToolbar` (unified, unified compact or expanded) with the title and subtitle, and the Flutter content sits below it. When the widget goes away, or its page is covered, the window gets its own toolbar back. On iOS&nbsp;26 place it at the bottom of the page: it is a Liquid Glass `UIToolbar` with grouped items; search and sidebar items are macOS only, and toolbar badges need iOS&nbsp;27. Items update in place.

### Mac window: sidebar, toolbar and inspector

On macOS, `CNTabBarNative` and `CNNativeSheet` keep their API and become parts of the window. `CNTabBarNative.enable` turns the window into a native split view: the tabs are sidebar rows beside your Flutter content, which is moved, not recreated, and the search tab is the sidebar's search field. `CNNativeSheet.show` opens the window's inspector with the same pages. With `CNToolbar` on top, you get a complete Mac window, as in the picture above. `disable()` and `dismiss()` give the window back as it was.

```dart
await CNTabBarNative.enable(tabs: const [
  CNTab(title: 'Inbox', sfSymbol: CNSymbol('tray'), badgeCount: 3),
  CNTab(title: 'Archive', sfSymbol: CNSymbol('archivebox')),
], onTabSelected: (i) => setState(() => mailbox = i));

await CNNativeSheet.show(pages: const [
  CNSheetPage(title: 'Details', sfSymbol: CNSymbol('info.circle'), items: [
    CNListItem(title: 'From', subtitle: 'Design Team'),
  ]),
]);
```

For a sidebar inside your own layout, use `CNSidebar`: a SwiftUI sidebar list with sections, symbols, badges and selection. `CNTabRail` and `CNTabScaffold` use it on macOS.

```dart
CNSidebar(
  sections: const [
    CNSidebarSection(items: [
      CNSidebarItem(title: 'Inbox', sfSymbol: CNSymbol('tray'), badge: '3'),
      CNSidebarItem(title: 'Archive', sfSymbol: CNSymbol('archivebox')),
    ]),
  ],
  selectedIndex: index,
  onSelected: (i) => setState(() => index = i),
)
```

### Search bar

`CNSearchBar` is a native search field: a SwiftUI search bar on iOS&nbsp;26 and an `NSSearchField` on every macOS. With `expandable` it starts as a magnifying-glass button and opens into the field.

```dart
CNSearchBar(
  placeholder: 'Search Files',
  expandable: false,
  recentsAutosaveName: 'files-search', // macOS: a menu of recent searches
  onChanged: (text) => setState(() => _query = text),
  onSubmitted: search,
)
```

`textCapitalization`, `autocorrect` and `keyboardType` set the keyboard (search fields don't capitalize by default), `clearButtonSemanticLabel` names the clear button for VoiceOver, and the icons take their `CNSymbol.size` and follow Dynamic Type. A bar created again after a modal keeps its text and expanded state (2.5).

`maxLength` limits the text (in characters as the user sees them; the native field cuts it as it changes), `inputFormatters` run on every change, and `autofocus` also focuses a bar that is open from the start, in a sheet as it slides up (2.12). For a short single-line field in a `Form`, such as a name, `CNSearchBarFormField` takes a `validator`, `onSaved` and `reset`. Like the system search field it has no error state, so show the message yourself:

```dart
Form(
  key: formKey,
  child: CNSearchBarFormField(
    initialValue: 'Porsche 911',
    placeholder: 'Name',
    maxLength: 40,
    autofocus: true,
    validator: (value) => (value ?? '').trim().isEmpty ? 'Enter a name' : null,
    onSaved: (value) => name = value!,
  ),
)
```

A Mac search field has no Cancel button beside it, so on macOS `showCancelButton` and `cancelText` are not used. Escape clears the text; a second Escape ends the search, closes an expandable bar, calls `onCancelTap` and gives the keyboard back to Flutter. An expandable bar works like a toolbar's search button, and `tint` colours the magnifying glass and the insertion point.

### Native sheet

`CNNativeSheet` presents a `UISheetPresentationController` over the Flutter app. It rests at the heights you give it, keeps the screen behind it usable up to the height you choose, and holds native content: a title with buttons, a list, and a tab bar when it has more than one page. Collapsed, it shrinks to its tab bar.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/native_sheet_heights.png" width="420" alt="The native sheet at half height over a map, with a title, two people and a tab bar, and collapsed to a glass capsule that holds only the tab bar">
</p>

```dart
await CNNativeSheet.show(
  pages: [
    CNSheetPage(
      title: 'People',
      sfSymbol: CNSymbol('person.2.fill'),
      buttons: [CNSheetButton(id: 'add', sfSymbol: CNSymbol('plus'), label: 'Share My Location')],
      items: [
        CNListItem(
          title: 'Ada',
          subtitle: 'London · Now',
          trailingText: '2 km',
          leadingImage: CNImageAsset('assets/ada.png'),
        ),
      ],
    ),
    CNSheetPage(title: 'Devices', sfSymbol: CNSymbol('macbook.and.iphone')),
  ],
  detents: [CNSheetDetent.collapsed, CNSheetDetent.medium, CNSheetDetent.large],
  initialDetent: CNSheetDetent.medium,
  undimmedDetent: CNSheetDetent.medium, // the map stays usable up to here
  dismissible: false,
  onItemTap: (page, index) {},
);
```

### Scroll edge effect

`CNScrollEdgeEffect` puts the iOS&nbsp;26 scroll edge effect over Flutter content: the soft blur native apps get where content scrolls under the status bar, a bar or the home indicator. iOS draws it (`UIScrollEdgeEffect`), over the Flutter content behind the view, so it matches native apps and follows accessibility settings. It fades the content toward the page's `backgroundColor` (by default the theme's scaffold background). Its `style` defaults to `CNScrollEdgeStyle.automatic`, the system's own style for the iOS version (soft on iOS&nbsp;26, hard on iOS&nbsp;27); `CNScrollEdgeStyle.soft` or `CNScrollEdgeStyle.hard` (an opaque band of that colour) sets one. With a `ScrollController` it shows while content is under the edge and is gone at rest, as in a native scroll view.

```dart
Stack(
  children: [
    ListView(controller: controller, children: rows),
    CNScrollEdgeEffect(edge: CNScrollEdge.top, controller: controller),
    CNScrollEdgeEffect(edge: CNScrollEdge.bottom, height: 100, controller: controller),
  ],
)
```

With Reduce Transparency on, iOS draws the effect as an opaque band. `reduceTransparencyHeight` sets a shorter band for that mode, so a band behind a whole floating bar doesn't become a solid slab over the content; the effect follows the setting by itself:

```dart
CNScrollEdgeEffect(
  edge: CNScrollEdge.bottom,
  height: barHeight,            // a soft blur behind the whole bar
  reduceTransparencyHeight: 34, // with Reduce Transparency on: the home indicator area
  controller: controller,
)
```

In a sheet or a card with rounded corners, `cornerRadius` rounds the effect's two corners at its edge. The native view rounds itself, to the shape of a `ClipRRect` with that radius. A `ClipRRect` around the effect looks the same, but Flutter then masks the native view, so clip the scrolling content only and put the effect outside that clip.

`CNTabScaffold(bottomScrollEdgeEffect: true)` puts it behind the tab bar. It draws nothing before iOS&nbsp;26, on macOS and on other platforms.

### iPhone Duo

`CNTabScaffold` puts the tabs where the system would: in the vertical bar when the device is closed, in a sidebar when it is open. `CNFoldable` reports the hinge, so a layout can split exactly at the fold.

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/iphone_duo.gif" width="600" alt="iPhone Duo: tabs in the vertical bar when closed, then the device opens and, half folded, the list and the selected file split at the hinge">
</p>

```dart
CNFoldableScope(
  child: CNTabScaffold(
    items: tabs,
    currentIndex: _tab,
    onTap: (i) => setState(() => _tab = i),
    sidebarOnWideScreens: true,
    body: page,
  ),
)
```

### And more

| Widget | What it is |
|---|---|
| `CNIcon` | SF Symbols drawn by the system, in every rendering mode and with symbol effects, plus your own image assets and `IconData` |
| `CNToast` | Toasts on Liquid Glass, with success, error, warning, info and loading styles |
| `CNFloatingIsland` | A glass island that expands into more content |
| `CNBottomSheet` | Sheets that keep the glass behind them where it belongs |
| `LiquidGlassContainer` | Liquid Glass behind any Flutter widget |
| `CNTabRail` | A vertical glass tab rail or sidebar |
| `CNGlassCard` | An experimental glass card with an optional breathing glow |

Open the example app's **Showcase** section to try every screen above on your own device.

## Guides

### Widgets

| Widget | Description | Controller |
|--------|-------------|:----------:|
| `CNButton` | Native push button with Liquid Glass effects, SF Symbols, and image assets | - |
| `CNButton.icon` | Circular icon-only button variant | - |
| `CNIcon` | Platform-rendered SF Symbols with symbol effects, custom IconData, or image assets | - |
| `CNTabBar` | Native tab bar with split mode for scroll-aware layouts; AppKit tabs on macOS | - |
| `CNTabRail` | Vertical tab bar (glass rail or sidebar) for the side of the screen | - |
| `CNTabScaffold` | Tab layout that moves the tabs to the side on iPhone Duo, like the system | - |
| `CNFoldable` | iPhone Duo hinge (status + angle), vertical-bar side, fold and camera regions | - |
| `CNAccessibility` | Reduce Transparency for Flutter, app-wide and live | - |
| `CNSlider` | Native slider with min/max range and step support | `CNSliderController` |
| `CNSwitch` | Native toggle switch with animated state changes | `CNSwitchController` |
| `CNDatePicker` | Native date and time picker: compact, inline or wheels | - |
| `CNStepper` | Native − / + stepper | - |
| `CNColorWell` | Native colour well that opens the system colour picker | - |
| `CNProgressIndicator` | Native progress bar or spinner, with or without a value | - |
| `CNGauge` | Native gauge: `NSLevelIndicator` on macOS, SwiftUI `Gauge` on iOS, with an editable rating | - |
| `CNPopUpButton` | Native pop-up button that picks one value and shows it | - |
| `CNPageControl` | Native page dots that can follow a `PageView` | `PageController` |
| `CNPopupMenuButton` | Native popup menu with dividers, icons, image assets, subtitles, submenus, palettes and inline sections | - |
| `CNPopupMenuButton.icon` | Circular icon-only popup menu variant | - |
| `CNActionSheet` | Native `UIAlertController` action sheet with destructive styling; a menu or an `NSAlert` sheet on macOS | - |
| `CNContextMenu` | Native context menu for any widget: right-click on macOS, long press on iOS | - |
| `CNPopover` | Native popover pointing at a widget, with rows, switches and buttons | - |
| `CNToolbar` | Native toolbar: the window toolbar on macOS, a Liquid Glass bottom toolbar on iOS | - |
| `CNSidebar` | Native sidebar list with sections, symbols and badges (macOS; a rail sidebar on iOS) | - |
| `CNAlert` | Native `UIAlertController` alert with text fields and destructive styling; an `NSAlert` sheet on macOS | - |
| `CNSegmentedControl` | Native segmented control with SF Symbols support | - |
| `CNSearchBar` | Native search field: SwiftUI on iOS 26, `NSSearchField` on macOS | `CNSearchBarController` |
| `CNGlassButtonGroup` | Grouped buttons with unified glass blending (tint color support) | - |
| `LiquidGlassContainer` | Apply Liquid Glass effects to any Flutter widget | - |
| `CNGlassCard` | **(Experimental)** Pre-styled card with optional breathing glow animation | - |
| `CNTabBarNative` | **iOS 26 Native Tab Bar** with UITabBarController + search; the window's sidebar on macOS | - |
| `CNToast` | Toast notifications with Liquid Glass effects | - |

### Tab Bar with Split Mode

```dart
CNTabBar(
  items: [
    CNTabBarItem(
      label: 'Home',
      icon: CNSymbol('house'),
      activeIcon: CNSymbol('house.fill'),
    ),
    CNTabBarItem(
      label: 'Profile',
      icon: CNSymbol('person.crop.circle'),
      activeIcon: CNSymbol('person.crop.circle.fill'),
    ),
  ],
  currentIndex: _selectedIndex,
  onTap: (index) => setState(() => _selectedIndex = index),
  iconSize: 25, // Optional: customize icon size (default ~25pt)
  split: true, // Separates tabs when scrolling
  rightCount: 1, // Number of tabs pinned to the right
)
```

#### Precaching `customIcon` items

Items that use `customIcon` (an `IconData`) are rendered to images before the
native bar can be created, so the first mount of a bar shows its Flutter
fallback for a few frames. When a bar appears right after launch, warm the
cache first with the same items and `iconSize` the bar will use:

```dart
await CNTabBar.precacheIcons(items, iconSize: 25);
```

A bar mounted afterwards skips the fallback. SF Symbol and `imageAsset` items
need no precaching.

#### Badges, dots and label fonts

```dart
CNTabBar(
  items: const [
    CNTabBarItem(label: 'Inbox', icon: CNSymbol('tray'), badge: '3'),
    // A small red dot instead of a count, e.g. for "something new".
    CNTabBarItem(label: 'Feed', icon: CNSymbol('sparkles'), badge: CNTabBarItem.dotBadge),
  ],
  currentIndex: _selectedIndex,
  onTap: (index) => setState(() => _selectedIndex = index),
  labelFontFamily: 'Nunito', // a pubspec.yaml font works as it is (2.5)
  labelFontSize: 11,
  labelFontWeight: FontWeight.w500, // the other tabs
  selectedLabelFontWeight: FontWeight.w700, // the selected tab
)
```

`UITabBarItem` has no dot badge, so `CNTabBar` and `CNTabRail` draw
`CNTabBarItem.dotBadge` themselves. VoiceOver reads nothing for a dot, so if
it matters, say what is new in the tab's label. `labelFontFamily` and
`labelFontSize` apply to the native bar, at creation and when they change;
`labelFontSize` alone sizes the system font, and setting both back to null
restores the native label (1.8.3). A taller label moves the icon up to keep
clear of it, and a title wider than a narrow tab (the lone tab in split mode)
shrinks to fit.

A family declared under `fonts:` in `pubspec.yaml` is registered with the
system the first time a native view uses it, and the weight picks its nearest
face; this holds for every widget that takes a font name (2.5). The bar also
takes Flutter's `Directionality` (or `textDirection`): in an Arabic app the
first tab is on the right, with its badge and the split halves mirrored.

#### Items that open a menu

`menuItems` turns an item into a button that opens a native menu instead of
selecting itself, for example a "+" that lets the user pick what to create.
It takes the same entries as `CNPopupMenuButton`, with subtitles and
submenus, and the chosen entry goes to `onMenuSelected` with its path.

```dart
CNTabBar(
  split: true,
  rightCount: 1,
  items: [
    const CNTabBarItem(label: 'Home', icon: CNSymbol('house.fill')),
    const CNTabBarItem(label: 'Library', icon: CNSymbol('books.vertical.fill')),
    const CNTabBarItem(label: 'Profile', icon: CNSymbol('person.fill')),
    CNTabBarItem(
      icon: const CNSymbol('plus'),
      menuItems: const [
        CNPopupMenuItem(label: 'New note', subtitle: 'Text, lists and photos'),
        CNPopupMenuItem(label: 'New folder'),
        CNPopupMenuDivider(),
        CNPopupMenuSubmenu(label: 'Import', items: [
          CNPopupMenuItem(label: 'Photo'),
          CNPopupMenuItem(label: 'File'),
        ]),
      ],
    ),
  ],
  currentIndex: _selectedIndex,
  onTap: (index) => setState(() => _selectedIndex = index),
  // index 3, path [3, 1] for Import > File.
  onMenuSelected: (index, path) => openCreatePage(path),
)
```

An item with a menu never gets selected nor calls `onTap`, and its glass
still reacts under the finger. Sliding a finger along the bar onto it opens
the menu too. Menu entries show SF Symbols and image
assets, not `customIcon`. On the Flutter fallback (iOS < 26, Android, web),
the menu opens as a `CupertinoActionSheet`, as `CNPopupMenuButton`'s does.
On the iOS 26 bar with a `searchItem`, and on the native macOS bar, the item
is a plain tab.

#### Action items

`onPressed` turns an item into an action, such as Compose, that runs and is
never selected. In a split bar a single action becomes the right-hand capsule,
as in iOS 26 apps.

```dart
CNTabBar(
  split: true,
  rightCount: 1,
  items: [
    const CNTabBarItem(label: 'Inbox', icon: CNSymbol('tray')),
    const CNTabBarItem(label: 'Archive', icon: CNSymbol('archivebox')),
    CNTabBarItem(
      label: 'Compose',
      icon: const CNSymbol('square.and.pencil'),
      onPressed: openComposer,
    ),
  ],
  currentIndex: _selectedIndex, // 0 or 1, never the action's index
  onTap: (index) => setState(() => _selectedIndex = index),
)
```

A tap calls `onPressed`, not `onTap`; the selected tab stays as it is and no
selection highlight shows on the action. VoiceOver reads the action as a
button. It works the same on macOS and on the Flutter fallback.

#### Names for icon-only tabs

`semanticLabel` is what VoiceOver reads for a tab, in place of its label. It
names an icon-only tab without showing a title:

```dart
CNTabBarItem(imageAsset: CNImageAsset('assets/icons/inbox.png'), semanticLabel: 'Inbox')
```

#### Identifiers for UI tests

`accessibilityIdentifier` is what XCUITest and Appium find a tab by. It stays
the same in every language and VoiceOver doesn't read it:

```dart
CNTabBarItem(icon: CNSymbol('tray'), label: 'Inbox', accessibilityIdentifier: 'tab_inbox')
```

On iOS the tab's button carries it, one element per tab, and for an item
with `onPressed` the button over the item that takes its taps. The Flutter fallback sets it as
the item's `Semantics.identifier`. The macOS bar doesn't use it, as
`NSSegmentedControl` has no identifier per segment.

#### Where each item is

The iOS 26 bar is a capsule narrower than the widget, so its items aren't
where an even split of its width puts them. `onItemFrames` gets each item's
icon frame, in item order and in the bar's own coordinates, to open a popover
from an item or to point at it in an app tour. The bar can move on the screen
without laying out again, so put a frame on the screen when it is used:

```dart
CNTabBar(
  key: _barKey, // a GlobalKey
  items: items,
  currentIndex: _index,
  onTap: (i) => setState(() => _index = i),
  onItemFrames: (frames) => _itemFrames = frames,
)

// Later, to open a popover from the second item:
final bar = _barKey.currentContext!.findRenderObject()! as RenderBox;
final frame = _itemFrames![1];
CNPopover.show(
  context: context,
  anchorRect: bar.localToGlobal(frame.topLeft) & frame.size,
  content: content,
);
```

It gets null while the icons can't be told apart one per item. Only the
native iOS bar without a `searchItem` calls it.

#### Colour images

On iOS a one-colour `imageAsset` takes the bar's tint, as an SF Symbol does.
A multi-colour one (a flag, a logo, an avatar) is drawn in its own colours.

A bar given a `height` keeps its own, taller height on iOS 26, as a squeezed
iOS 26 bar puts its labels over its icons. A bar with no labels has nothing
to squeeze and uses the given `height` on iOS 26 too.

### Native iOS 26 Tab Bar (CNTabBarNative)

> **`CNTabBarNative` is not a Flutter widget — it is a full native takeover.**
> Calling `CNTabBarNative.enable(...)` presents a real iOS 26 Liquid Glass tab bar
> (a SwiftUI `TabView` over a `UITabBarController`) **on top of / in place of** your
> Flutter app. You don't put it in your widget tree and there is **no `currentIndex` /
> `onTap` contract** — you drive it with static methods and react to callbacks.
>
> **iOS 26+ only.** On older iOS, other platforms, or the web, `enable()` is a silent
> no-op (nothing appears). If you need a tab bar that works everywhere and lives inside
> your Flutter tree, use [`CNTabBar`](#tab-bar-with-split-mode) instead.

#### `CNTabBar` vs `CNTabBarNative` — pick the right one

| | **`CNTabBar`** (widget) | **`CNTabBarNative`** (native takeover) |
|---|---|---|
| Where it lives | In your Flutter widget tree | Presented natively over/instead of your app |
| Each tab's content | **Your Flutter screens** (you own navigation) | Native scrolling lists, a native search tab, and/or **one** root-mode Flutter surface |
| Platforms | iOS (Liquid Glass on 26) + graceful Flutter fallback elsewhere | **iOS 26 only** (no-op otherwise) |
| Minimize-on-scroll (shrink) | ✗ | ✅ (`minimizeBehavior`) |
| Apple-Music-style search tab | Split-search variant (`searchItem`) | ✅ Dedicated `Tab(role: .search)` |
| Bottom accessory pill | ✗ | ✅ (`bottomAccessory`) |
| Best for | **A normal app** — Flutter screens per tab | Showcasing iOS 26 native chrome: minimize, native search, accessory |

> ⚠️ **Do _not_** use `CNTabBarNative` as a drop-in for a Flutter bottom nav — e.g.
> calling `enable()` in `initState` and driving an `IndexedStack` /
> `Scaffold.bottomNavigationBar` from `onTabSelected` → `setState`. That creates **two
> sources of truth** for the selected tab (the native bar _and_ your Flutter state),
> which causes the "have to tap twice" behavior and screen rebuilds. For Flutter screens
> per tab, use **`CNTabBar`**.

#### Two presentation modes

`CNTabBarNative` can present in one of two ways, controlled by `asRoot`:

- **Modal (default, `asRoot: false`)** — presented full-screen over your app. Tabs that
  have a `nativeList` show native lists; tabs **without** a list show a placeholder
  (Flutter content requires root mode). Dismiss with `disable()` or the ✕ button.
- **Root (`asRoot: true`)** — replaces the app's root view controller (primary
  navigation). A tab **without** a `nativeList` then hosts your **real Flutter UI**
  (the package re-parents your existing `FlutterViewController` into that tab). This is
  how you mix native list/search tabs with your live Flutter UI. Several tabs can host
  it: they all show the same Flutter UI, so switch what it shows in `onTabSelected`.

#### Minimal example (modal, native lists + search + minimize)

```dart
await CNTabBarNative.enable(
  tabs: [
    // A tab with a nativeList renders a native scrollable list — and is what
    // lets the bar minimize on scroll (iOS needs a real native scroll view).
    CNTab(
      title: 'Feed',
      sfSymbol: CNSymbol('list.bullet'),
      nativeList: CNNativeList(items: [
        for (var i = 1; i <= 50; i++)
          CNListItem(
            title: 'Post #$i',
            subtitle: 'Row $i',
            leadingSymbol: CNSymbol('photo'),
            showChevron: true,
          ),
      ]),
    ),
    CNTab(
      title: 'Profile',
      sfSymbol: CNSymbol('person'),
      badgeCount: 3,
      nativeList: CNNativeList(items: profileItems),
    ),
    // Apple-Music-style search tab: its OWN screen with its OWN list + search field.
    CNTab(
      title: 'Search',
      isSearchTab: true,
      nativeList: CNNativeList(items: searchableItems),
    ),
  ],
  minimizeBehavior: CNTabMinimizeBehavior.onScrollDown, // shrink on scroll down
  bottomAccessory: CNTabAccessory(
    text: 'Now Playing',
    sfSymbol: CNSymbol('music.note'),
  ),
  tintColor: CupertinoColors.systemBlue,
  isDark: false,
  // Callbacks
  onTabSelected: (i) => debugPrint('tab $i'),
  onListItemTap: (tabIndex, itemIndex) => debugPrint('row $itemIndex in tab $tabIndex'),
  onSearchChanged: (query) => debugPrint('search: $query'),
  onAccessoryTap: () => debugPrint('accessory tapped'),
  onDismissed: () => debugPrint('bar closed (✕ or disable())'),
);

// When leaving the experience, for example in the page's dispose().
// The bar is native and stays up after its route is popped until then.
await CNTabBarNative.disable();
```

#### Tabs — `CNTab`

```dart
CNTab(
  title: 'Feed',                       // shown under the icon
  sfSymbol: CNSymbol('list.bullet'),   // the tab icon (SF Symbol)
  badgeCount: 3,                       // optional red badge
  isSearchTab: false,                  // mark exactly one tab as the search tab
  nativeList: CNNativeList(items: [...]), // optional native list content
)
```

- A tab **with `nativeList`** → a native scrollable list (`CNListItem`s). Required for
  minimize-on-scroll.
- A tab **with `isSearchTab: true`** → the detached iOS 26 search button that morphs into
  a search field (Apple Music style). It is its own destination with its own list.
- A tab with **neither** → hosts your Flutter content in root mode, or a placeholder in
  modal mode.

#### Minimize-on-scroll

```dart
minimizeBehavior: CNTabMinimizeBehavior.onScrollDown,
```

| Value | Behavior |
|---|---|
| `automatic` | System default for the context |
| `never` | Bar stays fully expanded |
| `onScrollDown` | Minimize when scrolling **down**, expand on scroll up |
| `onScrollUp` | Minimize when scrolling **up**, expand on scroll down |

Requires at least one tab backed by a `CNNativeList` (iPhone) — a Flutter list cannot
drive the native minimize. Change it at runtime with `setMinimizeBehavior(...)` (e.g. set
`.never` to keep the bar expanded on a particular screen).

#### Search tab

The search tab is a **separate destination** (not an in-place filter of another tab).
Two ways to populate results:

- **`nativeSearchFilter: true`** (default) — iOS filters the search tab's own
  `nativeList` for you, locally, as the user types.
- **`nativeSearchFilter: false`** — you drive it: listen to `onSearchChanged(query)`, run
  your own search (a backend, or across your own data), and push results into the search
  tab with `setItems(tabIndex: searchTabIndex, items: results)`.

Programmatic helpers: `setSearchText(text)`, `activateSearch()` (select the search tab),
`deactivateSearch()` (clear the query).

#### Bottom accessory pill

A pill that floats above the bar and slides **inline** into it when the bar minimizes.

```dart
bottomAccessory: CNTabAccessory(text: 'Now Playing', sfSymbol: CNSymbol('music.note')),
// ...
onAccessoryTap: () { /* tapped */ },
```

Show / update / hide it after `enable()` with `setBottomAccessory(accessory)` — pass
`null` to hide (e.g. hide it on a specific tab from inside `onTabSelected`).

#### Hiding the bar for a full-screen page

Flutter pushes its pages inside the one Flutter view, so the bar can't see them and
stays on screen for every route. For a page that should have the whole screen (an
image viewer, a `fullscreenDialog`), hide it and show it again when the page goes, as
`hidesBottomBarWhenPushed` does in UIKit (2.17). A `NavigatorObserver` can do it for
the routes that ask for it:

```dart
class HideTabBarObserver extends NavigatorObserver {
  void _sync(Route<dynamic>? top) =>
      CNTabBarNative.setHidden(top is PageRoute && top.fullscreenDialog);

  @override
  void didPush(Route route, Route? previousRoute) => _sync(route);
  @override
  void didPop(Route route, Route? previousRoute) => _sync(previousRoute);
}
```

The bar animates away with its bottom accessory (on iPhone Duo, the system vertical
bar too), and Flutter's bottom padding leaves them out while it's hidden. `enable()`
shows it again. On macOS the sidebar collapses, and expands again only if
`setHidden` collapsed it.

#### API reference

| Method | What it does |
|---|---|
| `enable({tabs, selectedIndex, minimizeBehavior, bottomAccessory, tintColor, isDark, asRoot, nativeSearchFilter, ...callbacks})` | Present the native tab bar. No-op below iOS 26. |
| `disable()` | Dismiss the bar and return to your app. |
| `isEnabled` | `bool` — whether the bar is currently presented. |
| `setItems({tabIndex, items})` | Replace a tab's native list (async data, pagination, live updates). |
| `setSelectedIndex(index)` | Programmatically select a tab. |
| `setBadgeCounts(List<int?>)` | Per-tab badges (`null`/`0` clears). |
| `setBottomAccessory(accessory?)` | Show / update / hide the accessory (`null` hides). |
| `setStyle({tintColor})` | Update the selected-tab tint. |
| `setBrightness({isDark})` | Switch light/dark appearance. |
| `setMinimizeBehavior(behavior)` | Change when the bar minimizes. |
| `setHidden(hidden, {animated})` / `isHidden` | Hide the bar for a full-screen page and show it again (2.17). |
| `setSearchText(text)` / `activateSearch()` / `deactivateSearch()` | Drive the search tab. |

**Callbacks** (all optional): `onTabSelected(int index)`, `onListItemTap(int tabIndex,
int itemIndex)`, `onSearchChanged(String query)`, `onAccessoryTap()`, `onDismissed()`
(fired when the bar is closed natively via ✕ — reset your own state here).

### Tab Bar with iOS 26 Search Tab

`CNTabBar` can end with a search tab. On iOS 26 it is the system search tab,
the last tab of the bar: tapping it (or `activateSearch()`) selects it and
reports `onSearchActiveChanged(true)`, and the app shows its own search UI
(the bar has no search field of its own; for the system search field in the
tab bar, use `CNTabBarNative`). Below iOS 26 the Flutter bar expands the
search button into a field, which the search style below shapes:

```dart
CNTabBar(
  items: [
    CNTabBarItem(
      label: 'Overview',
      icon: CNSymbol('square.grid.2x2.fill'),
    ),
    CNTabBarItem(
      label: 'Projects',
      icon: CNSymbol('folder'),
      activeIcon: CNSymbol('folder.fill'),
    ),
  ],
  currentIndex: _index,
  onTap: (i) => setState(() => _index = i),
  // iOS 26 Search Tab Feature
  searchItem: CNTabBarSearchItem(
    placeholder: 'Find customer',
    // Control keyboard auto-activation
    automaticallyActivatesSearch: false, // Keyboard only opens on text field tap
    onSearchChanged: (query) {
      // Live filtering as user types
    },
    onSearchSubmit: (query) {
      // Handle search submission
    },
    onSearchActiveChanged: (isActive) {
      // React to search expand/collapse
    },
    style: const CNTabBarSearchStyle(
      iconSize: 20,
      buttonSize: 44,
      searchBarHeight: 44,
      animationDuration: Duration(milliseconds: 400),
      showClearButton: true,
    ),
  ),
  searchController: _searchController, // Optional programmatic control
)
```

#### automaticallyActivatesSearch

Controls whether the keyboard opens automatically when the search tab expands:

- `true` (default): Tapping the search button expands the bar AND opens the keyboard
- `false`: Tapping the search button only expands the bar; keyboard opens when user taps the text field

This mirrors `UISearchTab.automaticallyActivatesSearch` from UIKit.

### iPhone Duo (foldable)

iPhone Duo folds. Closed, it uses its outer display; open, its larger inner display; partially open, it stands in a *book* pose (fold top to bottom) or a *tabletop* pose (fold left to right). On the outer display, and on the inner display in landscape, iOS 27.1 moves the status bar and the tab bar to a **vertical bar** on one edge.

**`CNTabBarNative`** gets the vertical bar automatically once your app is built with Xcode 27.1. Add `sidebarOnWideScreens: true` to turn the tabs into a native sidebar on the open inner display: beside the content in landscape, behind a sidebar button in portrait.

```dart
CNTabBarNative.enable(
  tabs: [...],
  sidebarOnWideScreens: true,
);
```

**`CNTabScaffold`** does the same for `CNTabBar`, which as a standalone bar never turns vertical on its own. It shows a `CNTabBar` at the bottom, swaps it for a `CNTabRail` in the vertical-bar column whenever iOS uses one, and can show a sidebar on wide screens. As on the system vertical bar, you can press the rail and slide to another tab, and while it is pressed it grows to show every tab's name under its icon. The body stays mounted, so folding never resets your page:

```dart
CNFoldableScope( // once, above the app
  child: CNTabScaffold(
    items: const [
      CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
      CNTabBarItem(label: 'Library', icon: CNSymbol('books.vertical')),
    ],
    currentIndex: index,
    onTap: (i) => setState(() => index = i),
    sidebarOnWideScreens: true,
    body: pages[index],
  ),
)
```

**`CNFoldable`** reports the hinge, the vertical bar and the screen's reserved regions. `CNFoldableScope` also adds the fold and the camera to `MediaQuery.displayFeatures`, so Flutter's own dialogs and popups keep clear of the fold when the device is partially open:

```dart
final duo = CNFoldable.of(context);

duo.hinge?.status;     // CNHingeStatus.closed / partiallyOpen / fullyOpen
duo.hinge?.degrees;    // 0 (shut) … 180 (flat)
duo.verticalBarSide;   // CNVerticalBarSide.none / left / right
duo.activeFold?.frame; // where the fold is, in logical pixels
```

Use the hinge angle for effects and the status and regions for layout, as Apple recommends. The *iPhone Duo* page of the example app splits a player at the fold (artwork above it in the tabletop pose, a list beside it in the book pose) and reflows an even-numbered grid.

> **Requirements:** iOS 27.1 and Xcode 27.1 (the iOS 27.1 SDK). Built with an older Xcode the package still compiles; `CNFoldable` then reports `CNFoldableState.unsupported` and `CNTabScaffold` keeps a bottom bar.
>
> **Your own layouts:** on the outer display the vertical status bar adds a safe-area inset on one side. `ListView` pads only along its scroll axis, so wrap content in `SafeArea(top: false, bottom: false, …)` (or use `CNTabScaffold`'s body) to keep it clear.
>
> **Simulator:** Xcode 27.1 replaces Simulator with Device Hub. The *Closed*, *Partially Open* and *Open* pose buttons sit below the device; hold Option and drag the slider for any angle.

### Native sheet (CNNativeSheet)

`CNNativeSheet` is a `UISheetPresentationController` presented over the Flutter app, with SwiftUI content that the package builds from your Dart descriptions. It is a static API: `show` presents the sheet, the setters update it, `dismiss` closes it. One sheet is shown at a time; calling `show` again replaces it.

**Heights.** Pass the heights the sheet may rest at as `detents`, and the one it opens at as `initialDetent` (the first by default):

| `CNSheetDetent` | Rests at |
|---|---|
| `collapsed` | Only the tab bar. On iOS&nbsp;26 and later the sheet becomes a glass capsule; as it gets there, the page fades out and the tab bar settles in the middle. For sheets with more than one page |
| `medium` | About half the screen |
| `large` | Nearly the full screen |
| `height(points)` | A fixed height |
| `fraction(f)` | A fraction of the largest height, from 0 to 1 |

**The screen behind.** Up to and including `undimmedDetent` the Flutter screen behind the sheet is not dimmed and keeps taking touches, so a map can still be panned. Leave it null to dim at every height. `dismissible: false` keeps the sheet from being dragged closed.

**Content.** Each `CNSheetPage` has a `title`, `buttons` beside it (`CNSheetButton` with an `id`, an `sfSymbol` and a `label` that VoiceOver reads) and `items`. Rows are `CNListItem`s: `title`, `subtitle`, `trailingText`, a `leadingImage` or `leadingSymbol`, and `showChevron`. With more than one page, each page gets a tab from its `title` and `sfSymbol` (`activeSfSymbol` while selected, `badgeCount` for a badge).

**Events and updates.**

```dart
await CNNativeSheet.show(
  pages: pages,
  detents: const [CNSheetDetent.collapsed, CNSheetDetent.medium, CNSheetDetent.large],
  onDetentChanged: (detent) {},     // the user dragged it to another height
  onPageSelected: (page) {},        // a tab was chosen
  onItemTap: (page, index) {},
  onButtonTap: (page, id) {},
  onDismissed: () {},
);

await CNNativeSheet.setItems(page: 0, items: people);   // new rows
await CNNativeSheet.setBadgeCounts([2, null]);
await CNNativeSheet.setSelectedPage(1);
await CNNativeSheet.setDetent(CNSheetDetent.large);
await CNNativeSheet.setBrightness(isDark: true);
await CNNativeSheet.dismiss();
```

> **Native content only.** An iOS app has one Flutter view, and it stays behind the sheet, so Flutter widgets cannot be placed inside. The sheet shows what `CNSheetPage` and `CNListItem` describe.
>
> **Platforms.** iOS&nbsp;17 and later; Liquid Glass and the collapsed capsule on iOS&nbsp;26 and later. Elsewhere `show` does nothing and returns `false`, so show your own sheet when it does.

### macOS

<p align="center">
  <img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/macos_window_dark.png" width="640" alt="The mail-style macOS window in dark mode: native sidebar, window toolbar with a blue New Message button, a Flutter message list and the native inspector">
</p>

Since 2.2 a widget whose control exists in AppKit uses it on every supported macOS, 12.0 and later, not only on macOS&nbsp;26. Liquid Glass still needs macOS&nbsp;26: below it, the same widgets keep their AppKit look without glass.

| Widget | On macOS |
|--------|----------|
| `CNButton`, `CNPopupMenuButton` | `NSButton` (with an `NSMenu`): glass bezels on macOS&nbsp;26, push and circular buttons before |
| `CNSlider`, `CNStepper`, `CNDatePicker`, `CNColorWell`, `CNSegmentedControl` | `NSSlider`, `NSStepper`, `NSDatePicker`, `NSColorWell`, `NSSegmentedControl` |
| `CNSwitch` | The AppKit switch, through a SwiftUI toggle, which takes a tint |
| `CNTabBar` | An `NSSegmentedControl` used as tabs, with the tabs role on macOS&nbsp;27 |
| `CNSearchBar` | `NSSearchField` |
| `CNProgressIndicator` | `NSProgressIndicator`, through SwiftUI's `ProgressView` |
| `CNIcon` | SF Symbols, image assets, SVGs and custom icons |
| `CNAlert`, `CNActionSheet` | An `NSAlert` sheet; an `NSMenu` for an anchored action sheet |
| `CNContextMenu`, `CNPopupGesture` | An `NSMenu` at the pointer on a secondary click |
| `LiquidGlassContainer` | `NSGlassEffectView` on macOS&nbsp;26, `NSVisualEffectView` before |
| `CNGlassButtonGroup` | Liquid Glass on macOS&nbsp;26; a row of native buttons before |
| `CNToast` | Flutter, on native glass on macOS&nbsp;26 |
| `CNTabBarNative` | The window's sidebar: an `NSSplitViewController` around your Flutter content, with the search tab as the sidebar's search field (2.3) |
| `CNNativeSheet` | The window's inspector, with a page switcher (2.3) |
| `CNToolbar`, `CNSearchScaffold` | The window's `NSToolbar`, with `NSSearchToolbarItem` (2.3) |
| `CNPopover` | `NSPopover` (2.3) |
| `CNPopUpButton` | `NSPopUpButton` (2.3) |
| `CNGauge` | `NSLevelIndicator`, or SwiftUI `Gauge` for the rings (2.3) |
| `CNSidebar`, `CNTabRail`, `CNTabScaffold` | A SwiftUI sidebar list (2.3) |
| `CNFloatingIsland`, `CNPageControl` | Drawn in Flutter |
| `CNFoldable` | iPhone Duo only |

**What AppKit has no place for.** These options are ignored on macOS:

- `CNTabBar`: `split` (the tabs stay in one control), item `menuItems` (a plain tab), and `tint` on macOS&nbsp;27, where the tabs role draws its own neutral selection.
- `CNStepper.color` and `CNDatePicker.tint`: AppKit's stepper and date picker take no tint; the date picker follows the system accent colour.
- `CNSlider`: `thumbColor`, `trackBackgroundColor` and `CNSliderStyle.thumbless`. The track takes `trackColor` or `color`.
- `CNSearchBar`: `showCancelButton` and `cancelText`. Escape is the cancel gesture.
- `CNColorWell`: `title` and `supportsEyedropper`; `supportsAlpha` needs macOS&nbsp;14.
- `CNPopupMenuButton`: `elementSize` and `keepsMenuPresented`; a palette shows as a section.
- `LiquidGlassContainer`: `interactive`; `CNGlassEffect.prominent` is regular glass.

**Things to know.**

- AppKit glass takes its look from the window's light or dark appearance, not from what is behind it. Over a photo, set `labelColor` and the icon colours yourself.
- SVGs are read by `NSImage`, so they stay vector.
- Menus hold only your entries: the items macOS adds to context menus, such as Ask Siri, are left out. Item icons stay visible on macOS&nbsp;27, which hides them by default.
- VoiceOver cannot open a `CNContextMenu` on macOS: Flutter gives a widget no Show Menu action there.
- The package's minimum is macOS&nbsp;12.0, as Xcode&nbsp;27.1 rejects older deployment targets. Set your app's `MACOSX_DEPLOYMENT_TARGET` to 12.0 or later, and with CocoaPods `platform :osx, '12.0'` in `macos/Podfile`.
- `CNTabBarNative` on macOS: `bottomAccessory` and `minimizeBehavior` have no Mac counterpart. `CNNativeSheet` on macOS: detents are ignored. The window gets View › Show Sidebar (⌃⌘S).
- 2.2 and 2.3 were checked on macOS&nbsp;27.2. The code paths for macOS&nbsp;12 to 26 were reviewed, not run on those versions.

### Accessibility

The widgets that render natively are real UIKit and SwiftUI controls, so VoiceOver, Voice Control and Switch Control see the system's own controls rather than an imitation. Checked through the iOS accessibility tree (iPhone Duo simulator, iOS 27.1), and for the macOS controls of 2.2.0 through the macOS accessibility tree (macOS 27.2). The `CNContextMenu` row follows from its implementation:

| Widget | What VoiceOver gets |
|--------|---------------------|
| `CNButton`, `CNButton.icon` | A button, named by its title or `semanticLabel` |
| `CNPopupMenuButton` | A button that opens the system menu |
| `CNSlider` | An adjustable slider with its value; swipe up or down to change it |
| `CNSwitch` | A switch with its on/off state |
| `CNSegmentedControl` | A group of segments, named by its `semanticLabel`, each with its title |
| `CNTabRail` | A button per tab, with its badge as the value and the selected state |
| `CNTabBarNative`, `CNAlert`, `CNActionSheet` | System controllers, presented by iOS |
| `CNNativeSheet` | A system sheet: the page title as a heading, each button by its `label`, each row as one element |
| `CNContextMenu` | The child, with the menu as its long-press action (double-tap and hold) |
| `CNProgressIndicator` | Its `semanticLabel` with the progress as a percentage ("Upload, 40 percent") |
| `CNPopover` | A modal popover: VoiceOver stays inside it, and the escape gesture (two-finger scrub) closes it |
| `CNPopUpButton` | A pop-up button with its `semanticLabel` and the selected item as its value |
| `CNGauge` | Its label and value; the editable rating is adjustable (swipe up or down) |
| `CNToolbar` | Each item by its label, the badge as its value |

**Name every icon-only control.** Without a name, an icon-only button is read by its SF Symbol's built-in name, which describes the picture rather than the action (`moon` is read as "do not disturb"), and a switch or slider has no name at all: a native control cannot merge with the Flutter text next to it. Pass `semanticLabel`:

```dart
CNButton.icon(
  icon: const CNSymbol('moon'),
  semanticLabel: 'Switch to dark mode',
  onPressed: toggleTheme,
)

CNSwitch(value: wifi, semanticLabel: 'Wi-Fi', onChanged: setWifi)
CNSlider(value: volume, semanticLabel: 'Volume', onChanged: setVolume)
```

**macOS.** The controls are AppKit controls, so VoiceOver on the Mac reads them as the system's own, and `semanticLabel` names them there too: `CNButton`, `CNPopupMenuButton`, `CNSlider`, `CNSwitch`, `CNSegmentedControl`, `CNStepper`, `CNDatePicker`, `CNColorWell` and `CNProgressIndicator`. A `CNTabBar` badge is read as the tab's help. VoiceOver cannot open a `CNContextMenu` on macOS, because Flutter gives a widget no Show Menu action there; offer the same actions in a visible control too, such as a `CNPopupMenuButton`.

**Dynamic Type.** Button titles follow the system text size. Tab bars, the tab rail and segmented controls keep a fixed size, as they do throughout iOS, and offer the **Large Content Viewer** instead: with a large text size, long-press an item to see it enlarged. `CNTabBar` and `CNTabBarNative` are system tab bars, and `CNTabRail` adopts the viewer as well: as on the system tab bar, slide to another item and lift your finger to select it. At any text size, pressing the rail also shows every item's name under its icon, as the system vertical tab bar does (`showsLabelsWhilePressed`).

**Reduce Transparency.** Flutter's `MediaQuery` has no flag for it. `CNAccessibility.reduceTransparency` is a `ValueListenable<bool>` for the whole app, read from iOS or macOS and updated while the app runs, so a blur the app draws itself can become a solid colour. Native glass and `CNScrollEdgeEffect` follow the setting by themselves.

```dart
ValueListenableBuilder<bool>(
  valueListenable: CNAccessibility.reduceTransparency,
  builder: (context, reduce, child) => reduce
      ? ColoredBox(color: solid, child: child)
      : BackdropFilter(filter: blur, child: child),
  child: bar,
)
```

> **Known Flutter limitation ([flutter/flutter#194389](https://github.com/flutter/flutter/issues/194389)):** VoiceOver *touch exploration* — moving a finger over the screen to find an element — does not reach a native control that shares its area with a scrolling Flutter list, because Flutter's accessibility hit test returns the list first. That covers controls placed inside a `ListView`, and a `CNTabBar` or `CNTabScaffold` bar floating over scrolling content. `CNTabBarNative` is not affected: its tab bar is a real `UITabBarController` outside Flutter's view. Where touch exploration of the tab bar matters, prefer `CNTabBarNative`.

> **Use Flutter 3.50.3 or later for iOS apps ([flutter/flutter#194541](https://github.com/flutter/flutter/issues/194541)):** in earlier versions, hiding a page and showing it again can leave the app without any accessibility elements until it restarts, for VoiceOver and for UI tests, when a widget on the page draws in an overlay. The widgets of this package avoid it since 2.26.1 (#269); Flutter's own `Slider`, for example, doesn't.

### Icon Support

All widgets support three icon types with unified priority:

1. **Image Assets** (highest priority) - PNG, SVG, JPG with automatic resolution selection
2. **Custom Icons** - Any `IconData` (CupertinoIcons, Icons, custom)
3. **SF Symbols** - Native Apple SF Symbols with rendering modes

```dart
// SF Symbol
CNButton(
  label: 'Settings',
  icon: CNSymbol('gear', size: 20),
  onPressed: () {},
)

// Custom Icon
CNButton(
  label: 'Home',
  customIcon: CupertinoIcons.home,
  onPressed: () {},
)

// Image Asset
CNButton(
  label: 'Custom',
  imageAsset: CNImageAsset('assets/icons/custom.png', size: 20),
  onPressed: () {},
)
```

#### Symbol weight

`CNSymbol.weight` draws the symbol's strokes at a font weight (2.18), from
`ultraLight` to `black`. Match the text beside it, or the system's own
symbols: the back button's chevron is semibold.

```dart
CNButton.icon(
  icon: CNSymbol('chevron.backward', size: 17, weight: CNSymbolWeight.semibold),
  onPressed: () => Navigator.pop(context),
)
```

Every component that takes a `CNSymbol` draws it at that weight, on iOS and
macOS: buttons, glass button groups, icons, menu and popup items, segmented
controls, tab bars, `CNTabBarNative`, sidebars, toolbars, search bars,
sheets and popovers. Without a weight a symbol is drawn as before.

#### Custom icon fit

A `customIcon` is drawn into a square of its size (`customIconSize` on
buttons and button groups, 20 points by default). By default its visible ink
fills the square, so every glyph comes out as large as it can: Material's
`add` fills an 18 pt square as fully as `settings`. `CNIconFit.emBox` (2.24)
draws the glyph's em box into the square instead, as Flutter's `Icon` does,
so icons from one font keep their proportions, as SF Symbols do:

```dart
CNButton.icon(
  customIcon: Icons.add,
  config: const CNButtonConfig(
    customIconSize: 18,
    customIconFit: CNIconFit.emBox,
  ),
  onPressed: () {},
)
```

Every component that takes a `customIcon` has the option:
`CNButtonConfig.customIconFit`, `CNButtonDataConfig.customIconFit`,
`CNPopupMenuButton.buttonCustomIconFit`, and `customIconFit` on
`CNPopupMenuItem`, `CNPopupMenuSubmenu`, `CNTabBarItem`, `CNIcon`,
`CNSidebarItem`, `CNToolbarButton`, `CNToolbarSegment` and `CNToolbarMenu`.

### Button Styles

```dart
CNButtonStyle.plain           // Minimal, text-only
CNButtonStyle.gray            // Subtle gray background
CNButtonStyle.tinted          // Tinted text
CNButtonStyle.bordered        // Bordered outline
CNButtonStyle.borderedProminent // Accent-colored border
CNButtonStyle.filled          // Solid filled background
CNButtonStyle.glass           // Liquid Glass effect (iOS 26+, macOS 26+)
CNButtonStyle.prominentGlass  // Prominent glass effect (iOS 26+, macOS 26+)
CNButtonStyle.clearGlass      // Clear glass, for buttons over media (iOS 26+, macOS 26+)
CNButtonStyle.prominentClearGlass // Clear glass tinted with the button's tint (iOS 26+, macOS 26+)
```

### Glass Effect Unioning

Multiple buttons can share a unified glass effect:

```dart
Row(
  children: [
    CNButton(
      label: 'Left',
      config: CNButtonConfig(
        style: CNButtonStyle.glass,
        glassEffectUnionId: 'toolbar',
      ),
      onPressed: () {},
    ),
    CNButton(
      label: 'Right',
      config: CNButtonConfig(
        style: CNButtonStyle.glass,
        glassEffectUnionId: 'toolbar',
      ),
      onPressed: () {},
    ),
  ],
)
```

## Usage

### Basic Button

```dart
CNButton(
  label: 'Get Started',
  icon: CNSymbol('arrow.right', size: 18),
  config: CNButtonConfig(
    style: CNButtonStyle.filled,
    imagePlacement: CNImagePlacement.trailing,
  ),
  onPressed: () {
    // Handle tap
  },
)
```

### A label that changes often

A shrink-wrapped button measures a new label before it shows it, so the label and the button's new width reach the screen in the same frame. With `animateSizeChanges`, the new label shows at once and the glass eases to its new width. `labelColorLight` and `labelColorDark` keep the label adapting to the glass, with your colours:

```dart
CNButton(
  label: '$index/$count',
  onPressed: () {},
  config: const CNButtonConfig(
    style: CNButtonStyle.glass,
    shrinkWrap: true,
    animateSizeChanges: true,
    minHeight: 25,
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    labelColorLight: Color(0xFF262626), // on light glass
    labelColorDark: Color(0xFFFFFFFF), // on dark glass
  ),
)
```

### A fixed light or dark look

`appearance` keeps a button light in a dark app, or dark in a light one, as `LiquidGlassConfig.appearance` does for a `LiquidGlassContainer`. The label follows the look, so a light button uses `labelColorLight`. On iOS 26 the system still switches glass under about 65 pt by itself over near-black or near-white content; a `minHeight` of 66 or more keeps the look there too. iOS 27 and macOS keep it at any size.

```dart
CNButton(
  label: 'Call',
  onPressed: () {},
  config: const CNButtonConfig(
    style: CNButtonStyle.glass,
    appearance: CNGlassAppearance.light,
  ),
)
```

### Button Styles Gallery

### Icon-Only Button

```dart
CNButton.icon(
  icon: CNSymbol('plus', size: 24),
  config: CNButtonConfig(style: CNButtonStyle.glass),
  onPressed: () {},
)
```

### Native Icons

```dart
CNIcon(
  symbol: CNSymbol(
    'star.fill',
    size: 32,
    color: Colors.amber,
    mode: CNSymbolRenderingMode.multicolor,
  ),
)
```

### Slider with Controller

```dart
final controller = CNSliderController();

CNSlider(
  value: 0.5,
  min: 0,
  max: 1,
  controller: controller,
  onChanged: (value) {
    print('Value: $value');
  },
)

// Programmatic update
controller.setValue(0.75);
```

### Switch with Controller

```dart
final controller = CNSwitchController();

CNSwitch(
  value: _isEnabled,
  onChanged: (value) {
    setState(() => _isEnabled = value);
  },
  controller: controller,
  color: Colors.green, // Optional tint color
)

// Programmatic control
controller.setValue(true, animated: true);
controller.setEnabled(false); // Disable interaction
```

### Popup Menu Button

```dart
// Text-labeled popup menu
CNPopupMenuButton(
  buttonLabel: 'Options',
  buttonStyle: CNButtonStyle.glass,
  items: [
    CNPopupMenuItem(
      label: 'Edit',
      icon: CNSymbol('pencil'),
    ),
    CNPopupMenuItem(
      label: 'Share',
      icon: CNSymbol('square.and.arrow.up'),
    ),
    const CNPopupMenuDivider(), // Visual separator
    CNPopupMenuItem(
      label: 'Delete',
      icon: CNSymbol('trash', color: Colors.red),
      enabled: true,
    ),
  ],
  onSelected: (index) {
    print('Selected item at index: $index');
  },
)

// Icon-only popup menu (circular glass button)
CNPopupMenuButton.icon(
  buttonIcon: CNSymbol('ellipsis.circle', size: 24),
  buttonStyle: CNButtonStyle.glass,
  items: [
    CNPopupMenuItem(label: 'Option 1', icon: CNSymbol('star')),
    CNPopupMenuItem(label: 'Option 2', icon: CNSymbol('heart')),
  ],
  onSelected: (index) {},
)
```

#### Icon with label, label style and callbacks

A text button can show an icon next to its label, its label can take your font,
and `onOpened` / `onClosed` tell when the menu shows and closes, with or
without a choice. `keepsSourceVisible` (iOS 26) leaves the button out of the
menu's morph, so it is there again the moment the menu closes (2.5).

```dart
CNPopupMenuButton(
  buttonLabel: 'Sort',
  buttonIcon: const CNSymbol('chevron.down'),
  imagePlacement: CNImagePlacement.trailing,
  labelFontFamily: 'Nunito', // a pubspec.yaml font
  labelFontWeight: FontWeight.w600,
  itemLabelFontFamily: 'Nunito', // the menu's item titles (2.10)
  shrinkWrap: true,
  items: sortItems,
  onSelected: (i) {},
  onOpened: () => analytics.log('sort_menu_opened'),
  onClosed: () {},
)
```

`itemLabelFontFamily` gives the menu's item and submenu titles your font, so
the menu matches the button and the screen (2.10). Only the family changes:
the titles keep the menu's size, Dynamic Type included, and weight, so the
rows keep the system's layout. Subtitles and section titles stay in the
system font. It works on iOS, on macOS and in the fallback action sheet.

#### Subtitles and submenus

`subtitle` adds a second line under an item's label. `CNPopupMenuSubmenu` opens a nested menu, and can itself contain submenus. On iOS they are the system's `UIAction.subtitle` and nested `UIMenu`; on macOS `NSMenuItem.subtitle` (macOS 14.4+) and `NSMenuItem.submenu`; the `CupertinoActionSheet` fallback shows the subtitle as a smaller line and opens each submenu as a second sheet.

```dart
CNPopupMenuButton(
  buttonLabel: 'Actions',
  items: const [
    CNPopupMenuItem(label: 'Rename', subtitle: 'Also renames the file'),
    CNPopupMenuDivider(),
    CNPopupMenuSubmenu(
      label: 'Export',
      subtitle: '3 formats',
      icon: CNSymbol('square.and.arrow.up'),
      items: [
        CNPopupMenuItem(label: 'PDF'),
        CNPopupMenuSubmenu(
          label: 'Spreadsheet',
          items: [
            CNPopupMenuItem(label: 'CSV'),
            CNPopupMenuItem(label: 'Numbers'),
          ],
        ),
      ],
    ),
  ],
  onPathSelected: (path) {
    // [0]       → Rename
    // [2, 0]    → Export › PDF
    // [2, 1, 0] → Export › Spreadsheet › CSV
  },
)
```

`onPathSelected` is called for every selection with the path to the selected item: one index per level, dividers included, as in `onSelected`. `onSelected` still gets an index in `items`; for an item inside a submenu, that is the index of the top-level submenu it is under. At least one of the two callbacks is required, and `onPathSelected` is required as soon as `items` contain a submenu. When both are set, both are called.

### Action Sheet

An imperative API, like `CNToast.show`. On iOS it presents a real
`UIAlertController` in `.actionSheet` style, so the sheet is the system
control — system destructive red, VoiceOver, Dynamic Type, and on iOS 26 the
Liquid Glass appearance, which the system applies with no opt-in. Because the
appearance comes from the OS, the native path is used on **every** supported
iOS version instead of being gated on iOS 26. macOS has no action sheet, so
there it is the control that does the job on a Mac (see
[On macOS](#on-macos) below). Other platforms fall back to
`CupertinoActionSheet`.

```dart
final choice = await CNActionSheet.show<String>(
  context: context,
  title: 'Delete photo?',
  message: 'This cannot be undone.',
  actions: const [
    CNActionSheetAction(
      label: 'Delete',
      value: 'delete',
      isDestructive: true,
    ),
    CNActionSheetAction(label: 'Duplicate', value: 'duplicate'),
    CNActionSheetAction(label: 'Export as PDF', value: 'pdf', enabled: false),
  ],
  cancelLabel: 'Cancel',
);

if (choice == 'delete') _deletePhoto();
```

`show` resolves to the selected action's `value`, or `null` when the sheet is
cancelled or dismissed.

#### Anchoring — read this before shipping

Starting in iOS 26 an action sheet anchors to the view it came from **on iPhone
as well as iPad**, appearing directly over that view instead of sliding up from
the bottom ([WWDC25](https://developer.apple.com/forums/thread/803824)). Pass
`anchorRect` — the global rect of the widget that triggered the sheet — to get
that presentation and its transition:

```dart
final box = _buttonKey.currentContext!.findRenderObject()! as RenderBox;

await CNActionSheet.show<String>(
  context: context,
  anchorRect: box.localToGlobal(Offset.zero) & box.size,
  actions: const [
    CNActionSheetAction(label: 'Share', value: 'share'),
    CNActionSheetAction(label: 'Remove', value: 'remove', isDestructive: true),
  ],
);
```

Omitting `anchorRect` is still valid — the system centres the sheet. Two things
to know about that path:

- On iOS 26 a centred sheet groups the cancel button with the actions (side by
  side when there is only one action), rather than the detached bottom row
  older iOS used.
- Below iOS 26 UIKit adds no cancel button of its own, so the sheet shows
  exactly the actions you passed. Without a `cancelLabel` the only way out is to
  pick one, so pass one unless forcing a choice is what you want.

What `anchorRect` itself does depends on the presentation the OS picks:

- On iPad, and on iPhone from iOS 26, the sheet is a popover: it drops the
  cancel button and is dismissed by tapping outside, so passing `cancelLabel`
  alongside `anchorRect` is harmless — it simply does not render.
- On iPhone below iOS 26 `anchorRect` does not turn the sheet into a popover.
  It still slides up from the bottom, still renders `cancelLabel` and still has
  no outside-tap dismissal, so pass one.

#### On macOS

- **With `anchorRect`:** an `NSMenu` that drops down from the anchor, as a
  pull-down button's menu does. `title` is a section header with `message`
  under it, there is one item per action, and destructive actions are in
  the system red. Escape or a click outside closes the menu and resolves to
  `null`, so `cancelLabel` adds no item.
- **Without an anchor:** an `NSAlert` sheet on the window, with one button
  per action and, when `cancelLabel` is set, a cancel button that answers
  Escape. No button answers Return: an action sheet has no preferred action.

#### Content guidance

Apple's [HIG](https://developer.apple.com/design/human-interface-guidelines/action-sheets)
puts destructive choices at the top and caps the sheet at four buttons including
cancel. `CNActionSheet` preserves the order you pass — reordering would silently
break the index-to-`value` mapping — so put the destructive action first
yourself.

#### No per-action icons

`UIAlertAction` exposes no public image property, so `CNActionSheetAction` has
no icon field. The `setValue(_:forKey: "image")` workaround seen in the wild is
KVC against an undeclared private property: it risks App Store rejection and
breaks silently across iOS releases. Use [`CNPopupMenuButton`](#popup-menu-button)
when you need icons — its `UIMenu` path has a public image API.

### Alert

An imperative API like `CNActionSheet.show`. On iOS it presents a real
`UIAlertController` in `.alert` style — system typography, the destructive
red, VoiceOver, Dynamic Type, and on iOS 26 the Liquid Glass appearance — on
every supported iOS version. On macOS it presents a real `NSAlert` as a sheet
on the window (see below). Other platforms fall back to
`CupertinoAlertDialog`.

```dart
final result = await CNAlert.show<String>(
  context: context,
  title: 'Delete photo?',
  message: 'This cannot be undone.',
  actions: const [
    CNAlertAction(label: 'Cancel', isCancel: true),
    CNAlertAction(label: 'Delete', value: 'delete', isDestructive: true),
  ],
);

if (result?.value == 'delete') _deletePhoto();
```

Text fields come back in `CNAlertResult.textFields`, in order:

```dart
final result = await CNAlert.show<String>(
  context: context,
  title: 'Rename',
  textFields: const [
    CNAlertTextField(placeholder: 'Name', initialText: 'Untitled'),
  ],
  actions: const [
    CNAlertAction(label: 'Cancel', isCancel: true),
    CNAlertAction(label: 'Save', value: 'save', isDefault: true),
  ],
);

if (result?.value == 'save') rename(result!.textFields.first);
```

`show` resolves to a `CNAlertResult` for every button press, cancel included,
and to `null` when no answer was produced — for example when, on iOS, a
second `CNAlert.show` replaced this alert. Things to know:

- An alert cannot be dismissed by tapping outside, so pass at least one
  enabled action. A call with none asserts in debug and resolves to `null`
  without presenting in release.
- At most one action may be `isCancel` and at most one `isDefault`; UIKit
  cannot render more.
- `UIAlertController` has no public API for custom content or action icons,
  so `CNAlert` offers neither.

On every macOS version the alert is an `NSAlert` sheet on the app's window,
never a blocking modal loop:

- The `isDefault` action sits at the trailing edge and answers Return; the
  `isCancel` action sits next to it and answers Escape. Without an
  `isDefault` action, the first action that is not the cancel action takes
  Return, unless it is destructive.
- `isDestructive` marks the button as destructive
  (`NSButton.hasDestructiveAction`).
- Text fields are `NSTextField`s, `NSSecureTextField` when `obscureText` is
  set, in the alert; the first one has the focus.
- The alert shows the app icon, as every `NSAlert` does. A second
  `CNAlert.show` closes the first, which resolves to `null`.

### Segmented Control

```dart
// Text-only segments
CNSegmentedControl(
  labels: ['Day', 'Week', 'Month', 'Year'],
  selectedIndex: _selectedIndex,
  onValueChanged: (index) {
    setState(() => _selectedIndex = index);
  },
  color: Colors.blue, // Optional tint color
  semanticLabel: 'Period', // What VoiceOver calls the control (2.2)
)

// Segments with SF Symbols
CNSegmentedControl(
  labels: ['List', 'Grid', 'Gallery'],
  sfSymbols: [
    CNSymbol('list.bullet'),
    CNSymbol('square.grid.2x2'),
    CNSymbol('photo.on.rectangle'),
  ],
  selectedIndex: _viewMode,
  onValueChanged: (index) {
    setState(() => _viewMode = index);
  },
  shrinkWrap: true, // Size to content
)
```

### Liquid Glass Container

```dart
LiquidGlassContainer(
  config: LiquidGlassConfig(
    effect: CNGlassEffect.regular,
    shape: CNGlassEffectShape.rect,
    cornerRadius: 16,
    interactive: true,
  ),
  child: Padding(
    padding: EdgeInsets.all(16),
    child: Text('Glass Effect'),
  ),
)

// Or use the extension
Text('Glass Effect')
  .liquidGlass(cornerRadius: 16)
```

The glass takes the size of its child. In a parent that stretches its
children, such as a `ListView`, wrap it in an `Align` to keep it to the
child's width.

On macOS 26 the glass is AppKit's `NSGlassEffectView` (regular or clear,
tinted with `tint`); before macOS 26 it is an `NSVisualEffectView`, the
translucent material that came before Liquid Glass. `CNGlassEffect.prominent`
draws as regular glass, and the glass is not interactive on macOS. AppKit
glass takes its look from the window's light or dark appearance, not from
what is behind it, so over a photo give the child its own text colours.

### Experimental: Glass Card

```dart
CNGlassCard(
  child: Text("Hello"),
  breathing: true, // Optional subtle glow animation
)
```

## Performance Best Practices

### ⚠️ LiquidGlassContainer & Lists

`LiquidGlassContainer` uses a **Platform View** (`UiKitView` / `AppKitView`) under the hood. While powerful, platform views are more expensive than standard Flutter widgets.

*   **DO NOT** use `LiquidGlassContainer` inside long scrolling lists (`ListView.builder`, `GridView`) with many items. This will cause significant performance drops (jank).
*   **DO** use `LiquidGlassContainer` for static elements like Cards, Headers, Navigation Bars, or Floating Action Buttons.

## Platform Fallbacks

| Platform | Liquid Glass | SF Symbols | Other widgets |
|----------|:------------:|:----------:|:-------------:|
| iOS 26+ | Native | Native | Native (UIKit, SwiftUI) |
| iOS 15–25 | Cupertino fallback | Native via CNIcon | Cupertino widgets; alerts, action sheets and context menus stay native |
| macOS 26+ | Native | Native | Native (AppKit, SwiftUI) |
| macOS 12–15 | None; an AppKit material behind `LiquidGlassContainer` | Native | Native (AppKit, SwiftUI) |
| Android/Web/etc | Material fallback | Flutter Icon | Material and Cupertino fallbacks |

Widget by widget:

| Widget | iOS 26+ | iOS 15–25 | macOS 26+ | macOS 12–15 | Android, web |
|--------|---------|-----------|-----------|-------------|--------------|
| `CNButton`, `CNPopupMenuButton` | Native | Flutter | Native, glass bezels | Native | Flutter |
| `CNSlider`, `CNSwitch`, `CNSegmentedControl`, `CNDatePicker`, `CNStepper`, `CNColorWell` | Native | Flutter | Native | Native | Flutter |
| `CNProgressIndicator` | Native | Flutter | Native | Native | Flutter |
| `CNIcon` | Native | Native | Native | Native | Flutter `Icon` |
| `CNTabBar` | Native | `CupertinoTabBar` | Native tabs | Native tabs | `CupertinoTabBar` |
| `CNSearchBar` | Native, glass | Flutter | `NSSearchField` | `NSSearchField` | Flutter |
| `CNAlert`, `CNActionSheet` | Native | Native | Native sheet or menu | Native sheet or menu | Flutter |
| `CNContextMenu` | Native menu | Native from iOS 17.4, Flutter before | Native menu | Native menu | Flutter |
| `CNGlassButtonGroup` | Native glass | Flutter row | Native glass | Row of native buttons | Flutter row |
| `LiquidGlassContainer` | Native glass | Child only | Native glass | AppKit material | Child only |
| `CNTabBarNative` | Native | Nothing | Nothing | Nothing | Nothing |
| `CNNativeSheet` | Native | Native from iOS 17 | Nothing | Nothing | Nothing |
| `CNTabRail`, `CNPageControl`, `CNFloatingIsland` | Native | Flutter | Flutter | Flutter | Flutter |

"Flutter" means drawn by Flutter widgets: Cupertino ones on Apple platforms, Material or Cupertino ones elsewhere. See [macOS](#macos) for the options macOS ignores.

## Version Detection

Check platform capabilities:

```dart
// Check if Liquid Glass is available
if (PlatformVersion.shouldUseNativeGlass) {
  // iOS 26+ or macOS 26+
}

// Check if the standard native controls are used (2.2)
if (PlatformVersion.shouldUseNativeControls) {
  // iOS 26+ or any macOS
}

// Check if SF Symbols are available (iOS and macOS)
if (PlatformVersion.supportsSFSymbols) {
  // Use CNIcon for native rendering
}

// Get specific version
print('iOS version: ${PlatformVersion.iosVersion}');
print('macOS version: ${PlatformVersion.macOSVersion}');
```

`flutter test` runs on the host, so on a Mac a widget test that targets iOS
gets the native views. To test a Flutter fallback on any host (2.5):

```dart
PlatformVersion.debugForceFallbacks = true;
addTearDown(PlatformVersion.reset);
```

## Requirements

- **Flutter**: >= 3.3.0
- **Dart SDK**: >= 3.9.0
- **iOS**: >= 15.0 (Liquid Glass requires iOS 26+)
- **macOS**: >= 12.0 (AppKit controls on every version; Liquid Glass requires macOS 26+)
- **Xcode**: >= 26.0 (the iOS 26 SDK; some features need a newer Xcode, noted where they appear)

## Migration from cupertino_native_plus

1. Update your `pubspec.yaml`:
   ```yaml
   # Before
   cupertino_native_plus: ^x.x.x

   # After
   cupertino_native_better: ^2.26.1
   ```

2. Update imports:
   ```dart
   // Before
   import 'package:cupertino_native_plus/cupertino_native_plus.dart';

   // After
   import 'package:cupertino_native_better/cupertino_native_better.dart';
   ```

3. No other code changes needed - API is fully compatible!

## Contributors

<p align="center">
  <a href="https://github.com/gunumdogdu" title="Emir Gunumdogdu"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/gunumdogdu.png" width="104" height="104" alt="Emir Gunumdogdu"></a>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <a href="https://github.com/yagizdo" title="Yılmaz Yağız Dokumacı"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/yagizdo.png" width="104" height="104" alt="Yılmaz Yağız Dokumacı"></a>
</p>

<p align="center">
  <strong><a href="https://github.com/gunumdogdu">Emir Gunumdogdu</a></strong> created and maintains the package.<br>
  <strong><a href="https://github.com/yagizdo">Yılmaz Yağız Dokumacı</a></strong> has merged 10 pull requests, among them the native <code>CNActionSheet</code> and <code>CNAlert</code>,
  Swift Package Manager builds, system brightness, the tab bar's native label fonts, and a long run of tab bar and icon fixes.
</p>

<p align="center">
  <a href="https://github.com/anirudhrao-github" title="anirudhrao-github"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/anirudhrao-github.png" width="56" height="56" alt="anirudhrao-github"></a>
  <a href="https://github.com/azharul-islam" title="Azharul Islam"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/azharul-islam.png" width="56" height="56" alt="Azharul Islam"></a>
  <a href="https://github.com/Azzeccagarbugli" title="Francesco Coppola"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/Azzeccagarbugli.png" width="56" height="56" alt="Francesco Coppola"></a>
  <a href="https://github.com/Honahec" title="Hao Chen"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/Honahec.png" width="56" height="56" alt="Hao Chen"></a>
  <a href="https://github.com/MohamedAboElM3aTy" title="Mohamed Abo El Maaty Zaky"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/MohamedAboElM3aTy.png" width="56" height="56" alt="Mohamed Abo El Maaty Zaky"></a>
  <a href="https://github.com/TjarkGomollaDev" title="Tjark"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/TjarkGomollaDev.png" width="56" height="56" alt="Tjark"></a>
  <a href="https://github.com/enesgunumdogdu" title="Enes Günümdoğdu"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/enesgunumdogdu.png" width="56" height="56" alt="Enes Günümdoğdu"></a>
  <a href="https://github.com/fbernack" title="Franz Bernack"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/fbernack.png" width="56" height="56" alt="Franz Bernack"></a>
  <a href="https://github.com/johan-perso" title="Johan"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/johan-perso.png" width="56" height="56" alt="Johan"></a>
  <a href="https://github.com/johndavid92" title="VishalKevadiya"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/johndavid92.png" width="56" height="56" alt="VishalKevadiya"></a>
  <a href="https://github.com/jonathanfristedt" title="Jonathan Fristedt"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/jonathanfristedt.png" width="56" height="56" alt="Jonathan Fristedt"></a>
  <a href="https://github.com/josec-ecw" title="José Cano"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/josec-ecw.png" width="56" height="56" alt="José Cano"></a>
  <a href="https://github.com/runoob-coder" title="runoob-coder"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/runoob-coder.png" width="56" height="56" alt="runoob-coder"></a>
  <a href="https://github.com/tgrushka" title="Tom Grushka"><img src="https://raw.githubusercontent.com/gunumdogdu/cupertino_native_better/main/misc/readme/contributors/tgrushka.png" width="56" height="56" alt="Tom Grushka"></a>
</p>

<p align="center">Thank you to everyone who has made this package better.</p>

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

To work on the package, run the example app: `cd example && flutter run`. The repository pins its Flutter version in `.fvmrc` for [FVM](https://fvm.app) users. Flutter generates the example's Xcode files (`Generated.xcconfig`, `Flutter/ephemeral/`, `.symlinks/`) on `flutter pub get` and `flutter run`. They hold paths from your machine, so they are not committed, and `git status` stays clean after a build.

CI checks every pull request:
- `flutter analyze`, `dart format` and `flutter test` run.
- `lib/` is analyzed with Flutter 3.38, so it doesn't use APIs that only newer Flutter versions have.
- The check fails if a generated or machine-specific file is committed.

## Credits

This package is based on:
- [cupertino_native_plus](https://pub.dev/packages/cupertino_native_plus) by NarekManukyan
- [cupertino_native](https://pub.dev/packages/cupertino_native) by Serverpod

## License

MIT License - see [LICENSE](LICENSE) for details.
