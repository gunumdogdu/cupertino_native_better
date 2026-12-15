## 2.24.1

> On Flutter 3.47, a page pushed over a page whose native views sit in rounded clips no longer loses what it paints before its own first native view (a photo, a title) while it slides in or out, and the cards of the page under it no longer vanish during the slide (#254).

### Fixed — a pushed page's top part missing or dark while it slides, on Flutter 3.47 (#254)
- **The bug.** Page A has CN widgets inside rounded clips (a `CNButton` on a card with `ClipRRect`). Push page B with `CupertinoPageRoute`: while B slides in or out, what B paints before its first native view (a photo, a title, the rows under it) is missing or shows A's native views through it, and A's cards after the first clipped one vanish. At rest both pages are right.
- **Why.** Flutter 3.47's engine draws what follows a native view inside a rounded clip above the native views only inside that clip, and the rest in the base layer, under every native view (flutter/flutter#182662; Flutter 3.50 reverted it in flutter/flutter#190003, Flutter 3.47.x still has it). What B paints before its first native view follows A's last native view, so most of it went to the base layer. The slice bridge (2.14.1, #205) made it worse: A bridged its views while B slid over it, and the native views it added covered the screen, so the base layer was cut out from under B's content and A's cards.
- **The fix.** A page no longer bridges while only a route over it slides: the routes under it aren't painted then, so there was nothing to bridge to. Instead, while a route over a page shows (a push, a pop, a back swipe, a dialog or sheet over it), one view of that page places an empty native view covering the screen after the page's content, outside its clips. What the route over it paints is then drawn in overlays above the page's native views, in every Flutter version, and the page's own content is drawn as before.
- **Checked.** A repro screen (`PROBE=issue254`) with clipped cards, on the iPhone 17 Pro simulator (iOS 26.2) and the iPhone 18 Pro simulator (iOS 27.0): on Flutter 3.47.9, before the fix B's photo, title and rows were missing for the whole push and pop and A's cards after the first vanished; after it, every step is right, and a normal-speed recording of two push and pop cycles has no frame with B's photo short. Flutter 3.44 and 3.50, which didn't show the bug, are unchanged. The #192, #205 and #205 stacked-pages screens match 2.24.0 on Flutter 3.47.9 and 3.50 (the dialog and sheet pixel for pixel). Dart tests: the page under doesn't bridge while a page is pushed over it, one empty native view per route goes after it while the pushed page slides and while a dialog is up, it goes away when nothing is over the page, and it is created once; all fail on 2.24.0.

Thanks to @des-aperitiv for #254, with a clear description of the setup.

## 2.24.0

> A `CNGlassButtonGroup` draws a `customIcon` at its `customIconSize`, as `CNButton` does (#251). A new option, `CNIconFit.emBox`, draws a `customIcon` as Flutter's `Icon` draws it, so narrow glyphs such as `add` and `close` keep the proportions their font gives them (#252). A `CNButton` or `CNIcon` whose custom icon changes while it's showing now shows the new one.

### Fixed — `CNGlassButtonGroup` ignored `customIconSize` (#251)
- **The bug.** A `customIcon` in a `CNGlassButtonGroup` was always 20 pt, whatever `CNButtonDataConfig.customIconSize` said (or `CNButtonConfig.customIconSize` in a group made `fromWidgets`). `CNButton` with the same config used it.
- **Why.** The group rendered the icon at the size of the button's SF Symbol (`icon.size`, 20 without one) and sent no size for it, so the native button used 20 as well. The Flutter fallback (iOS before 26, other platforms) dropped the size too.
- **The fix.** The group renders the icon at `customIconSize` and sends that size, natively and in the fallback, and a new size reaches a group that's already showing.
- **Checked.** On the iPhone 17 Pro simulator (iOS 26.2), at 12, 20 and 30 the group's plus measures 12, 20 and 29.3 pt, the same as a `CNButton` beside it; before, 20 pt at each size. Dart tests cover the size sent at creation, the update when it changes, and the fallback.

### Added — `CNIconFit`, how a custom icon fills its square (#252)
- **The need.** A `customIcon` is drawn into a square of its size, and its visible ink was scaled to fill that square, so every glyph came out as large as it could, whatever room its font gives it. Icon fonts such as Material's draw narrow glyphs with room around them: `add` and `close` use about 14 of 24 units, `settings` about 19. Filled to the same square, `add` and `close` came out 1.6 to 1.7 times as wide as Flutter's `Icon` draws them, and larger and bolder than the icons beside them. SF Symbols keep each symbol's proportions.
- **The option.** `customIconFit: CNIconFit.emBox` draws the glyph's em box into the square, as `Icon` lays it out, so a row of icons from one font keeps its proportions. A glyph whose ink reaches past its em box is scaled down to fit. `CNIconFit.ink` stays the default, so apps look the same until they opt in. Every component that takes a `customIcon` has it: `CNButtonConfig.customIconFit`, `CNButtonDataConfig.customIconFit`, `CNPopupMenuButton.buttonCustomIconFit`, and `customIconFit` on `CNPopupMenuItem`, `CNPopupMenuSubmenu`, `CNTabBarItem` (and so `CNTabRail`), `CNIcon`, `CNSidebarItem`, `CNToolbarButton`, `CNToolbarSegment` and `CNToolbarMenu`.
- **Checked.** On the iPhone 17 Pro simulator (iOS 26.2), at 18 pt: with `emBox`, a `CNIcon`'s `add`, `close` and `settings` measure 10.7, 10.0 and 14.0 pt, in the same place as Flutter's `Icon` draws them (10.7, 10.0 and 14.0); with `ink`, about 17.3 pt each. Switching the option while the app runs updates buttons, button groups, menu buttons, menu items, tab bars and icons. A Dart test renders Material's `add`, `close` and `settings` with both fits and checks the em box against `Icon`'s layout, within a pixel.

### Fixed — a custom icon changed while showing kept its old look
- **`CNButton`.** A new `customIconSize` didn't render the icon again: the button only compared the `IconData`. It now compares its size and fit too.
- **`CNIcon`.** The native view takes its image only when it's created, so a `CNIcon` whose `customIcon` or `imageAsset` changed kept showing the first one. A new image now creates the view again.
- **Checked.** A Dart test changes a `CNButton`'s size and then its fit and sees the icon sent again each time, and nothing when neither changes; it fails on the old comparison. On the simulator, `CNIcon`s switch between the fits back and forth. Found while checking #252.

Thanks to @bernd70 for #251 and #252, with the cause pinned down in both.

## 2.23.0

> A `CNTabBar` item can carry an `accessibilityIdentifier`, so UI tests (XCUITest, Appium) can find each tab and action item without depending on its label or the app's language (#249). The bar with a `searchItem` names its tab buttons after their `semanticLabel`, as the other bars do.

### Added — accessibility identifiers on tab bar items (#249)
- **The need.** A tab could be named for VoiceOver (`semanticLabel`, #132), but had no identifier. UI tests had to find tabs by their label, which changes with the app's language, or by position. An icon-only tab, or an action item such as a split bar's Search capsule, had nothing stable to find it by.
- **The option.** `CNTabBarItem(accessibilityIdentifier: 'tab_inbox')`. On iOS it is the `UITabBarItem`'s `accessibilityIdentifier`, and the bar gives it to the tab's button after each layout, as it does for names (#140). iOS 26 and 27 have two buttons per tab in the same place, the bar's and the copy its selection draws; only one of them carries the identifier, so `app.buttons["tab_inbox"]` finds one element and XCUITest can tap it. For an item with `onPressed` the clear button over the item, which takes its taps, carries it instead, so a test that finds the item taps the action. It works on the plain bar, the split bar and the bar with a `searchItem`. In the Flutter fallback it is the item's `Semantics.identifier`. VoiceOver doesn't read it. `NSSegmentedControl` has no identifier per segment, so the macOS bar doesn't use it.
- **Checked.** Dart tests cover the identifiers sent at creation and with `setItems`, no new call when they don't change, nothing sent for a bar without them, and the fallback's `Semantics.identifier`. With XCUITest on the iPhone 17 Pro (iOS 26.2) and iPhone Duo (iOS 27.1) simulators: each identifier matches one button on the plain, split and search bars, before and after taps, after switching bars and when the test launches the app. A tap by identifier selects the tab or runs the action, and with the identifiers taken off no button keeps one.

### Fixed — the bar with a `searchItem` didn't name its tab buttons
- **The bug.** Since #140 the bar names each tab button after its item's `semanticLabel` itself, as iOS 27.2 no longer does. The bar with a `searchItem` was left out on an iPhone: its search tab is a glass button of its own there, so the bar found one button fewer than its items and named none of them. Where iOS doesn't name them either, VoiceOver read an icon-only tab without its name.
- **The fix.** The bar allows for the search tab, in the row of tabs (as on the iPhone Duo) or apart from it.
- **Checked.** On iOS 26.2 and 27.1 the search bar's tab buttons now get their names and identifiers from the bar, as soon as the bar is created.

Thanks to @abdallah-odeh for #249.

## 2.22.1

> On iPhone Duo with Reduce Transparency on, the column behind `CNTabBarNative`'s vertical tab bar keeps the app's background after the bar is hidden and shown again, instead of turning white (#244). An inline `CNDatePicker` in a `showCupertinoModalPopup` no longer freezes the app when the popup is closed by tapping outside it (#247).

### Fixed — the vertical tab bar's column turned white under Reduce Transparency (#244)
- **The bug.** On iPhone Duo, with Reduce Transparency on, the column behind the vertical tab bar of a root-mode `CNTabBarNative` turned solid white, or black in dark mode, once the bar had been hidden and shown again with `setHidden`. It covered the app's own background there and stayed.
- **Why.** With Reduce Transparency on, iOS adds a backing view behind the vertical bar once the bar has been hidden and shown. It should fill it with the background of the content's scroll view, but after the first time it uses plain white or black. Over Flutter content that scroll view is a helper Flutter adds, whose background is white. UIKit's own `setTabBarHidden` does the same in a native app, so it's an iOS bug.
- **The fix.** While a Flutter tab is showing with Reduce Transparency on, that view is kept transparent, so the column shows the app's background, as it does at launch before iOS adds it. It's cleared in the same frame iOS adds it, so it never shows white. Native list tabs keep it as iOS draws it, and turning Reduce Transparency off gives it back to iOS. No API changes.
- **Checked.** On the iPhone Duo simulator (iOS 27.1), with real taps: the column keeps the app's colour through repeated hide and show, in light and dark mode, and when Reduce Transparency is switched while the app runs.

### Fixed — an inline `CNDatePicker` froze a popup as it closed (#247)
- **The bug.** Closing a `showCupertinoModalPopup` that holds an inline `CNDatePicker` by tapping outside it could freeze the app, with the calendar half visible.
- **Why.** The picker took the home indicator's safe area into its layout margins. As the popup slid down, the part under the indicator made the calendar taller, which changed how far it reached under the indicator, so every layout pass gave it a different height (381 and 403 points on an iPhone 17 Pro). UIKit's layout never finished.
- **The fix.** The picker's view reports no safe area, and neither it nor the picker adds the safe area to its layout margins, so the calendar keeps its height wherever Flutter moves it. Where it sits is left to Flutter's layout, as for the other native views.
- **Checked.** On the iPhone 17 Pro simulator, iOS 26.2 and 27.0, with real taps: before the fix, the first tap outside the popup froze the app for over a minute; now 12 of 12 close normally. Cancel, OK, switching months and the compact and wheels styles are unchanged.

Thanks to @LucasLau00 for #244 and the diagnosis that it follows hiding the bar, and to @canakindev for #247, its sample and the stack trace.

## 2.22.0

> `CNPopover.show` can tell the app which row was tapped as soon as it is tapped, before the popover has finished closing (#243). A `CNButton` disposed while it was updating its icon no longer logs "This widget has been unmounted" (#245).

### Added — `onRowSelected` in `CNPopover.show` (#243)
- **The need.** `show` answers with the tapped row's id once the popover has gone, so the app can present something from it safely (#127). An app that only updates its own screen, such as a picker field, waited for the whole close animation: about 550 ms on iOS 26.
- **The option.** `CNPopover.show(onRowSelected: (id) { … })` is called with the row's id on the tap, while the popover closes. `show` still answers with the same id once the popover has gone, so present things from the answer as before. It isn't called for buttons, for read-only or disabled rows, or when the popover closes any other way. On iOS, macOS and the Cupertino fallback.
- **Checked.** On the iPhone 17 Pro simulator (iOS 26.2), with real taps, `onRowSelected` came on the tap and `show` answered 555 and 543 ms later.

### Fixed — `CNButton` read its context after it was disposed (#245)
- **The bug.** A `CNButton` disposed while a native update was still running, for example right after its icon changed, logged "This widget has been unmounted, so the State no longer has a context". Navigating away or swapping a row of buttons could trigger it.
- **Why.** After the native call returned, the button measured itself again, and that read the text scale from its context before checking it was still mounted. The icon's palette colours were also resolved from the context after several native calls.
- **The fix.** The palette colours are resolved before the first native call, with the other values taken from the context, and the size request stops once the button is gone. Two new tests dispose a button while its native call waits, one for each case; both failed before.

Thanks to @Ashhad08 for #243 and its implementation (#242), and to @LucasLau00 for the report and the diagnosis of #245.

## 2.21.0

> `CNPopover` can style the lines between its rows, set the space inside each row and style a row's title (#233). A right-to-left app no longer shows a band across a page pushed over a `LiquidGlassContainer` near the screen's edge, a regression in 2.20.1 (#239). On iOS, `CNGlassButtonGroup` draws SF Symbols at the same size as `CNButton` (#235), and a right-to-left `CNAlert` or `CNActionSheet` is right to left from its first frame (#237).

### Added — row separators, row padding and row title styles in `CNPopover` (#233)
- **Separators.** `CNPopover.show(separatorStyle:)` sets the lines between the rows and between the switches: `CNPopoverSeparatorStyle(startInset:, endInset:, thickness:, color:)`, `CNPopoverSeparatorStyle.fullWidth` from edge to edge, or `CNPopoverSeparatorStyle.none` for no lines. Every value left null keeps the system's line, so `null` looks exactly as before. The dividers between the popover's parts don't change. iOS only: on macOS the rows have no lines between them, as in a menu.
- **Row padding.** `rowPadding` sets the space inside each row, with `start` and `end` following the text direction. Rows keep their minimum height, and the default lines still start under the text. On iOS, macOS and the Cupertino fallback.
- **Row title styles.** A row's `CNListItem` can set `titleFontSize`, `titleFontWeight` and `titleColor`, over the popover's `rowFont…` values. A disabled row still looks disabled. `CNNativeSheet` and `CNNativeList` ignore them.

### Fixed — a band across a page pushed over glass in a right-to-left app (#239)
- **The bug.** Since 2.20.1, in a right-to-left app, a strip of the top page's background, as wide as the glass's room to the screen's edge, covered the content it paints after its own native views. That happened while a page was pushed over, or popped from, a page with a `LiquidGlassContainer` less than 24 points from its side edges.
- **Why.** 2.20.1 made the glass's native view reach 24 points past the glass, to keep its glow under later Flutter content (#229). Next to the screen's edge, the view reached past its page. During a right-to-left transition the page under it sits to the right, so the view lay over the page on top, and the engine's layers for that page no longer lined up.
- **The fix.** On iOS, the view reaches left and right only as far as the page's edge, measured in the page's own layout, so a page sliding in or aside measures the same. Past the page's edge the glow is off-screen at rest, so nothing visible changes. Top and bottom keep the full 24 points.
- **Checked.** On the iPhone 17 Pro (iOS 26.2) and iPhone 17 (iOS 27.0) simulators, 2.20.1 showed the band in 18 and 22 of 70 frames of a repeated push and pop. Now it shows in none. Glass chips scrolling past the screen's edges stay centred on their content.

### Fixed — `CNGlassButtonGroup` drew SF Symbols smaller than `CNButton` (#235)
- **The bug.** On iOS, the same `CNSymbol.size` drew a glyph about 1.3 times smaller in a `CNGlassButtonGroup` button than in a `CNButton`.
- **Why.** A `CNButton` is a UIKit button, which draws symbols at the large scale. The group's buttons are SwiftUI, which draws them at the medium scale.
- **The fix.** The group's symbols now draw at the large scale, centred as a UIKit button centres them. **Group icons are about 1.3 times larger than before at the same size;** to keep the old look, use about three quarters of the old size. The icon keeps its layout box, so the larger glyph draws into the button's padding. An icon-only group button is now square, its side the icon plus its larger padding pair and never below `minHeight`, so a round one is a circle. macOS is unchanged: there `CNButton` and the group already draw symbols the same way.

### Fixed — a right-to-left `CNAlert` could first appear left to right (#237)
- **The bug.** On a physical iPhone on iOS 27, a right-to-left `CNAlert` first appeared left to right and switched to right to left at the first touch. We couldn't reproduce it on the iOS 27.0 and 27.1 simulators, where it was right to left from the first frame.
- **The fix.** The alert and the action sheet apply their direction again as they appear, to every view in them except text fields. Checked on a physical iOS 27 iPhone by the reporter, and on the iOS 27.0 simulator for both the alert and the action sheet: right to left from the first frame, as before.

### Fixed — internal
- A module-wide `AnyShapeStyle` type in the iOS code hid SwiftUI's own and recursed when used. It is gone. No visible change.

Thanks to @Ashhad08 for all four reports and their fixes (#234, #236, #238, #240).

## 2.20.1

> Flutter content painted after a `LiquidGlassContainer`, like a snack bar sliding through it, is no longer lighter just past the glass's edge on iOS (#229). The glass no longer takes the taps meant for the native controls under it.

### Fixed — a lighter band past the glass's edge (#229)
- **The bug.** A Flutter widget painted after a `LiquidGlassContainer`, such as a snack bar in an `OverlayEntry`, was lighter just past the edge of the glass, with a hard line at the edge. As a snack bar slid out through a floating glass bar, a light line ran across it.
- **Why.** On iOS the glass draws its glow about 24 points past its shape, past the bounds of its native view. Flutter draws what it paints after a native view above that view only inside the view's bounds. Past them, the glow lay over that content.
- **The fix.** The native view now reaches 24 points past the glass on each side, with the glass inset by as much, as on macOS. The glow stays inside the view, so later content is drawn over all of it. The glass's own size and layout are unchanged. On the iPhone 17 Pro simulator (iOS 26.2), a dark snack bar crossing the glass's edge was up to 11 levels lighter just past the edge in every frame. Now it is the same colour on both sides, and the glass at rest is pixel-identical to 2.20.0.
- **Clips around the glass.** A clip around the container that ends at the child's edges, such as a `ClipRect`, now clips the glow and shadow too, as on macOS. Before, the engine skipped such a clip because it covered the whole native view. To clip the child's content, put the clip inside, around the child.

### Fixed — the glass took the taps meant for native controls under it
- **The bug.** Flutter wraps each native view in views that take every touch inside its bounds. A native control painted before a `LiquidGlassContainer`, such as a `CNButton` under or beside it, didn't get the taps where the glass's native view covered it. With the larger view above, that would have been a 24-point strip around every glass.
- **The fix.** Unless the glass is interactive, its native view now passes every touch through to the views under it, as it already did on macOS. Flutter content gets the touches as before. On the simulator, real taps on a `CNButton` 8 points above a glass bar all register, as do taps on the Flutter and native buttons inside the glass and drags that start on the glass.
- **Interactive glass.** `LiquidGlassConfig(interactive: true)` takes touches on its shape, so its native view keeps to the shape, as before. On interactive glass, Flutter content crossing the glass's edge still shows the glow's edge.

Thanks to @Ashhad08 for the report, with the measurements and the fix for the band (#230).

## 2.20.0

> A pressed `CNTabRail` shows every item's name under its icon, as the iOS 27.1 system vertical tab bar does, at any text size (#227). `CNFoldable` no longer loses the hinge and the reserved regions after a cold launch (#226).

### Added — names on the pressed `CNTabRail` (#227)
- **Why.** The rail style shows icons only. At the default text size nothing named an item, so a sighted user could only find out what an icon meant by tapping it. The name showed only at accessibility text sizes, in the Large Content Viewer.
- **What the system does.** On iPhone Duo, the system vertical tab bar grows while it is pressed and shows every item's name under its icon until the finger lifts. It does this from the moment of the touch, at every text size.
- **What the rail does now.** The same. While pressed, the rail grows around its centre, from 54 to 77 points wide, and every item shows its name under its icon at the system tab bar's label size. The item under the finger is tinted, and the names follow the finger as it slides from item to item. On release the rail shrinks back and selects the item. The sizes and timing were measured against the system bar on the iPhone Duo simulator.
- **Over the content.** The grown rail draws past its own box, over what is beside it, as the system bar does. Its layout box, `CNTabRail.railWidth` and `railHeight`, is unchanged.
- **Turning it off.** `showsLabelsWhilePressed: false` keeps the old behaviour, where a press only moves the highlight. `CNTabScaffold`'s rail uses the default.
- **Where.** iOS. On macOS the rail is a native sidebar, and each item's label is its tooltip, as before.

### Fixed — a pressed rail item blanked for a few frames
- **The bug.** When a press moved the rail's highlight, the icon of the item it left disappeared for a few frames and faded back in.
- **What changed.** Recordings frame by frame pinned it to how an item's tint changed. The untinted icons were drawn in `.primary`; drawn in the label colour, the tint changes smoothly and nothing blanks. The highlight is now one capsule that slides from item to item, instead of one per item handed over with `matchedGeometryEffect`. As on the system bar, a press changes only the tint, and an item's icon changes to its selected icon when the item is selected.

### Fixed — `CNFoldable` lost the hinge and the regions after a cold launch (#226)
- **The bug.** With `CNFoldable.start()` called early, as before `runApp`, the state could end up with no hinge and no reserved regions on a closed iPhone Duo. It stayed that way until the phone was rotated, opened or closed.
- **Why.** The native side answers `start` straight away, with a snapshot taken before its tracking view has read the hinge and the regions, and sends the full state a moment later. The answer could arrive after the full state and overwrite it with the older snapshot. Nothing corrected it, because the native side doesn't send a state equal to the last one it sent.
- **The fix.** The answer to `start` is applied only if no newer state arrived while it was on its way. On the iPhone Duo simulator, the old code overwrote a newer state on every cold launch, and once out of four the state stayed wrong. With the fix, a run with the debugger attached and five cold launches all ended with the hinge and both regions.

Thanks to @safrah-admin for both reports, with the root cause and a fix for #226.

## 2.19.0

> `CNPopover.show` can set the rows' font, add padding around the content and open already scrolled to the checked row, and its rows follow a right-to-left app (#223).

### Added — row font, content padding and scroll to the checked row in `CNPopover` (#223)
- **Why.** A popover's rows always used the system font, so in an app with its own font (an Arabic UI, say) the popover stood out. A rows-only popover had no space above its first row or below its last one. A long single-choice list, such as 68 years, always opened at the top, with the checked row out of view.
- **Row font.** `rowFontFamily`, `rowFontSize` and `rowFontWeight` set the font of the rows' titles. A family can be one declared under `fonts:` in `pubspec.yaml`, as with `CNPopupMenuButton.itemLabelFontFamily`. Titles keep following Dynamic Type. Subtitles and trailing text take the family at their own sizes. Without a family, the size and weight apply to the system font.
- **Content padding.** `contentPadding` adds space around the whole content, inside the popover's edges, and the popover grows by it. Use `EdgeInsets` or `EdgeInsetsDirectional`; start and end follow the text direction.
- **Scroll to the checked row.** With `scrollToSelectedItem: true`, a popover whose rows don't all fit opens with its first checked row in the middle. The position is set before the first frame, so nothing is seen to scroll as the popover opens. A recording of it opening on iOS 27 shows 2015 centred in the first frame, while the popover is still growing.
- **Right to left.** The rows now follow the ambient `Directionality`, as the arrow edge already did. In a right-to-left app the titles align right and the checkmark and icons move to the other side. There is no new parameter.
- **Where.** iOS and macOS. Off Apple platforms the Cupertino popup takes the font, the padding (in place of its own 12 points above and below) and `scrollToSelectedItem` as well. Without the new arguments a popover looks as before.

Thanks to @Ashhad08 for the request and the implementation.

## 2.18.1

> On macOS, selecting a sidebar row no longer selects a section header with it, so the row's highlight keeps its four rounded corners (#221).

### Fixed — a macOS sidebar selected a section header with a row (#221)
- **The bug.** In `CNSidebar`, the macOS `CNTabRail` and `CNTabBarNative`'s window sidebar, selecting the first row also selected the first section's header, and selecting the second row selected the second section's header. AppKit drew one highlight across both, so the first row's highlight had square top corners. In a sidebar with titled sections, the header was drawn selected too.
- **Why.** Each row is tagged with its index, and each section had an integer id counting from zero. SwiftUI also tags a section with its id, so the selection of row `n` matched section `n` as well.
- **The fix.** Sections now have ids of their own type, which never match a row's index. Row indices, `selectedIndex` and the callbacks are unchanged.

Thanks to @kjm0202 for finding it, tracing it with Accessibility Inspector and sending the fix.

## 2.18.0

> `CNSymbol.weight` draws an SF Symbol at a font weight, in every component that takes a `CNSymbol`, on iOS and macOS (#218).

### Added — `CNSymbol.weight` (#218)
- **Why.** `CNSymbol` took a size but no weight, so a symbol couldn't match the text beside it or the system's own symbols. A glass back button with `CNSymbol('chevron.backward', size: 17)` drew a thinner chevron than the system back button, which is semibold.
- **What it does.** `CNSymbol('chevron.backward', size: 17, weight: CNSymbolWeight.semibold)`. `CNSymbolWeight` has the system's nine weights, from `ultraLight` to `black`. Without a weight a symbol is drawn as before.
- **Where.** Every component that takes a `CNSymbol`:
  - buttons, glass button groups and icons;
  - menu and popup items, segmented controls and tab bars;
  - `CNTabBarNative` (its tabs, list rows and bottom accessory), `CNSidebar` and `CNTabRail`;
  - toolbars, search bars, `CNNativeSheet` and `CNPopover`.
- **How.** On iOS a symbol image takes the weight in its symbol configuration, and a SwiftUI one through its font weight (iOS 16 and later). macOS does the same with `NSImage.SymbolConfiguration`.
- **`CNTabBarNative`.** A tab with a weight gets its symbol as an image drawn at that weight, in the tab bar's filled variant as a plain tab does. A tab without a weight is unchanged.

Thanks to @IzLionel for asking for it.

## 2.17.1

> `CNSwitch` and `CNStepper` stay centred on their rows in a scrolling list, after a fling or a slow scroll (#218).

### Fixed — `CNSwitch` and `CNStepper` drawn off their row in a scrolling list (#218)
- **The bug.** In a list that runs under the status bar or the home indicator, a switch could come to rest 17 pt above its row, or up to 40 pt below it, after a fast fling or a slow scroll, and it could stay off while the list scrolled on. The text in the row stayed in place. A `CNStepper` did the same.
- **Why.** UIKit works out a native view's safe area when it lays the view out, from where the view is at that moment. Flutter moves its native views without that layout, so a switch laid out while it was passing the home indicator kept that 34 pt inset after it scrolled up, and SwiftUI centred it in the 10 pt left of its 44 pt. Near the top it took the status bar's 62 pt instead.
- **The fix.** Both controls ignore the safe area entirely, as the package's other SwiftUI controls already did. The stepper needed more: the system stepper draws itself through a SwiftUI host of its own, which UIKit gives the same stale inset. Both controls now sit in a container that gives everything inside it no safe area. `CNSlider`, `CNSegmentedControl` and `CNButton` were not affected.

Thanks to @IzLionel for the detailed report and for pointing at the safe area.

## 2.17.0

> `CNTabBarNative.setHidden` hides the tab bar for a page that should have the whole screen, and shows it again (#215).

### Added — `CNTabBarNative.setHidden` and `isHidden` (#215)
- **Why.** Flutter pushes its pages inside the one Flutter view, so in root mode the bar can't see them and stayed on screen for every route, full-screen ones too (an image viewer, a `fullscreenDialog`). The only way around it was `disable()` and `enable()`, which swap the window's root in the middle of the page's transition.
- **What it does.** `setHidden(true)` hides the bar, as `hidesBottomBarWhenPushed` does in UIKit, and `setHidden(false)` shows it again. It animates (pass `animated: false` not to), the bottom accessory goes with it, and on iPhone Duo the system vertical bar does too. While it's hidden, Flutter's bottom padding leaves them out in every tab, so a `SafeArea` reaches the home indicator. `enable()` shows the bar again. Call it from a `NavigatorObserver` for the routes that ask for it; the README has one.
- **macOS.** The sidebar collapses, and on `setHidden(false)` expands again only if `setHidden` collapsed it, so a sidebar the user closed stays closed.

Thanks to @LucasLau00 for asking for it, with the API.

## 2.16.2

> In root mode, `CNTabBarNative` keeps the Flutter content live when more than one tab shows it, and shows it from the first frame (#215).

### Fixed — Flutter content froze in root mode with more than one Flutter tab, and was blank at launch (#215)
- **The bug.** In root mode, every tab without a `nativeList` or search role shows the app's Flutter view, which moves into whichever of those tabs is selected. When it moved between two Flutter tabs, UIKit told the Flutter view controller it had disappeared after it had already appeared in the new tab, and Flutter stopped drawing to the screen: after a few switches the selected tab showed a frozen frame while the app kept running. The same happened at launch, for the swap of the window's root, so the first tab was blank or showed the frame from before `enable()` until you switched away and back. On iOS&nbsp;26.2 the app could stay frozen even after `disable()`.
- **The fix.** The tabs no longer pass their appearance on to the Flutter view controller. It hears that it appeared when its view comes on screen in a tab, and that it disappeared only when no Flutter tab is on screen any more (a native tab is selected, or the bar is turned off). Moving between Flutter tabs tells it nothing, so it keeps drawing.
- **Also fixed.** At launch, Flutter's bottom padding left out the tab bar (34 instead of 83 points on an iPhone&nbsp;17&nbsp;Pro) until the first tab switch, so content in a `SafeArea` moved the first time you changed tabs. It includes the bar from the first frame now, as in the other tabs.

Thanks to @LucasLau00 for the report and the sample, and for pointing at where the Flutter view moves between the tabs.

## 2.16.1

> A `previewBuilder` preview no longer falls back to the child at random (#213). Content painted after a native view inside a clip (an `AppBar`, a scroll view, a row of chips) stays on screen while its page slides (#205). A `CNGlassButtonGroup` under a modal no longer plays its press when the barrier over it is tapped (#124).

### Fixed — `previewBuilder` randomly lifted the child instead (#213)
- **The bug.** The `previewBuilder` widget is built and drawn off screen when a finger goes down, then sent to the native side. On a slower phone that took longer than UIKit waits before it asks for the preview, so the preview fell back to a picture of the child. It happened at random from one press to the next.
- **The fix.** When the picture isn't there yet, the preview starts as the child and turns into the `previewBuilder` widget, at its size, when the picture comes in. The pictures are sent as raw pixels instead of PNG, so they come in sooner, and a picture that comes in after the menu closed is dropped, so the next press doesn't start with it.

### Fixed — content after a native view inside a clip went missing during push, pop and back swipe (#205)
- **The bug.** 2.14.1 keeps content painted after a native view on screen while its page slides over a page with native views. Inside a clip, that stopped working: Material's `AppBar` clips its toolbar, `ListView` and `SingleChildScrollView` clip by default, and a horizontally scrolling row of chips has to keep its clip. During a push, a pop or a back swipe, a title between an app bar's native back button and its actions, or the list under a row of native chips, was covered by a block in the page's colour. At the end of a back swipe, a strip of the sliding page's app bar left of its back button went missing too.
- **The fix.** While a native view bridges (its page slides over or under one with native views, or it is in a sheet or dialog over two or more), an empty native view that covers the screen goes right before it. The engine measures a native view without its clips, and everything painted after it touches it, so all of it is drawn above the native views under it. The empty view shows nothing, takes no touches (taps reach the native views under it, as before) and is hidden from VoiceOver. It is created the first time it's needed and kept until its widget goes. You no longer need `clipBehavior: Clip.none` as a workaround.

### Fixed — `CNGlassButtonGroup` under a modal played its press when the barrier was tapped (#124)
- **The bug.** 2.14.2 stops native views from taking taps through a modal's barrier. A `CNGlassButtonGroup` the dialog doesn't cover didn't run its callback, but it still played its press: iOS 26's interactive glass reacts to touches its view never gets.
- **The fix.** While a modal is above it, the group's glass isn't interactive either. The same goes for `LiquidGlassContainer` with `interactive: true`, a `CNButton` with `glassEffectUnionId` and `glassEffectInteractive: true`, and `CNTabRail`. Nothing changes at rest.

Thanks to @MarnoDev for the root cause in #213, to @LucasLau00 for the clip cases and the sample in #205 and the group case in #124, and to @Ashhad08 for tracing the `AppBar` clip.

## 2.16.0

> The widgets follow the theme of an app built on `cupertino_ui` or `material_ui`, as well as one built on Flutter's own `cupertino.dart` and `material.dart` (#211). Their fallbacks no longer throw in such an app, and `CNPopupGesture` no longer throws in a `CupertinoApp`.

### Fixed — the theme of an app built on `cupertino_ui` or `material_ui` (#211)
- **The bug.** Since Flutter 3.47, an app can build on the `cupertino_ui` and `material_ui` packages instead of Flutter's own libraries, which Flutter 3.50 deprecates. From `cupertino_ui` 0.0.2 on, the two have separate copies of `CupertinoTheme`, so a theme set through one isn't found through the other. The widgets read only Flutter's, so in such an app they were light with system blue, whatever the app's brightness and tint.
- **The fix.** The widgets read the nearest Cupertino theme from either library: the brightness and tint they send to their native views, the colors they resolve, and Material's theme for the Material fallback of `CNButton`. A theme of the other kind set lower in the tree wins, as a nested theme does. A dynamic color from one library in a theme from the other is resolved too: Flutter's `CupertinoColors.systemRed` in a `cupertino_ui` dark theme gives the dark red.
- **No new minimum.** The package now depends on `cupertino_ui: '>=0.0.1 <2.0.0'`. Below Flutter 3.44 pub picks 0.0.1, which re-exports Flutter's library, so nothing changes there. Apps built on Flutter's libraries behave as before.

### Fixed — fallbacks threw in an app built on `cupertino_ui`
Off Apple platforms and below iOS&nbsp;26, the widgets fall back to Flutter's own Cupertino widgets. A `CupertinoTabBar`, `CupertinoDatePicker`, `CupertinoAlertDialog` or the colour well's sheet looks up Flutter's `CupertinoLocalizations`, which an app built on `cupertino_ui` doesn't register, so they threw. The fallbacks and the sheets they open now get the app's theme, and the default English localizations when the app has none of Flutter's. For localized labels there, add `GlobalCupertinoLocalizations.delegate` from `flutter_localizations` to the app's `localizationsDelegates`.

### Fixed — `CNPopupGesture` threw in a `CupertinoApp`
A long press looked up Material localizations for the barrier's label, which no `CupertinoApp` has, so the menu didn't open and a "No MaterialLocalizations found" error was thrown. It now falls back to the Cupertino label.

Thanks to @EssamGT for finding the theme gap and for PR #211.

## 2.15.0

> `CNContextMenu.previewBuilder` lifts a different widget than the child, as Photos lifts the whole photo from a square thumbnail (#209). A child under `showsPreview` now gets the same constraints as without it.

### Added — `CNContextMenu.previewBuilder` and `previewSize` (#209)
- **What it does.** With `showsPreview: true` on iOS, a long press lifts the child, which then turns into the widget `previewBuilder` returns, above the blurred screen. It turns back into the child when the menu closes. This is UIKit's own preview controller (`UIContextMenuConfiguration.previewProvider`), the same morph as Photos and Messages.
- **Corners.** `previewCornerRadius` applies to the new widget too. Tested from 4 to 28 pt; the system doesn't round it further.
- **Size.** `previewSize` sets the widget's size. Without it, the widget takes its own size, no wider than the screen less 16 on each side and no taller than two thirds of the screen.
- **How it's built.** It is built in the menu's context, so it sees the same theme and inherited state as the child, with no safe-area padding or keyboard insets: a `GridView` or `ListView` inside isn't pushed down by the status bar. It is built off screen when a finger goes down and sent as a picture. If it repaints while the menu is up, for example when an image it shows comes in, the picture is sent again. It doesn't take taps, and native views inside it, such as other CN widgets, aren't in the picture.
- **Default.** Null, so the child itself lifts, as before. iOS only: macOS menus have no preview.

### Fixed — the child under `showsPreview` was laid out loosely
With `showsPreview: true` the child sat in a `Stack`, whose loose constraints let it shrink to its content: a card in an `Expanded`, or in a `SizedBox` with a set size, could come out only as wide as its text. The child now gets the same constraints as without a preview.

Thanks to @MarnoDev for the request and the clear spec in #209.

## 2.14.2

> Native views no longer react to taps on a modal's barrier over them, so a glass button left on screen under a dialog doesn't glow, or flash a box, when the barrier is tapped (#124).

### Fixed — native views took taps through a modal's barrier (#124)
- **The bug.** A sheet's or dialog's barrier keeps taps from the Flutter widgets under it, but a native view still got the taps over it. A glass `CNButton` the dialog doesn't cover stays on screen, with the default `autoHideOnModal` too. A tap on the barrier over it set off its press glow, which grows past the button's bounds, where the barrier doesn't dim it, so a lighter box flashed around the dimmed button.
- **The fix.** While a modal is above its route, every CN widget's native view stops taking touches on iOS, and the barrier gets the taps instead. Nothing in the widget tree changes, so no view is created again. Views inside the modal keep working.

### Fixed — glow under a dialog as it fades in (#124)
A glass widget's glow is cut where a dialog lies over it. It was cut in the dialog's shape from the dialog's first frame, while the dialog was still clear, so the press glow of the button that opened it ended in a hard edge there. The glow under a dialog now fades as the dialog does. Sheets come in opaque and are cut as before.

### Known limit
For the first few frames of a dialog's fade, the press of the tap that opened it is still shrinking back past the button's bounds, and the barrier dims only the part inside them, about 50 ms.

Thanks to @LucasLau00 for reopening #124 with a precise report and video.

## 2.14.1

> Flutter content painted after a native view no longer disappears while a page slides in or out over a page with two or more live native views, or while you swipe back (#205). The same fix keeps content between native views painted in sheets and dialogs that hold more than one.

### Fixed — content missing during a push, a pop or a back swipe (#205)
- **The bug.** A `CupertinoPageRoute` or `MaterialPageRoute` shows the page under it while it slides in or out. When that page kept two or more native views live (a `CNTabBar` with `autoHideOnPageTransition: false` and a `CNPopupMenuButton` with `autoHideOnModal: false`, say), the Flutter content the new page painted after one of its own native views wasn't painted for the whole transition. In an app this looked like a blink on every push and pop. It's the engine behaviour behind #192. `CNSliceBridge` already handled it in sheets and dialogs but stayed off in opaque routes.
- **The fix.** A native view in an opaque route now bridges while its route, or the route over it, is moving: during a push, a pop, and a back swipe while your finger is down. At rest nothing changes.
- **Cost.** While bridging, the engine draws one extra overlay per native view on the moving page, only for the length of the transition.

### Fixed — content between native views in a sheet or dialog (#205)
Since 2.12.0, a sheet or dialog over two or more live native views kept the content after its **last** native view painted, but content after an earlier one could still be missing, even at rest. The draw the bridge places after each native view is painted while the sheet is still below the screen, and then moves with the sheet without being painted again. It now reaches far enough past the screen to cover it wherever the sheet or page moves.

Thanks to @Ashhad08 for the report and PR #206. It ships with one change: the draw after each native view reaches two screen lengths past the screen. Without that, a pushed page with more than one native view still lost content during the push.

## 2.14.0

> `CNScrollEdgeEffect.onAppearanceChanged` reports the band's light or dark appearance, so Flutter content in the band can match it (#199). An explicit `CNGlassButtonGroup.spacingForGlass` below `spacing` now keeps the buttons apart, and a change of `axis`, `spacing` or `spacingForGlass` reaches a group that is already up (#201). A `CNGlassButtonGroup` in the window's right safe-area inset stays centred in its frame (#198).

### Added — `CNScrollEdgeEffect.onAppearanceChanged` (#199)
- Over dark content iOS 26 draws a soft band dark and switches the native content in it, such as a navigation bar's title, to its dark appearance. Flutter content in the band can't follow that by itself. The new callback reports the band's `Brightness`: once when the effect starts, then on each switch.
- A `hard` band, and the opaque band shown with Reduce Transparency, is the page's colour, so it stays light on a light page.
- iOS 27 doesn't switch the band, not even a `soft` one, and keeps the status bar dark over it too. The callback then reports `light` once.
- iOS only. Where the native effect isn't drawn, the callback isn't called.

### Fixed — `CNGlassButtonGroup.spacingForGlass` (#201)
- **An explicit value below `spacing` is used as is.** Before, a horizontal group of 2+ buttons always used at least 80, so its buttons always merged into one shape. Now `spacing: 14, spacingForGlass: 10` gives two capsules, which blend only when they come closer than 10.
- **A value at or above `spacing` on a horizontal group of 2+ buttons still uses at least 80.** A smaller blend distance pinches the merged glass between the buttons. The example's `spacingForGlass: 40` looks the same as before.
- **`spacingForGlass` is now `double?` and null by default.** Null keeps the old defaults: 80 for a horizontal group of 2+ buttons, 40 for any other group. Code that only passes a value needs no change. Code that reads the field as a `double` needs a null check.
- **Changes reach a group that is already up.** A change of `axis`, `spacing` or `spacingForGlass` was only recorded on the Dart side, so the native group kept the layout it was created with. It is now sent to the iOS and macOS views, and the group updates in place.

### Fixed — `CNGlassButtonGroup` off-centre in the safe-area inset (#198)
A group in the window's right safe-area inset could be laid out against the narrower safe area, so its glass sat left of the frame Flutter gave it: 22 pt left in iPhone Duo's 84 pt system strip, in portrait and landscape. Its SwiftUI host now ignores the window's safe area, as `CNButton`'s has since #184. iOS only.

Thanks to:
- @LucasLau00, for the report in #198;
- @Ashhad08, for #199 and #201 and PRs #200 and #202. Both ship with changes:
  - #200 also reports the starting appearance, so content keeps up when the effect is created again.
  - #202 keeps the 80 pt floor when `spacingForGlass` merges a horizontal group, and adds the layout update.

## 2.13.0

> `CNScrollEdgeEffect` follows the system's own style by default: soft on iOS 26, hard on iOS 27, like the native bars around it (#195).

### Changed — `CNScrollEdgeEffect` uses the system's style by default (#195)
- **New `CNScrollEdgeStyle.automatic`**, now the default for `CNScrollEdgeEffect` and so for `CNTabScaffold.bottomScrollEdgeEffect`. It is UIKit's own default for `UIScrollEdgeEffect.Style`, which picks the style for the iOS version.
- **iOS 26:** no visible change. `automatic` looks exactly like `soft` did, which was the default before.
- **iOS 27:** the default effect is now hard, like native scroll views and bars. Before, it was always soft there.
- **`soft` and `hard`** still set a style, so apps that pass one see no change. A change from `soft` or `hard` back to `automatic` while the view is up applies at once.
- If your code switches over `CNScrollEdgeStyle` exhaustively, add a case for `automatic`.

Thanks to @Ashhad08, for the report and PR #196, which ships with one change: `automatic` is now set on the native view instead of being left out, so a change back to it while the view is up applies too.

## 2.12.0

> Flutter content that a sheet or dialog draws after one of its own CN widgets stays painted while CN widgets are live under it (#192). `CNSearchBar` gets `maxLength`, `inputFormatters`, `autofocus` on a bar that is open from the start, and `CNSearchBarFormField` (#192). `CNGlassButtonGroup` follows a change in its number of buttons and keeps room for a badge only when it has one (#190).

### Fixed — content under a native view in a sheet or dialog wasn't painted (#192)
With two or more CN widgets live under a sheet or dialog (a `CNTabBar` and a `CNSwitch` with `autoHideOnModal: false`, say), Flutter content that the modal drew after one of its own CN widgets could disappear. Two examples: a Save button under a focused `CNSearchBar` in a sheet, and text under a glass `CNButton` in a dialog. The content was laid out and took taps, but wasn't painted.
- **Cause.** On iOS, Flutter puts the content painted after each native view into an overlay. The overlay is sized to the box around the places where that content touches native views, and the box is cut out of the layer beneath for the rest of the frame. The modal's barrier touches every live native view under it, so its box spans from the top one to the bottom one. Content painted after the modal's native view that touches no native view goes to the layer beneath, inside that box, and was cut out. The keyboard only mattered because it moves the sheet's content up, off the tab bar.
- **Fix.** It applies to every iOS native view of the package that is in a modal route showing the page under it, while two or more of them are live in other routes. The view draws a hairline just outside the screen right after itself (outside its own clip), and draws it again from the route's overlay. No pixel on screen changes. The draw touches the native views below, so the content after it gets an overlay and is painted. Nothing is created again, and the tab bar keeps `autoHideOnModal: false`.
- **Limit.** Some modals clip their own content, for example a dialog card in a `ClipRRect`. There, content between two native views inside the clip can still disappear when no live native view sits under the clip. Content after the last native view is fine.

### Added — `CNSearchBar` input limits and `CNSearchBarFormField` (#192)
- **`maxLength`:** the longest text, counted in characters as the user sees them.
  - On iOS 26, the native field cuts the text as it changes, before it is reported. `initialText` and `setText` are cut too.
  - The bar drawn in Flutter applies it the way its text field does.
  - On macOS, the text is cut right after the change.
- **`inputFormatters`:** run on every change, before `onChanged`. A native bar runs them in Dart and sends the formatted text back to the field, so a rejected character may show for a frame.
- **`CNSearchBarFormField`:** a `FormField<String>` around the bar, with `validator`, `autovalidateMode`, `onSaved`, `initialValue`, `enabled`, `restorationId` and `reset`. By default it isn't expandable and has no Cancel button. Like the system search field, it has no error state: `validate` returns whether the field is valid, and the app shows any message itself.

### Fixed — `autofocus` on a bar that is open from the start (#192)
`autofocus` applied only when the bar expanded. Now a bar created open (`expandable: false` or `initiallyExpanded: true`) takes the focus when it first shows, also in a sheet as it slides up. A view created again later, after a modal, doesn't take the focus again. The field of the bar drawn in Flutter gets `autofocus` too.

### Fixed — `CNGlassButtonGroup` after its button count changes, and badge room (#190)
- A group that stayed mounted while its number of buttons changed kept drawing them in its old width on iOS: centred in that width and past the group's frame. The SwiftUI hosting view's edge constraints had the same priority as its own size; they now have a higher one.
- The group always kept 6 pt on its right for a badge, so a right-aligned group without badges ended 6 pt short of its edge. Now the room is kept only while a button shows a badge, in the Dart width and in the iOS and macOS hosting views.

Thanks to:
- @FaaizParacha, for the report;
- @Ashhad08, for narrowing #192 down and for PR #193 (its search bar changes ship as they are; its `CNTabBar` change is replaced by the fix above);
- @peazz, for the report and PR #191, which ships as it is.

### Checked
- **#192**, on the iOS 26.2 simulator (iPhone 17 Pro Max). The page is a `CNTabScaffold` with a `CNTabBar`, a `CNSegmentedControl`, a `CNSwitch` and a popup, all with `autoHideOnModal: false` (example: `issue192_search_bar_sheet_paint_test.dart`).
  - Before: with the keyboard up, the red bar and Save under the sheet's `CNSearchBar` weren't painted, and neither was the red bar under a glass button in a dialog. The page was fine with only the tab bar, with only the host views, or with the tab bar set to `autoHideOnModal: true`.
  - Now both are painted with `showModalBottomSheet` and with `showCupertinoSheet`, in a plain and in a clipped dialog, and with content between two native views in the sheet and in the plain dialog. The dialog check also passes on iOS 26.0 and 27.0.
  - With `autofocus: true` alone, the keyboard comes up as the sheet opens. With `maxLength: 10`, "Porsche 911" opens as "Porsche 91", and typing "ABC" after "Porsche " (through the field's `insertText`) shows "Porsche AB".
- **#190**, on the iOS 26.2 simulator, with the page from #191 (example: `issue190_glass_button_group_resize_test.dart`).
  - Before: going from 3 buttons to 1 drew the glass outside its frame, and so did going from 1 to 2 and from 2 to 1 with a badge.
  - Now the glass fills its frame at every step, and without a badge the right group lines up with its edge. macOS 27.2 shows the same for the steps without a badge.
- 750 tests pass. `flutter analyze` is clean with Flutter 3.44, and on `lib` with 3.38 and 3.50. The Swift sources typecheck against the iOS 26.0 SDK. pana gives 160/160 with Flutter 3.50 and 3.38.

## 2.11.0

> `CNButtonConfig.appearance` keeps a glass `CNButton` light or dark, as `LiquidGlassConfig.appearance` does for a container (#187). A Material dropdown or popup menu no longer hides every `autoHideOnModal` widget on the page (#188).

### Added — a fixed light or dark look for `CNButton` (#187)
- `CNButtonConfig.appearance` (`CNGlassAppearance.adaptive`, `.light`, `.dark`; also on `CNButton.icon`). The default, `adaptive`, follows the app's brightness as before. `light` keeps the button light in a dark app, and `dark` keeps it dark in a light app. For the glass styles that is the glass, for the other styles their system colours. It applies to the UIKit button and to the SwiftUI one (`glassEffectUnionId`, `glassEffectId`) on iOS, and to the `NSButton` on macOS.
- The label follows the look: with `light` it takes `labelColorLight` (#153), with `dark` `labelColorDark`.
- The iOS 26 limit from #165 applies to buttons too. On iOS 26.0 and 26.2 the system switches glass under about 65 pt on its shorter side by itself: a 44 pt `light` button turns dark while near-black content is behind it, and its label turns with it, and a `dark` button turns light over near-white content. No public API stops this. A button with `minHeight: 66` or more keeps its look over any content (64 pt still switches). iOS 27 and macOS keep the look at any size.

### Fixed — a dropdown or popup menu hid every `autoHideOnModal` widget (#188)
While a Material `DropdownButton` or `PopupMenuButton` menu was open, every CN widget with `autoHideOnModal: true` was removed, app bar buttons the menu doesn't come near included. Since #149 a sheet or a dialog hides only the widgets it covers, but these menus were measured as the whole screen. Their route page starts with a `LayoutBuilder` as big as the screen, and the measure didn't see through it. It now does, so a menu counts as its own bounds. A route of your own whose page starts with a `LayoutBuilder` is measured right too.
- The `LayoutBuilder` is matched by its public type, not by its class name, which an app built with `--obfuscate` renames. For the same reason `CNTabBarRouteObserver` now matches `CupertinoSheetRoute` and `ModalBottomSheetRoute` by type, so the tab bar hides under these sheets in an obfuscated app too. Sheet routes of other packages are still matched by a name containing `Sheet`, which only works without obfuscation.

Thanks to @LucasLau00 for the report and the diagnosis, and to @Ashhad08 for the request.

### Also
- @enesgunumdogdu joins the contributors in the README.

### Checked
- #187, with glass buttons over white, 30 % grey, black and a dark gradient, in a light and a dark app (example: `issue187_button_glass_appearance_test.dart`). On iOS 26.0 and 26.2 (iPhone 17 Pro and 17 Pro Max simulators), over the grey in the dark app `light` buttons are light with the light label while `adaptive` is dark; over black every 44 pt button is dark, and a 72 pt or 66 pt `light` button stays light; 64 pt switches. On iOS 27.0 (iPhone 17 simulator) and macOS 27.2, every button keeps its look over every section.
- #188, with glass `CNButton`s in a Material app bar and a dropdown, a popup menu, a small sheet and a dialog below (example: `issue188_dropdown_modal_rect_test.dart`). On the iOS 27.0 simulator the dropdown and the popup menu were measured as the full 402 × 874 screen and both app bar buttons were removed. Now they are measured as the menus (122 × 208 and 168 × 112) and the buttons stay, as with the sheet and the dialog. In a test on Flutter 3.44, dialogs, action sheets, a picker popup, `showMenu`, the date and time pickers and the Cupertino sheet are measured as their own bounds too.
- The Swift sources typecheck against the iOS 26.0 SDK.

## 2.10.2

> A `CNSearchBar`, a glass `CNButton` with a glass effect id and a `CNFloatingIsland` are drawn where Flutter puts them, also when they reach into the home-indicator area, the status bar or the keyboard (#184).

### Fixed — `CNSearchBar` drawn a few points off in a bottom sheet (#184)
On some opens of a modal bottom sheet, a `CNSearchBar` was drawn about 5 pt higher inside its own frame, and stayed there until the sheet closed. The SwiftUI bar's `UIHostingController` took the window's safe area: when the platform view was laid out while overlapping the home indicator (the sheet sliding up) or the keyboard (the sheet sliding down), it inset the fixed-height bar by that overlap. The host now ignores safe areas (`safeAreaRegions = []`), as `CNGlassContainer`, the tab rail and the gauge already do, so the bar always fills the slot Flutter gives it.

### Fixed — the same for a glass `CNButton` and `CNFloatingIsland`
- A `CNButton` with `glassEffectUnionId` or `glassEffectId` (drawn by SwiftUI) was off-centre in its frame by half of its overlap with a safe area: 8 pt higher for a button whose lowest 16 pt are in the home-indicator area. Its host now ignores safe areas too.
- A `CNFloatingIsland` reaching into the status bar had its glass pill pushed down by the overlap, below its own content: 42 pt for an island 20 pt from the top of an iPhone 17 Pro. Its host now ignores safe areas.
- A bottom `CNFloatingIsland` whose content is the pill's height had its pill drawn 8 pt below its frame, wherever it was: the pill's stack added SwiftUI's default 8 pt spacing and an 8 pt spacer. The stack now has no spacing and the spacer no minimum length. An island with room to spare looks as before.

`CNSwitch`, `CNStepper` and `CNGlassButtonGroup` already kept their place.

Thanks to @FaaizParacha for the report and the diagnosis, and to @enesgunumdogdu for PR #185, which fixes the search bar and ships here as is.

### Checked
These checks use the iPhone 17 Pro simulator on iOS 26.0 and the iPhone 17 simulator on iOS 27.0, with a magenta outline drawn at each native view's Flutter frame (example: `issue184_search_bar_safe_area_test.dart`).
- A row with a 48 pt search bar, a switch, a stepper and a glass button whose lowest 16 pt are in the home-indicator area. Before (iOS 26.0), the search bar's and the button's hosts applied a 16 pt bottom inset and both were drawn 8.0 pt higher than their outline. Now they are centred (0.0 pt) on iOS 26.0 and 27.0, as in the same row in the middle of the screen.
- Three floating islands, at the top (42 pt in the status bar), in the middle and at the bottom (16 pt in the home-indicator area). Before (iOS 26.0), the top pill was 42 pt below its outline and the bottom one 8 pt below. Now each pill fills its outline on iOS 26.0 and 27.0.
- A sheet with a search bar and a button in its header, opened four times, each right after the last one closed, twice with the keyboard up: in place every time, before and after. As in the report, the sheet case doesn't happen on the simulator; it is the same cause.

## 2.10.1

> Full pub.dev analysis points again with Flutter 3.50. No change in behaviour.

### Fixed — 48 deprecation infos on Flutter 3.50
Flutter 3.50 deprecates `package:flutter/cupertino.dart` and `package:flutter/material.dart` in favour of the `cupertino_ui` and `material_ui` packages, so pub.dev's analysis, now on Flutter 3.50, reported each of the package's 48 imports and gave 40 of 50 static analysis points (150/160 in total, for earlier versions too).

The package keeps importing Flutter's own libraries, with the deprecation ignored on each import. The new packages need Flutter 3.47 and Dart 3.13, while this package supports Dart 3.9 and later. They are also separate copies of the widgets, so a theme set with Flutter's own `CupertinoApp`, as most apps have, isn't found by a widget that looks it up through `cupertino_ui`. The package will move once its minimum Flutter is past 3.47.

### Checked
- pana with Flutter 3.50.0: 160/160, static analysis 50/50.
- `flutter analyze lib` is clean with Flutter 3.38, 3.44, 3.47.9 and 3.50.0, and `dart format` with Dart 3.12 and 3.14.
- 728 tests pass.

## 2.10.0

> A right-to-left `CNPopupMenuButton` menu is laid out right to left from the first frame of its open animation (#178). A right-to-left button with an icon and no content padding keeps its label on one line (#179). `itemLabelFontFamily` gives the menu's item titles your font (#181).

### Added — a font family for the menu's item titles (#181)
- `CNPopupMenuButton.itemLabelFontFamily` (also on `.icon`): the font family of the menu's item and submenu titles, a pubspec font included. Null keeps the system font. Only the family changes: each title keeps the menu's size, Dynamic Type included, and weight, so the rows keep the system's layout. Subtitles and section titles keep the system font.
- A native iOS menu has no font setting, so the titles get the family once UIKit has made the menu's views, before the frame that first shows them. On macOS the `NSMenu` items take it at the menu's size. The fallback action sheet uses it for its item and submenu titles.

### Fixed — a right-to-left menu opened left to right, then jumped (#178)
Since 2.8.0 (#167) the menu of a button laid out right to left is mirrored when the system language is left to right. But UIKit adds the menu's views only after the menu is about to show, so they were found, and mirrored, only once the open animation had ended: the menu grew left to right for about a second, then jumped. Now the menu's views get the direction just before the frame that first shows them is drawn, so the menu is right to left from its first frame. Nothing outside the menu is changed.

### Fixed — a right-to-left label with an icon and no content padding wrapped (#179)
A shrink-wrapped `CNPopupMenuButton` with an icon and `contentPadding: EdgeInsetsDirectional.zero` (#169), laid out right to left, came out about a point too narrow, so its label wrapped onto a second line, cut at a small `height`. The width is now measured in the button's own direction, a width measured for one direction is no longer reused for the other, and the button itself takes the direction.

Thanks to @Ashhad08 for the three reports, with screenshots, recordings and repro apps, and for PR #180, which fixes all three; it ships here with one change to the #178 fix and macOS support for `itemLabelFontFamily`.

### Checked
These checks use the iPhone 17 Pro simulator on iOS 26.0 and the iPhone 17 simulator on iOS 27.0, with the system language in English.
- #178: recorded frame by frame, a right-to-left menu, from `Directionality` and from `textDirection`, is right to left from its first frame on iOS 26.0 and 27.0, with no jump. Before, it stayed left to right for about a second on iOS 26.0.
- #179: the six rows from the issue (right to left and left to right, with and without an icon or content padding, 22 and 44 pt) all show their label on one line on iOS 26.0 and 27.0. Before, the two right-to-left rows with an icon and no padding wrapped.
- #181: with Tajawal and with Georgia, item and submenu titles take the family, from the first frame, left to right and right to left, while the subtitle and the section title keep the system font. On macOS the menu's items were checked in the running app: the titles have the family at the menu's 13 pt, section headers and subtitles don't.
- The iOS sources typecheck against the iOS 26.0 SDK and the macOS ones against the current SDK, `flutter analyze` passes with Flutter 3.44 and 3.38, and 728 tests pass (5 new).

## 2.9.0

> `CNAccessibility.reduceTransparency` tells Flutter whether Reduce Transparency is on, and `CNScrollEdgeEffect.reduceTransparencyHeight` sets a shorter band for that mode (#176).

### Added — Reduce Transparency for Flutter (#176)
- `CNAccessibility.reduceTransparency`, a static `ValueListenable<bool>` for the whole app: true while Reduce Transparency is on (Settings › Accessibility › Display & Text Size on iOS, System Settings › Accessibility › Display on macOS). It follows changes while the app runs, with no platform view. Flutter's `MediaQuery` has no such flag, so an app that draws its own blur can now swap it for a solid colour. The value is read on first use; `await CNAccessibility.ensureInitialized()` before `runApp` has it on the first frame. It is always false on other platforms.
- `CNScrollEdgeEffect.reduceTransparencyHeight`: the band's height while Reduce Transparency is on, in place of `height`. iOS draws the effect as an opaque band in that mode, so a band sized for a soft blur behind a whole floating bar hides the content under the bar; a shorter one, such as the home indicator area, keeps it visible. 0 draws no effect in that mode. The native view follows the setting by itself, so a change while the app runs applies at once, and the view keeps the size of the taller band, so it doesn't resize.

### Fixed — the scroll edge effect's opaque band was 14 pt short on iOS 26
With Reduce Transparency on, iOS 26 drew `CNScrollEdgeEffect`'s band 14 pt shorter than its `height`, because the effect was shaped for the soft blur, which reaches past the band. The band now covers exactly `height` (or `reduceTransparencyHeight`) from the edge, on iOS 26 and 27. The soft effect is unchanged.

Thanks to @Ashhad08 for the request and its suggested shape.

### Checked
These checks use the iPhone 17 Pro simulator on iOS 26.0 and the iPhone 17 simulator on iOS 27.0, with Reduce Transparency switched on and off while the app runs.
- `CNAccessibility.reduceTransparency` has the setting at start and changes with it every time, on iOS 26.0 and 27.0.
- With a bottom effect as tall as a floating bar (106 pt) and `reduceTransparencyHeight: 34`, the opaque band measures 34 pt with the setting on, and the soft effect is back with it off, switching every time while the app runs. Without `reduceTransparencyHeight` the band covers the whole 106 pt; with 0 there is no band. Before the fix, the 34 pt band measured 20 pt on iOS 26.0.
- macOS: the Swift typechecks; the app wasn't run with the setting switched, since that switches it for the whole Mac.
- The iOS sources typecheck against the iOS 26.0 SDK, `flutter analyze` passes with Flutter 3.44 and 3.38, and 723 tests pass (9 new).

## 2.8.0

> A `CNPopupMenuButton` mounted again (a header swapped for a loading placeholder and back) now shows in its first frame instead of a few frames late (#166). Its menu follows Flutter's `Directionality` (#167), can mark the checked item with your own symbol (#168), and the button can drop its content insets (#169). `CNSearchBar` has its Liquid Glass shadow on iOS 26 (#170), an `initialText` (#170), its `placeholderColor` now reaches the placeholder (#171), and it follows `Directionality` and takes a label font (#173). `LiquidGlassConfig.appearance` keeps glass light or dark (#165).

### Behaviour changes
- `CNPopupMenuButton` and `CNPopupMenuButton.icon` follow the ambient `Directionality`, as the tab bar, segmented control, alert and action sheet have since 2.5.0. A menu opened in a direction different from the app's language is mirrored. Set `textDirection` to choose.
- `CNSearchBar` follows the ambient `Directionality` too. Set `textDirection` to choose.
- On iOS 26 and later, `CNSearchBar`'s glass casts the soft shadow of the system's glass controls. `showShadow: false` brings back the flat capsule.

### Fixed — a popup menu button mounted again was blank for a few frames (#166)

A header that is swapped for a loading placeholder and back mounts a new `CNPopupMenuButton` each time. Its place stayed empty for 2 to 3 frames while the Flutter content around it was already drawn, so with a reload after every sort change the button blinked. There were two causes:
- The button spent its first frame on an empty placeholder while it prepared its icons, even with none to prepare. It is now built in its first frame. Rendered custom icons and resolved image assets are cached, so a button built again has them at once.
- A new native view takes an asynchronous call to create, which costs about a frame more. Now a disposed button's native view is kept for 5 seconds, out of sight, and a button built again with the same configuration takes it over in its first frame. The label and the items can differ: they are set before the frame that shows the button. This is what keeping the header mounted under `Visibility(maintainState: true)` does, without the app doing it.

The menu's item labels are measured as button titles once the button is created, so a header back with the item just picked as its label starts at that label's width. Also fixed: the button's width measured right after a label change could be the old label's, which then made the new label wrap.

### Added — popup menus right to left (#167)
- `CNPopupMenuButton.textDirection` (also on `.icon`). Null takes the ambient `Directionality`, and a change reaches a button already on screen.
- iOS shows the menu in a view of its own on top of the window, which follows the app's language. When the menu opens in a direction different from the app's, its views get Flutter's direction: titles aligned right, and icons, checkmarks and submenu arrows on the other side. Rows it adds later, such as a submenu's, get it too.
- On macOS the `NSMenu` and its submenus take the direction, and the menu opens from the button's leading edge.

### Added — a custom symbol for checked items (#168)
- `CNPopupMenuButton.checkedIcon` sets the symbol for every checked item, submenus included, with the `CNSymbol`'s size and colour or rendering mode. `CNPopupMenuItem.checkedIcon` overrides it for one item. Null keeps the system checkmark.
- UIKit can't restyle its checkmark, so on iOS the symbol is the checked item's image and takes the place of that item's own icon while it is checked. Rows without an image get a clear one of the same size, so the titles stay lined up (iOS 27 doesn't keep that room by itself). VoiceOver still reads the checked row as selected. On macOS the symbol is the item's on-state image, in the check column.
- `CNPopoverRow.checkedIcon` does the same for popover rows.

### Added — content padding (#169)
- `CNPopupMenuButton.contentPadding` (`EdgeInsetsDirectional?`) sets the button's content insets on every style, zeros included. Null keeps the style's, about 12 pt on each side on iOS 26. A `shrinkWrap` button is measured with it, so with `EdgeInsetsDirectional.zero` it ends where its label does.
- `CNButtonConfig.contentPadding` does the same for `CNButton`, and a change applies in place. It is separate from `padding`, where a side set to 0 keeps the style's inset.
- On macOS the bezel draws its own margins, so only extra space on the sides applies.

### Fixed — no Liquid Glass shadow on the search bar (#170)
The search bar's glass was clipped to its capsule in SwiftUI, and its platform view was clipped to a capsule in Flutter, which cut away the shadow drawn outside the capsule. On a white page the bar almost disappeared. The glass is now applied to the bar itself and the platform view is no longer clipped, so the shadow draws past the bar's box; the bar's layout size is unchanged. While a page moves over the bar without `CNTabBarRouteObserver`, the bar drops its shadow, so no clipped box shows.

### Added — search bar initial text and clear button colour (#170, #171)
- `CNSearchBar.initialText` opens the bar with that text, on iOS, macOS and the bar drawn in Flutter. `onChanged` is not called for it.
- `CNSearchBarController.setText` and `clear` made before the native view exists, right after building or while the view is removed under a modal, are now applied once it is created, instead of being dropped. Once the view exists, `setText` reports to `onChanged` as before. The controller now also drives the bar drawn in Flutter (iOS before 26).
- `CNSearchBar.clearButtonColor` colours the clear button on its own. Without it, the clear button takes `clearIcon`'s colour, else `placeholderColor`, so today's look is unchanged.

### Fixed — `placeholderColor` ignored on the iOS 26 search bar (#171)
The placeholder was the text field's plain title, which can't be coloured, and `placeholderColor` only reached the clear button. It is now the field's prompt, in `placeholderColor`, and still what VoiceOver reads. Also fixed on macOS: a custom fill-style clear icon with `placeholderColor` was drawn as a solid disc without its cross.

### Added — search bar right to left and label font (#173)
- `CNSearchBar.textDirection`. Null takes the ambient `Directionality`, and a change reaches a bar already on screen. So do new `placeholder` and `cancelText` values, so an in-app language switch updates the bar in place.
- On iOS 26 the bar mirrors: magnifying glass on the right, clear button and Cancel on the left. The placeholder stays the field's own prompt, which keeps the left edge under a right-to-left environment whatever the alignment, so the field is laid out left to right and aligned trailing. That puts the placeholder, the caret of an empty field and the text on the right; Arabic, Latin and mixed text each keep their bidi order.
- The bar drawn in Flutter mirrors too. On macOS, AppKit lays a search field out by the app's language, so `NSSearchField` keeps its magnifying glass on the left and its clear button on the right; the text and the placeholder align right.
- `labelFontFamily`, `labelFontSize` and `labelFontWeight`, as on `CNPopupMenuButton` and `CNSegmentedControl`, set the text, the placeholder and Cancel. A pubspec font works, the size follows Dynamic Type on iOS, and a change applies in place. macOS uses `NSSearchField.font`.

### Added — light or dark glass (#165)
`LiquidGlassConfig.appearance`, with `CNGlassAppearance.adaptive` (the default, follows the app's brightness), `.light` and `.dark`, keeps the glass's look whatever the app's theme is. `.liquidGlass(appearance:)` takes it too, and on macOS it sets the view's appearance.

On iOS 26 (seen on 26.0 and 26.2) the system also switches glass under about 65 pt on its shorter side by itself, dark over near-black content and light over near-white content. No public API turns that off, so `.light` and `.dark` can't stop it there. Glass of 66 pt or more on its shorter side doesn't switch. On iOS 27 and macOS 27 the glass doesn't switch with the content, so `.light` and `.dark` hold over any content.

Thanks to @Ashhad08 for all eight reports, each with a repro and its cause, and for PRs #172 and #174. The search bar's direction handling and font options follow PR #172.

### Checked
These checks use the iPhone 17 Pro simulator on iOS 26.0, the iPhone 17 Pro Max simulator on iOS 26.2 and the iPhone 17 and iPhone 18 Pro simulators on iOS 27.0.
- **#166, by screen recording of the reporter's two rows, six reloads each:** before, row A's button came back 30 to 42 ms after the text next to it. Now it is back in the same frame on iOS 26.0 and 27.0, with the same label as the row kept mounted in every frame.
- **#167:** the right-to-left menu is mirrored like a system Arabic menu with the system language in English, on iOS 26.0 and 27.0; a row added while the menu is open gets the direction; the left-to-right menu is unchanged.
- **#168:** the checked symbol shows in place of the checkmark with the titles lined up, on iOS 26.0 and 27.0; the checked row's accessibility traits match a system-checked row's; popover rows show the symbol.
- **#169:** with a line at the row's 16 pt padding, the default label ends 13 pt before it, the zero-padding label on it.
- **#170:** the search bar matches a plain SwiftUI glass capsule without a clip within 1/255 per pixel on iOS 26.2 and 27.0, shadow included (up to 136/255 before).
- **#171:** the placeholder takes `placeholderColor` on iOS 26.2 and 27.0, and in the bar drawn in Flutter.
- **#173:** Arabic right to left beside English, collapsed and expanded, with and without text, the focused empty field, and a switch on screen, on iOS 26.2 and 27.0, and in the bar drawn in Flutter.
- **#165:** glass bars of 56 and 72 pt with each appearance over white, grey, black and a dark gradient, in a light and a dark app, on iOS 26.0, 26.2 and 27.0 and on macOS.
- **Build:** the iOS Swift compiles with Xcode 26.0's compiler against the iOS 26.0 SDK; the macOS Swift compiles against the macOS SDK; `flutter analyze lib` is clean with Flutter 3.38 and 3.44.
- **Example app:** new screens for #165 to #171 and #173.
- **Tests:** 66 new; 714 tests pass.

## 2.7.4

> Fixed: on iOS 26 and later, a tap just above `CNTabBar`'s glass capsule, or beside it, did nothing (#162). It now reaches the Flutter content behind the bar, as in a native app. Also fixed: on a bar shorter than its own height, a tap on the top of an icon, where it draws above the capsule, now selects its tab.

### Fixed — taps above and beside the tab bar's capsule (#162)

The native bar sits 14 pt below the top of its platform view, which leaves room for the Liquid Glass selection pill, and the iOS 26 capsule doesn't fill the bar's width. A touch in that room, or beside the capsule, hit the bare view behind the bar and was dropped. UIKit's own bar takes no touches there, so in a native app they reach the content behind it.

Now the native bar tells Flutter where it takes touches, found with UIKit's own hit testing after each layout, and Flutter sends only those touches to the platform view. Any other touch on the view goes to the Flutter content behind the bar, such as a list row, a button or the start of a scroll. Until the bar has reported, the view takes every touch on it, as before.

### Fixed — taps on the top of a short bar's icons (#162)

A bar given a `height` shorter than its own draws its icons up past the top of its capsule, into the room above the bar. A tap on that part of an icon hit the bare view and did nothing. Now the bar hands it to the item below, which selects it with the glass press, as a tap on the capsule does. A tap on the room between and above the icons goes to the content behind.

Thanks to @djedi for the report and PR #162, whose way of handing those touches to the bar this uses.

### Checked
These checks use the iPhone 17 Pro Max simulator on iOS 26.2, the iPhone 17 Pro simulator on iOS 26.0 and the iPhone 17 simulator on iOS 27.0, with five bars: labeled and icon-only, each at its own height and at `height: 60`, and a split bar.
- **Where each bar takes touches:** the area it reports is its capsule on the screen, 274 by 62 pt, 14 pt below the top of the view; the split bar reports its two capsules.
- **Taps sent through Flutter's hit testing:**
  - In the room above the capsule, beside it, and 1 pt above it, the taps reach the content behind the bar.
  - On the capsule, they stay with the bar.
- **Short bars:** the parts of icons above the capsule stay with the bar. In the running app, the native view hands a touch there to the capsule, and a touch on the room between the icons to no view.
- **Not checked here:** the simulator can't be sent real taps, so the bar's selection after such a handed-over touch rests on the PR author's check on an iPhone with iOS 26.
- **Build:** the Swift compiles with Xcode 26.0's compiler against the iOS 26.0 SDK.
- **Example app:** the new #162 screen floats a bar over a list. Taps above and beside the capsule reach the rows, with the full bar and with a short icon-only bar.
- **Tests:** 4 new; 648 tests pass.

## 2.7.3

> Fixed: on a page hosted in a `PageRouteBuilder`, glass widgets with `autoHideOnModal: false` showed a square box around their glass while a sheet package's sheet was open or held mid-drag (#161, new in 2.7.2). Also fixed: the first frame of a sheet route's push cut the glow of the glass widgets the open sheet would cover, before the sheet had appeared, on any page.

### Fixed — a box around the glass under a sheet, on a page in a `PageRouteBuilder` (#161)

A page in a `PageRouteBuilder` transitions with any page route pushed over it, and a sheet package's sheet route (`modal_bottom_sheet`'s) is a page route. So the sheet moved the page's secondary animation, as a page pushed over it does. 2.7.2 then took the sheet route's whole box, which is the whole screen, for a page covering the widget, and hid all of its glow outside its bounds. That left a square box around the glass for as long as the sheet moved or was held.

Now a sheet route that the page transitions with counts as a modal: what covers the widget is its sheet, measured as for any other sheet (#156). The new `CNTabBarRouteObserver.secondaryAnimationFollowsModal` tells whether it does. `showCupertinoSheet` moves the secondary animation of every page under it, so it takes the same path.

### Fixed — the glow cut before a sheet route appears

A sheet route that is a page route (`modal_bottom_sheet`'s, or `showCupertinoSheet`'s) is offstage for the first frame of its push, and laid out open. The observer measured that layout as the open sheet, so a glass widget under where the sheet ends up had its glow cut all round before the sheet appeared. On the simulator, where that first frame is slow, this showed as a box for several frames. Now an offstage route paints nothing, and so does a route back from offstage until a frame lays it out again.

Thanks to @Ashhad08 for the report, the test matrix and the diagnosis.

### Checked
These checks use the iPhone 17 Pro Max simulator on iOS 26.2 and the iPhone 17 simulator on iOS 27.0, with the reporter's sample (`modal_bottom_sheet` 3.0.0, a heart `CNButton.icon` on light cards):
- **`PageRouteBuilder` page, `CupertinoScaffold.showCupertinoModalBottomSheet`, dragged down in 60 pt steps and held at each:**
  - On 2.7.2 a grey box showed around the heart at every held step.
  - Now the heart keeps its glass and soft shadow at every step, also on every frame of a recording of the open and the drag.
- **Plain `showCupertinoModalBottomSheet` on a `PageRouteBuilder` page, and both sheets on a `MaterialPageRoute` page:** glass and shadow at every step. With the sheet's edge just below a heart, the shadow stops at the edge.
- **`showCupertinoSheet`, frame by frame:**
  - On 2.7.2 a box showed around the heart for a few frames before the sheet reached it.
  - Now the heart keeps its glass until the sheet covers it, and on every frame of the close.
- **Earlier cases (#149, #156, #159):** their tests are unchanged and pass.
- **Example app:** the new #161 screen opens a page in a `PageRouteBuilder`, with a sheet route held mid-drag and `showCupertinoSheet`.
- **Tests:** 11 new; 644 tests pass. 10 of the new ones fail on 2.7.2.

## 2.7.2

> Fixed: glass widgets with `autoHideOnModal: false` flat while a sheet's edge is near or over them (#156), and flat while a page is popped off them, then blinking back when the pop ends (#159). They now hide only the part of their glow that the sheet or page covers.

### Fixed — glass flat next to a sheet's edge, and while a page slides over or off it (#156, #159)

A glass widget's glow draws past its bounds, over whatever Flutter painted there. So while a sheet, popup, dialog or page came within reach of it, the widget was clipped to its bounds and its shadow cleared, which left it flat (no rim or shadow):
- **Sheets (#156):** with a sheet's edge near or over the widget, the widget stayed flat. It got its glass back only once the sheet was dragged clear of it.
- **Pages (#159):** the widget stayed flat for the whole push or pop. When a pop ended, its glass and shadow came back in a single frame, so the widget blinked each time you came back to the page.

Now the widget keeps its full glass and shadow, and the native view masks out only the part of its glow that the sheet or page covers. Inside its bounds, Flutter already draws the sheet or page above it.
- **Sheets:** `CNTabBarRouteObserver` already measures where the sheet is after every frame.
- **Pages:** it now does the same for a page pushed over the widget, popped off it, or dragged by the back gesture. The new `CNTabBarRouteObserver.movingRouteRect` gives that rect.
- **Fallback:** when the position can't be told, the widget is clipped flat as before, for example without a `CNTabBarRouteObserver` in the navigator, or for a modal whose bounds aren't known yet. This also applies on macOS, where the engine clips every platform view to its bounds anyway.

This applies to `CNButton`, `CNPopupMenuButton`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar`, `CNFloatingIsland` and `CNTabRail`.

Thanks to @Ashhad08 for both reports and their videos.

### Checked
These checks use the iPhone 17 Pro Max simulator on iOS 26.2 and the iPhone 17 simulator on iOS 27.0, with a `CNButton` and a `CNPopupMenuButton` in a page header:
- **`modal_bottom_sheet` sheet (`CupertinoScaffold`):** the sheet's edge started at the bottom of the buttons and was dragged down in 8 pt steps.
  - On 2.7.1 the buttons were flat while the edge was at them or just below them.
  - Now they keep their rim and shadow at every step, and the shadow stops at the sheet's edge.
- **`CupertinoPageRoute` push and pop, frame by frame:**
  - On 2.7.1 the buttons were flat for the whole pop, and their glass came back in one frame at the end.
  - Now they keep their glass on every frame, and their glow stops at the page's edge.
  - The back gesture, held partway, also keeps the glass.
  - One frame at the start of a push shows the glow cut just before the page covers the buttons. This happens because the page's first frame reaches the screen after the native mask does.
- **Example app:** the #156 screen has a tall sheet whose edge starts at the button, and the new #159 screen pushes and pops a page.
- **Tests:** 9 new tests, 15 rewritten; 633 tests pass. 17 of these fail on 2.7.1.

## 2.7.1

> Fixed: glass widgets with `autoHideOnModal: false` flat while a sheet package's sheet moves the page, including for as long as the sheet is held mid-drag (#156). `CNScrollEdgeEffect` now fades the content toward the page's colour as native apps do, and its `hard` style works (#150). New: `CNScrollEdgeEffect.backgroundColor`.

### Fixed — glass flat while a sheet moves the page, and while it is held mid-drag (#156)

With a sheet that scales the page under it (as `CupertinoScaffold` sheets do), a glass widget with `autoHideOnModal: false` went flat (no rim or shadow) while the sheet came and went, and for as long as a finger held the sheet part-way down. 2.7.0 flattened it on purpose: unflattened, a square box showed around its glow while the page moved.

That box came from the widget itself. `CNButton`, `CNPopupMenuButton` and `CNGlassButtonGroup` wrapped their native view in a `ClipRect` exactly its own size. It clips nothing in Flutter, but under a scaled page the engine can't always tell that it covers the view (a rounding difference, on about half of the frames), and then masks the native view to its bounds, which cuts the glow into a box. The clip is gone, and so is the flattening: the widget keeps its full glass while the sheet scales the page, while it is dragged and held, and while it comes and goes, dimmed like the rest of the page. It is still contained while the sheet, popup or dialog comes within reach of its glow.

Thanks to @Ashhad08 for the report and the drag-and-hold repro.

### Fixed — `CNScrollEdgeEffect` only blurred, and `hard` looked like `soft` (#150)

Native apps fade the content under the edge toward the scroll view's background colour, besides blurring it, and the `hard` style is an opaque band of that colour. The widget's scroll view is clear (the content is Flutter's, behind it), so the system had no colour: the effect was only a light blur, and `hard` looked the same as `soft`. The widget now gives UIKit the colour of the page behind it.

- New `backgroundColor`: the colour of the content under the edge. It defaults to the `CupertinoTheme`'s scaffold background colour; a transparent colour leaves only the blur.
- `soft` blurs the content under the band and fades it toward that colour, as under a navigation bar with a title, and is gone just past the band. Over dark content the system darkens the band instead, as it does in a native table.
- `hard` is an opaque band of that colour, ending in a sharp line.
- The view is 48 pt taller than the band (24 before), so the end of the effect isn't cut off.

Thanks to @Ashhad08 for the comparison with the App Store.

### Checked
- **#156, iPhone 17 Pro Max simulator, iOS 26.2, the reporter's repro app (`modal_bottom_sheet` 3.0.0, `CupertinoScaffold`), frame by frame:** dragging the sheet down 350 pt and holding it, the header `CNButton` and a `CNPopupMenuButton` next to it keep their full glass while the page moves, while held and after release (flat before); no box on any frame (before the fix, about half of the frames of a moving page showed one when not flattened); the sheet opening and closing, a dialog elsewhere fading in and out and a half-height `showModalBottomSheet` the same.
- **#156, iPhone 17 simulator, iOS 27.0:** the same drag and hold, no box on any frame.
- **#150, against a UIKit table under a navigation bar with a title and glass buttons, same rows and scroll offset:** iOS 26.2 `soft` and `hard`, and iOS 27.0 `hard`, match the native screen (the rows under the bar blurred and faded, the row below it sharp; the hard band and its line in the same place). On iOS 27.0, native `soft` reaches about 30 pt further below a bar with glass buttons than the widget does; under the band they match. A dark row under the band darkens it, natively too. A colour changed at run time reaches the effect.
- **Tests:** 2 new tests for #156 and 1 for #150, 2 rewritten; 624 tests pass; the new #156 tests fail on 2.7.0.

## 2.7.0

> New: `CNScrollEdgeEffect`, the iOS 26 scroll edge effect over Flutter content (#150), and `CNTabScaffold.bottomScrollEdgeEffect`. Fixed: glass widgets with `autoHideOnModal: false` flat under a sheet from a sheet package, or while a dialog elsewhere fades in or out (#156).

### New — `CNScrollEdgeEffect` (#150)

The soft blur native apps get where content scrolls under the status bar, a bar or the home indicator, over Flutter content. Flutter content isn't in a `UIScrollView`, so the widget is a clear platform view with a scroll view of its own, its top or bottom edge effect on, and a `UIScrollEdgeElementContainerInteraction` that shapes the effect to the band. iOS draws the effect over the Flutter content behind the view: it is the system's own (`UIScrollEdgeEffect`, public API only), so it matches native apps and follows accessibility settings.

- `edge` (top or bottom), `height` (the band; by default the safe area on that edge), `style` (`soft` or `hard`), `brightness`.
- With a `controller` (or `scrollMetrics`), the effect shows while content is under the edge and is gone at rest, as in a native scroll view. iOS switches it on as soon as content is under the edge; it doesn't fade in with the offset.
- It places itself at its edge and lets touches through to the content.
- `CNTabScaffold(bottomScrollEdgeEffect: true)` puts it behind the tab bar, following the body's scroll view.
- iOS 26 and later; elsewhere it draws nothing.

Thanks to @Ashhad08 for the request and its precise requirements.

### Fixed — glass flat under a sheet package's sheet, and while a dialog fades (#156)

Glass widgets with `autoHideOnModal: false` (`CNButton`, `CNPopupMenuButton`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar`, `CNFloatingIsland`):

- **Under a sheet from a sheet package** they stayed flat (no rim or shadow) for as long as the sheet was open, even with the sheet nowhere near them. The package wraps its sheet in a full-screen `OverlayPortal` and gesture detector, which `CNTabBarRouteObserver` didn't know paint only their child, so it measured the sheet as the whole screen. It now measures the sheet itself, and the widget keeps its full glass while the sheet is up, dimmed like the rest of the page.
- **While a dialog, popup or sheet elsewhere fades in or out**, or slides, their shadow and rim dropped out and came back once it stopped. Where the modal is now decides while it moves too, so they keep their full glass. They are still contained while the modal comes within reach of their glow (its bounds lead its motion by a frame), and while a sheet moves the page under it, as sheet packages that scale the page down do.

Thanks to @Ashhad08 for the report, the repro app and the recordings.

### Checked
- **#156, iPhone 17 Pro Max simulator, iOS 26.2, with the reporter's repro app:** under the package's sheet, full glass at rest (flat before), contained while the sheet scales the page; through a dialog's fade-in, rest and fade-out, the shadow stays on every frame (it dropped out before); the same with a half-height `showModalBottomSheet`.
- **#156, iPhone Duo simulator, iOS 27.1, Flutter 3.47.9** (where #124's box showed): with no containment while a dialog fades, there is no box around the button, frame by frame at 10× slow motion; a dialog over the button still contains it.
- **iPhone 17 Pro Max simulator, iOS 26.2:** text under the top band (status bar included, full width) and the bottom band blurred, measured against the same frame without the effect; nothing at rest at the top or at the end of the list; soft and hard; light and dark; behind `CNTabScaffold`'s tab bar.
- **iPhone 17 simulator, iOS 27.0:** the same; there the system already softens content under the status bar, and the effect extends it to the band.
- **Tests:** 12 new tests (7 for `CNScrollEdgeEffect`, 5 for #156); 621 tests pass.

## 2.6.0

> `CNButton` labels that change often (#154) and label colours for light and dark glass (#153). New: `CNButtonConfig.animateSizeChanges`, `labelColorLight` and `labelColorDark` (also on `CNPopupMenuButton`). Fixed: vertical padding, and a tint or style change that dropped the label's font and padding.

### Fixed — a new label drawn for a frame at the old width (#154)

With `shrinkWrap: true`, a new label was shown at once inside the old width, so a wider one was truncated for a frame ("8/…"), and the width followed a frame later. A new button also started at an 80 pt placeholder. The new label is now measured first and set in the layout pass that gives the button its width, as `CNPopupMenuButton` does since 2.5.2. A button that hasn't been measured yet stays hidden until it has its size, and measured sizes are remembered, so a button built again with a label it had before starts at its size. The same applies on macOS. `CNPopupMenuButton` now also holds a new label for a width change of less than half a point, which could still wrap it for a frame.

### New — `animateSizeChanges` (#154)

`CNButtonConfig(animateSizeChanges: true)` eases the button to its new size instead of jumping (`sizeAnimationDuration`, 200 ms by default, and `sizeAnimationCurve`, `Curves.easeOut`). The new label shows at once and stays whole while the glass grows around it. On macOS, a wider label waits until the button is wide enough for it.

### Fixed — vertical padding (#154)

Only the horizontal values of `CNButtonConfig.padding` reached the UIKit button. The top and bottom values now apply to a button with a label, and its height grows to fit the label and that padding (at least `minHeight`, or 44). A side left at 0 keeps the style's inset, as before. On macOS the padded height is used as well, and a horizontal padding smaller than the bezel's own inset no longer truncates the label.

### New — label colours for light and dark glass (#153)

`labelColor` is one colour on light and on dark glass. `labelColorLight` and `labelColorDark` set one colour each, and the label switches with the glass, as the default label does when Liquid Glass takes a light or dark appearance from what is behind it. A side without its own colour keeps `labelColor`, else the style's. `CNButton` and `CNPopupMenuButton` both take the pair. On macOS the glass keeps the window's appearance, so the pair follows light and dark mode.

### Fixed — a tint or style change dropped the label style

Changing `CNButton.tint` or its style rebuilt the button's configuration without the label's font, line break and image placement, or its padding: a 14 pt label went back to 17 pt and could wrap onto two lines. They are now kept.

Thanks to @Ashhad08 for both reports and their frame-by-frame traces.

### Checked
- **iPhone 17 Pro Max simulator, iOS 26.2:** a shrink-wrapped counter recorded through two cycles of labels and three rebuilds, with and without `animateSizeChanges` (no frame with a truncated label or at the old width; the animated one eases); vertical padding 4 and 20; a tint change keeps a 14 pt label; badges with `labelColorLight` / `labelColorDark` and a popup menu button on dark, light and switching backgrounds (the light side is the exact colour set, the dark side too, switching with the glass); the #147 header unchanged.
- **iPhone 17 simulator, iOS 27.0:** the same counter recordings and screens.
- **macOS:** vertical padding, the tint change and the label colours.
- **Tests:** 8 new tests; 608 tests pass.

## 2.5.2

> Three fixes: glass widgets under bottom sheets (#149), the `CNPopupMenuButton` label frame left over from 2.5.1 (#147), and tap to seek on a thumbless `CNSlider` (#151).

### Fixed — glass widgets under bottom sheets, whichever API opened them (#149)

Only sheets opened through `CNBottomSheet` told the CN-widgets where they were, so with `showModalBottomSheet`, `showCupertinoModalPopup` or a sheet package every glass widget on the page disappeared while the sheet was up, wherever it was, and one with `autoHideOnModal: false` was clipped flat for as long as the sheet was up. `CNTabBarRouteObserver` now measures where the sheet, popup or dialog of any modal route is, after every frame while it is up. A widget the sheet covers is removed as before. One it doesn't cover stays up with its full Liquid Glass, dimmed by the barrier like the rest of the page. Its glow is clipped only while the modal fades in or out or is dragged (#124), or while the sheet is within reach of it. `CNSheetGeometryProbe` is now only needed for a sheet that isn't a route.

### Fixed — `CNPopupMenuButton` label drawn at the wrong width for a frame (#147)

Since 2.5.1 a new label changes in place, but it reached the screen one frame before the new width, so a longer label wrapped onto two lines for that frame. A new button also showed one frame at the 80 pt placeholder width ("New / est"). The new label is now measured first and set in the same layout pass that applies its width. A button that hasn't been measured yet stays hidden until it has its measured width. Measured widths are remembered, so a button built again with a label it had before (a row rebuilt while a list reloads) takes its width from its first frame. The same applies on macOS.

### Fixed — tap to seek on a thumbless `CNSlider` (#151)

`seekOnTap` mapped a tap between the thumb's centres at the minimum and the maximum, and a thumbless slider still reports a thumb about 37 pt wide although it draws none, so taps landed too far towards the ends (75% of an 88 pt slider gave 0.93). A thumbless slider now maps taps across its track.

Thanks to @Ashhad08 and @cogwheel0 for the reports and their precise traces.

### Checked
- **iPhone 17 Pro Max simulator, iOS 26.2:** the results header from #147 recorded through four label changes and three rebuilds of the row (no frame with a wrapped label or a placeholder width; a rebuilt row keeps its place); glass close buttons under `showModalBottomSheet`, `showCupertinoModalPopup` and `CNBottomSheet.showModalPopup` (both stay up with their shadow; before, one disappeared and the other was flat).
- **iPhone Duo simulator, iOS 27.1:** the same sheets recorded frame by frame, with and without the old clipping: no box around unclipped glass under the barrier as a sheet fades in, rests or leaves, and none around the #124 dialogs.
- **iPhone 17 simulator, iOS 27.0:** tap mapping of thumbless sliders of 88 and 240 pt (25%, 50% and 75% map to 0.25, 0.50 and 0.75; a slider with a thumb is unchanged).
- **macOS:** the #147 header through the same label changes and rebuilds.
- **Tests:** 4 new tests and 14 more containment cases; 600 tests pass.

## 2.5.1

> Two fixes: `CNTabRail` under a pushed page (#146), and `CNPopupMenuButton` label changes (#147). New: `CNTabRail.autoHideOnPageTransition` and `autoHideOnModal`, on by default.

### Fixed — `CNTabRail` under a pushed page and under modals (#146)

The rail had none of the page and modal handling the other glass widgets have, so while a page was pushed over the rail's page, its glass edge was drawn over the incoming page. The rail now stops drawing while its page is pushed over, popped back to or covered by another page, as `CNTabBar` does (`autoHideOnPageTransition`, on by default): its platform view stays alive, so it is there again at once after the pop, but it draws nothing and takes no touches meanwhile. Under a modal its platform view is removed and created again afterwards (`autoHideOnModal`, on by default), and with either option off its glass is clipped to its own box while it could show. `CNTabScaffold`'s rail gets this too.

### Fixed — `CNPopupMenuButton` label changes (#147)

A new `buttonLabel` (or a new item label) created the native button again: it vanished for a frame and its row jumped through several widths. The label now changes in place, and the button is measured again once. Found while checking it: measured in place, a configuration button's width followed its old title, so a longer label wrapped onto two lines; it is now measured at its natural width. While a button is first prepared, its space keeps the width it will take.

Thanks to @LucasLau00 and @Ashhad08 for the reports.

### Checked
- **iPhone Duo simulator, iOS 27.1:** the rail during a push and a pop (recorded: no glass over the incoming page, against the edge lines drawn before), the rail back after the pop; the results header changing its sort label four times ("Save" takes one position per change, none in between, and no label wraps).
- **Tests:** 3 new tests; 582 tests pass.

## 2.5.0

> Eleven reports, from @cogwheel0 (#134 to #140) and @Ashhad08 (#141 to #144), all fixed or added. New: fonts from `pubspec.yaml` on native views, right to left from Flutter, label styles for popup menu buttons and segmented controls, fonts for alerts and action sheets, a lifted preview for context menus, popover gauges, tap to seek, and a test switch for the Flutter fallbacks. Three behaviour changes, listed at the end.

### Added — fonts from `pubspec.yaml` on native views (#142)

A font family declared under `fonts:` in `pubspec.yaml` is a Flutter asset that UIKit and AppKit don't know, so `labelFontFamily: 'Nunito'` silently fell back to the system font. The native views now find the family in Flutter's font manifest and register its files with the system the first time it is used, then pick the face nearest the weight asked for. It works for `CNTabBar`, `CNButton` (`CNButtonConfig.labelFontFamily`), `CNPopupMenuButton`, `CNSegmentedControl`, `CNAlert` and `CNActionSheet`, on iOS and macOS. A weight now applies together with a family too. A family found nowhere logs one line in debug builds.

### Added — right to left from Flutter (#142, #143, #144)

UIKit lays views out by the app's language, which an app that switches language in Dart never tells it about, so an Arabic app had a left-to-right native tab bar. `CNTabBar`, `CNSegmentedControl`, `CNAlert` and `CNActionSheet` now take the ambient `Directionality` (or their new `textDirection`): the first tab or segment is on the right, badges and split halves are mirrored, and an alert's title and message align right with its buttons mirrored. On macOS the tab bar, the segmented control and the alerts follow it too.

### Added — `CNTabBar.labelFontWeight` and `selectedLabelFontWeight` (#142)

The selected tab can be heavier than the others, as on the system bar: by default a custom family gets the system's medium and semibold (its nearest faces). A family whose glyphs sit higher in their line than San Francisco's (many fonts with Arabic glyphs) is moved down to sit where the system label would, instead of over the icon.

### Added — label style and label updates for `CNSegmentedControl` (#143)

`labelFontFamily`, `labelFontSize`, `labelFontWeight`, `labelColor`, `selectedLabelFontFamily`, `selectedLabelFontWeight` and `selectedLabelColor` style the segment titles of that control only, and change without recreating it. New `labels` or `sfSymbols` now reach the control in place, keeping the selected segment, so a language switch updates the titles. On macOS a segmented control has one font for all segments and no title colours, so there the family, size and weight apply to every segment.

### Added — fonts and direction for `CNAlert` and `CNActionSheet` (#144)

`fontFamily` draws the title, the message and the buttons in that family at the sizes and weights the system gives them (the preferred button stays bold, a destructive one red); `titleStyle`, `messageStyle` and `actionStyle` (`CNDialogTextStyle`) override a part's family, size, weight or colour. The font stays on while a button is pressed and while the dialog closes. `textDirection` sets the direction, by default the ambient `Directionality`. On macOS the title and message take the font and the direction and the buttons are mirrored; AppKit draws an alert's buttons itself, so they keep the system font. The Flutter fallbacks take the same styles.

### Added — `CNPopupMenuButton`: icon with label, label style, callbacks (#141)

- A text button can show `buttonIcon`, `buttonCustomIcon` or `buttonImageAsset` next to its label, placed by `imagePlacement` (leading, trailing, top, bottom) with `imagePadding`. An SF Symbol at the default size takes the label's size.
- `labelFontFamily`, `labelFontSize`, `labelFontWeight` and `labelColor` style the label. A native menu has no font setting, so the menu's items keep the system font.
- `onOpened` and `onClosed` are called each time the menu shows and closes, with or without a choice; the fallback sheet calls them too.
- `keepsSourceVisible` (iOS 26+) leaves the button out of the menu's morph: the menu grows out of a clear stand-in at the button's place, so the button is not hidden into the menu and is there again the moment the menu closes. The menu still opens over the button's place.

### Added — `CNContextMenu.showsPreview` (#138)

On iOS, a long press lifts a picture of the child above the dimmed screen with the menu beside it, as a system context menu does in Photos or Messages, and settles it back when the menu closes. A menu opened from code is a button menu, which UIKit never shows with a preview, so a clear native view with a `UIContextMenuInteraction` is laid over the child; a tap still reaches the child. Each such region is a platform view. `previewCornerRadius` matches the child's corners.

### Added — popover gauges, and failures you can tell from a dismissal (#135)

- `CNPopoverContent.gauges` (`CNPopoverGauge`) shows labelled native bars under the message, such as storage used: the label and a value text over a SwiftUI `ProgressView`, read by VoiceOver as one element.
- A popover that can't be shown returned null, like a cancel. With `throwOnFailure: true`, `CNPopover.show` throws a `PlatformException` instead (`no_anchor`, `refused` when UIKit didn't present it, or the native code), so the app can fall back to another UI. `CNAlert.show` and `CNActionSheet.show` take the same option. Without it nothing changes.

### Added — `CNSlider` tap to seek, `onChangeStart` and `onChangeEnd` (#137)

- `seekOnTap: true` (iOS 26+) moves the value to a tapped point, as a media scrubber does; a thumbless slider had no way to pick a point.
- `onChangeStart` and `onChangeEnd` are called when a drag or a tap starts and ends, on iOS, macOS and the fallbacks, so a scrubber can seek once when the finger lifts.

### Added — `PlatformVersion.debugForceFallbacks` (#139)

`flutter test` runs on the host machine, and on a Mac a test that targets iOS still got the native views. Set this in a test that checks a fallback, and `PlatformVersion.reset()` afterwards.

### Fixed — `CNSearchBar` (#134)

- The iOS 26 bar is created again after a modal (`autoHideOnModal`), and came back empty and collapsed while the app still filtered by the old query. It now comes back with its text and expanded state, on macOS too.
- New `textCapitalization`, `autocorrect` and `keyboardType`; the fallback field takes them too.
- VoiceOver read the clear button as "Close", the name of its symbol. It now reads `clearButtonSemanticLabel`, by default the localized "Clear".
- `searchIcon` and `clearIcon` were drawn at 16 pt whatever their `CNSymbol.size`. They now take it, and follow Dynamic Type like the field's text.
- Cancel on a bar with `expandable: false` left the text in the field. It now clears it and reports `""`.

### Fixed — `CNSlider` repeats the value (#137)

A touch that ended without moving sent the value the slider already had to `onChanged`, so an app that seeks there seeked to where it already was. A value the app already has is no longer reported.

### Fixed — `CNTabBar` height and the bar with a search tab (#136)

- A bar created with a `height` that later became null never measured itself and stayed at the 50 pt fallback. It now measures itself again when `height` changes.
- The bar with a `searchItem` drew only SF Symbols and labels. Its items now show image assets, custom icons, icon sizes, badges (dots too) and names as on a bar without search, its search tab draws `CNTabBarSearchItem.icon`, `activeIcon` and the style's icon size and colours, and `activateSearch()` shows the search tab selected.
- The docs said the search tab expands into a search field. On iOS 26 it is the system search tab at the end of the bar, which reports that search is active so the app can show its own search UI; for the system search field in the tab bar, use `CNTabBarNative`.

### Fixed — `CNTabBarItem.semanticLabel` on iOS 27 (#140)

iOS 27.1 no longer copies a tab item's accessibility label to the tab buttons VoiceOver reads, so icon-only tabs were unnamed again. The bar now names its tab buttons itself after each layout, the selection lens's copies too.

Thanks to @cogwheel0 and @Ashhad08 for detailed reports, each with the cause in the code.

### Behaviour changes
- **Direction:** the native tab bar, segmented control, alerts and action sheets now follow Flutter's `Directionality`, not the system's language. They differ only in an app whose Flutter direction and system direction differ; pass `textDirection` to keep a fixed one.
- **`CNSearchBar.textCapitalization` defaults to none**, as for the system search fields and the Flutter fallback. The native field capitalized sentences before.
- **`CNPopupMenuButton.isIconButton`** is now true only for the round button of `CNPopupMenuButton.icon`; a text button with an icon is not one.

### Checked
- **iOS 27.0 simulator:** each issue's new screen in the example's Testing list. The search bar after a dialog (text and expansion kept), the 24 pt icon and Cancel; popover gauges and a refused popover; the bar's height after `height` goes to null (60 to 97 pt) and the search bar's images, badges, icon and `activateSearch()`; tap to seek (one change, with start and end); the context menu's lifted preview (choice and taps on the child); the popup menu button's icon with label, Tajawal label, callbacks and `keepsSourceVisible` (a recording shows no frames without the button when the menu closes, against six without it); the tab bar in Tajawal and in Arabic; the segmented control's labels switching to Arabic in place; the alert in Tajawal and right to left, through a press and its closing.
- **iOS 27.1 simulator (iPhone Duo):** the tab buttons' VoiceOver names, unnamed without the fix and named with it.
- **macOS 27:** the segmented control's labels switching to Arabic in place, right to left, and the alert in Tajawal and right to left (title and message; buttons mirrored).
- **Tests:** 14 new tests; 579 tests pass.
- **Analyzer and SDKs:** `flutter analyze` is clean with Flutter 3.44, and `flutter analyze lib` with 3.38. The iOS code compiles against the iOS 26.0 and 26.2 SDKs, the macOS code against the macOS 26.5 SDK.

## 2.4.0

> Seven reports from @cogwheel0, all fixed or added, plus three bugs found while checking them. New: read-only popover rows, tab bar action items and accessibility names for tabs. Nothing changes for existing code.

### Added — `CNTabBarItem.onPressed`: an item that runs an action (#131)

An item with `onPressed`, such as Compose, runs it and is never selected: the selected tab stays as it is, `onTap` is not called and no selection highlight grows on the item. In a split bar (`split: true, rightCount: 1`) a single action is the right-hand capsule, as in iOS 26 apps. VoiceOver reads it as a button, not a tab.

A standalone `UITabBar` selects an item before it tells anyone, so a clear button over the item now takes the tap, and the bar's own selection gesture sits that touch out. Reached another way (VoiceOver, or a finger sliding along the bar onto it), the bar puts its selection back and runs the action, as items with menus do. The macOS bar and the Flutter fallback run the action without selecting too.

### Added — `CNTabBarItem.semanticLabel`, and `height` for icon-only bars on iOS 26 (#132)

`semanticLabel` is the name VoiceOver reads for a tab, so an icon-only tab gets one without a visible title. On iOS it is the item's `accessibilityLabel`; on macOS the description of the tab's image.

A bar given a shorter `height` keeps its own height on iOS 26, as a squeezed iOS 26 bar puts its labels over its icons. A bar with no labels has nothing to squeeze and now uses the given `height` there too, as on iOS 27: with `height: 89`, the platter is 54 pt instead of about 61 pt.

### Added — `CNPopoverRow.readOnly` (#129)

A read-only row only shows information, such as a label and its `trailingText` value. It is not a button: a tap on it keeps the popover open, it is drawn at full strength, and VoiceOver reads it as text ("Prompt, 1,204") rather than as a button.

### Fixed — `CNSearchBar` controller on iOS (#126)

On the iOS 26 search bar, `setText`, `clear`, `focus` and `unfocus` did nothing, and neither did `expand` and `collapse`. All six now work as they do on macOS: `setText` and `clear` report the new text through `onChanged`, `expand` and `collapse` through `onExpandStateChanged` (collapsing also clears the text and ends editing), and `focus` opens a collapsed bar before it brings up the keyboard. Each change is reported once.

### Fixed — presenting something from a `CNPopover` result (#127)

`CNPopover.show` completed while the popover was still animating away, so an app that opened a browser, a share sheet or an alert from the result did it too early, and UIKit dropped it. The call now completes once the popover has gone.

Found while checking it: `CNAlert.show` and `CNActionSheet.show` could present on a controller that was being dismissed, so the alert never appeared and the call never completed. They now wait for the controller to leave (closing a popover from code and showing an alert at once works), and a presentation UIKit refuses ends the call instead of leaving it waiting.

### Fixed — `CNFloatingIsland` changes after creation (#128)

The sizes (`collapsedHeight`, `collapsedWidth`, `expandedHeight`, `expandedWidth`), `cornerRadius`, `tint` and the spring reached the native island only when it was created. They now update it, animated and without recreating the view. The iOS 26 glass also shows the `tint` now; it ignored it before.

Found while checking it:
- A change of `isExpanded` by the app never reached the native island; only the controller's `expand()` and `collapse()` did. It now opens and closes the island.
- `onExpandStateChanged` was called during the parent's build when `isExpanded` changed, so an app that mirrored it with `setState` hit an assertion. It is now called after the frame.

### Fixed — `CNIcon` replace transition with a colour change (#130)

When the symbol and its colour changed in the same build, the replace transition was cut off and the new symbol appeared at once. The change now goes out in one update, so the transition plays and ends on the new symbol in the new colour.

### Fixed — popover separators with mixed icons (#129)

When some rows had a leading icon and others didn't, the rows without one started their text at the edge, left of the separators. Every row now keeps the icon column, so all titles line up with the separators. On macOS too.

Thanks to @cogwheel0 for seven precise reports, each with the cause in the code.

### Checked
- **iOS 27.0 simulator:** each issue's new screen in the example's Testing list. Search bar controller calls; popover → alert at once, popover closed from code → alert, and popover → popover; floating island size, tint, corners, width and collapse; popover rows (VoiceOver roles and taps); icon replace (25 animated frames on every toggle, as the control); the action item (no change in the bar while Compose runs, tabs still switch) and the tab buttons' VoiceOver names and traits.
- **iOS 26.2 simulator:** the icon-only bar at `height: 89`, and the action item.
- **macOS 27:** the action item and the popover rows.
- **Tests:** 10 new tests; 564 tests pass.
- **Analyzer and SDKs:** `flutter analyze` is clean with Flutter 3.44, and `flutter analyze lib` with 3.38. The iOS code compiles against the iOS 26.0 and 26.2 SDKs, the macOS code against the macOS 26.5 SDK.

## 2.3.2

> Patch: `CNTabRail` now changes tabs when you press and slide, and glass widgets with `autoHideOnModal: false` no longer show a box through a dialog's barrier. No API changes.

### Fixed — `CNTabRail`: press and slide to change tabs (#123)

On the system vertical bar (iPhone Duo's outer display, and its inner display in landscape) you can press a tab and slide to another; the selection follows your finger. `CNTabRail`, which `CNTabScaffold` puts in that bar, reacted only to taps.

The rail now works like the system bar:
- the highlight follows your finger, and the tab under it is selected when you lift your finger;
- released far from the rail, the press selects nothing;
- at accessibility text sizes, a long press shows the item in the Large Content Viewer, and lifting your finger selects it.

VoiceOver still reads each tab as a button with its badge and selected state. The sidebar style stays tap-only, like the system sidebar.

### Fixed — a box around glass widgets with `autoHideOnModal: false` under a dialog (#124)

While a dialog faded in over a glass `CNButton` with `autoHideOnModal: false`, a lighter box could show around the button: its Liquid Glass glow, unclipped (the #29 artifact). The glow is clipped to the view while it could show past it, but only during page transitions, and a dialog doesn't start one. With the default `autoHideOnModal: true` the view is removed under a modal, so only widgets that opted out were affected.

For widgets with `autoHideOnModal: false`, the glow now also stays clipped from a modal's push until its exit animation ends. This covers dialogs, popups and sheets. Like `autoHideOnModal`, it needs `CNTabBarRouteObserver()` in `navigatorObservers`.

The fix covers all six widgets that clip their glow, which now share one implementation: `CNButton`, `CNPopupMenuButton`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar` and `CNFloatingIsland`.

Thanks to @LucasLau00 for both reports. #124 came with the root cause and a fix tested on a device, which this release applies to all six widgets.

### Checked
- **iPhone Duo simulator (iOS 27.1):** taps, press and slide, hold then slide, release far from the rail, the Large Content Viewer at accessibility text sizes, VoiceOver activation, and taps in the sidebar style.
- **iOS 26.2 simulator:** the example's new *#124: Button halo under dialog* screen at 10× slow motion. The button dims evenly and looks the same as before at rest. The box itself shows only on a physical device, where the reporter tested the same approach.
- **Tests:** 23 new tests for the clipping cover all six widgets, dialogs, page transitions and a dialog over a dialog. 554 tests pass.
- **Analyzer and SDKs:** `flutter analyze` is clean with Flutter 3.44, and `flutter analyze lib` with 3.38. The iOS code compiles against the iOS 26.0 to 27.0 SDKs.

## 2.3.1

> Patch: the repository and the published package no longer contain files that Flutter, Xcode and FVM generated on the maintainer's machine, and every pull request now runs CI. Nothing changes for apps that use the package: no API, native or visual changes.

### Fixed — generated files with machine paths were committed (#121)

The repository tracked 20 generated files:
- the example app's `Generated.xcconfig`, `flutter_export_environment.sh`, plugin registrants and `Flutter/ephemeral/` files;
- the `ios/.symlinks/` and `.fvm/` links;
- an Xcode user-state file.

Six of them held paths from the maintainer's Mac and four were symlinks into it. A fresh clone therefore got dangling links and settings that pointed to a Flutter install that wasn't there, and `git status` showed changes after every build.

These files are no longer committed. Flutter recreates them on `flutter pub get` and `flutter run`. The example app now has Flutter's standard iOS and macOS `.gitignore` files, and the Flutter version pin is in `.fvmrc`.

The example's macOS scheme now includes Flutter's Swift Package Manager pre-action, as the iOS scheme already did. Before, a clone's first macOS build changed the scheme.

The published package no longer includes the example's `ios/Flutter/ephemeral/` folder, one file of which held a machine path.

Thanks to @runoob-coder for #121. It keeps the analyzer out of `build/`, `ios/` and `macos/`, and it led to this fix.

### Added — CI

Every pull request now runs these checks:
- `flutter analyze` on the package and the example app, `dart format` and `flutter test`;
- `flutter analyze lib` with Flutter 3.38, so the package keeps working on older Flutter versions;
- a check that fails if a generated or machine-specific file is committed.

### Checked

- **Fresh clone.** It ran `flutter pub get`, built the example for the iOS simulator and for macOS, and ran `flutter analyze`. `git status` was clean after every step.
- **Tests and analyzer.** All 531 tests pass. `flutter analyze` is clean with Flutter 3.44, and `flutter analyze lib` is clean with Flutter 3.38.
- **Dry run.** `flutter pub publish --dry-run` shows 0 warnings; 2.3.0 had 1, for these files.

## 2.3.0

> The Mac window goes native, and five new controls. On macOS, `CNTabBarNative` becomes the window's sidebar, `CNNativeSheet` its inspector and the new `CNToolbar` its toolbar, around your unchanged Flutter content. New on both platforms: `CNPopover`, `CNPopUpButton`, `CNGauge`, `CNToolbar` and `CNSidebar`. Fixes #120 and four older bugs. Checked on macOS 27.2 and on the iOS 27 and 26.2 simulators, touches included; code that only runs on macOS 12–26 was reviewed, not run. Compiles with every Xcode from 26.0 on.

### Added

- **`CNPopover`**: a native popover that points at a widget or a rect. `NSPopover` on macOS; a UIKit popover on iPhone and iPad (it stays a popover on iPhone instead of becoming a sheet); Liquid Glass on 26. Its content is native and described by data: a title and message, `CNListItem` rows with a checkmark for choice lists, switches that report changes while it stays open, and default, cancel and destructive buttons. `show` returns the chosen id, or null when it is dismissed; `update` and `dismiss` change or close it. It follows its anchor, closes on navigation and on hot restart, and VoiceOver treats it as modal. Escape and Return work on macOS. Flutter widgets cannot go inside it.
- **`CNPopUpButton`**: the native pop-up button, a value picker that shows the current choice. `NSPopUpButton` on macOS; on iOS 26 a button whose menu selects one item. SF Symbol and image-asset items, dividers, titled sections, disabled items, the `CNButton` styles (glass on macOS 26 and iOS 26), a controlled `value` and the native width.
- **`CNGauge`**: the native gauge, a level indicator on macOS. Capacity, discrete capacity, relevancy and rating on `NSLevelIndicator`; linear and circular SwiftUI `Gauge` styles on both platforms. Warning and critical zones, tick marks (macOS), labels, and an editable star rating that VoiceOver can adjust. A gauge that only shows a value lets taps through to the row under it.
- **`CNToolbar`**: the Apple toolbar. On macOS it puts an `NSToolbar` on the window while the widget is mounted (unified, unified compact or expanded, with the window title and subtitle): buttons with badges and the prominent style on macOS 26, segmented groups, menus, a search field (`NSSearchToolbarItem`), spaces, and the sidebar and inspector toggles while the window has a sidebar or inspector. The widget takes no room; the window keeps its frame and gets its own toolbar back when the widget goes away. On iOS 26 it is a Liquid Glass bottom toolbar with grouped items (toolbar badges need iOS 27). Items update in place.
- **`CNSidebar`**: a native sidebar list in your own layout: SwiftUI `List(.sidebar)` on macOS, on Liquid Glass on 26, with sections, symbols, images, badges and selection. On iOS it draws a `CNTabRail` sidebar.

### macOS — the window

- **`CNTabBarNative`** turns the window into a native split view: the tabs become sidebar rows with symbols, badges and selection, beside your Flutter content, which is moved, not recreated. The search tab is the sidebar's search field, and a tab with a `CNNativeList` shows that list instead of the Flutter content. Same API and callbacks as on iOS; View › Show Sidebar (⌃⌘S) is added. `disable()` gives the window back as it was. `bottomAccessory` and `minimizeBehavior` have no Mac counterpart and are ignored.
- **`CNNativeSheet.show`** opens the window's inspector with the same pages, a segmented page switcher and a close button when `dismissible`; it returns `true` on macOS now. Detents have no Mac meaning. The sidebar and the inspector work together.
- **`CNTabRail` and `CNTabScaffold`** draw a native sidebar on macOS instead of a Flutter one.
- **`CNSearchScaffold`** puts its tabs and its search field in the window toolbar.
- Typing, scrolling, right-clicks and full screen keep working in Flutter content inside the split view, and the window comes back as it was after a hot restart.

### Fixed

- **#120: `CNSegmentedControl` follows a press-and-drag across segments.** Its platform view declared no gesture recognizers, so inside a scrolling list Flutter's gesture arena kept every drag and the control only got taps. Taps and horizontal drags now go to the native control, on iOS and macOS; a vertical drag that starts on it still scrolls the list. Thanks to @LucasLau00 for the report and the fix.
- **`CNTabBarNative`: popping its page in code left the bar on screen.** The bar was presented full screen, which takes the Flutter view out of the window; Flutter then drew no frames, so the page's exit animation never finished and its `dispose` (with its `disable()`) never ran. The bar is now presented over the Flutter view and looks the same. The home indicator now follows your app's setting, as on your Flutter screens (Flutter hides it after a few seconds unless the app sets `SystemUiMode.edgeToEdge`). The bar is marked modal for VoiceOver, so the page under it stays out of reach.
- **iOS `CNSearchScaffold` showed an empty tab bar** on iOS 26 and 27. Its fallback tab bar also shows each item's symbol instead of a placeholder circle. Selecting the search tab in code (`currentIndex`) now opens the search field with the keyboard, as a tap does: UIKit never did this on iOS 26 and not reliably on iOS 27. `CNTabBarSearchController.activateSearch()` brings up the keyboard too.
- **macOS: a popover or toolbar no longer stays on the window after a hot restart.**

### Changed

- `CNTabBarNative.enable(isDark: null)` follows the system appearance on macOS; on iOS it stays light, as before.
- `CNTransitionObserver` is exported from the package library. It was public and documented, but only reachable through its own file.

### Checked

Each new control was checked on macOS 27.2 in light and dark, and on the iOS 27 and iOS 26.2 simulators, with real touches on iOS: popover rows, switches, buttons and outside taps; pop-up selection, press-and-drag and scrolling; the editable rating; toolbar segments, menus and badges; the segmented control's press-and-drag. The Swift code was compiled against the iOS 26.0, 26.1, 26.2, 26.4, 26.5, 27.0 and 27.1 SDKs and the macOS 26.5 and 27.2 SDKs, each with its Xcode's Swift version. The Dart code was analyzed and tested with Flutter 3.38 and 3.44, and every page of the example app was compared with 2.2.1 on macOS, iPhone and iPad.

## 2.2.1

> Patch: the iOS part of the package compiles with every Xcode from 26.0 on again (#119). No API changes, no visual changes.

### Fixed — #119 `CNNativeSheet.swift` still failed to build with Xcode 26

2.1.2 moved one cause of the #119 error, but archiving with Xcode 26 then stopped at the sheet's toolbar buttons: "No exact matches in call to static method 'buildExpression'". The buttons were a `ForEach` of toolbar items, and only the iOS 27 SDK (Xcode 27) has a `ForEach` that takes toolbar items. The buttons are now one toolbar item group with the `ForEach` inside it, which every SDK accepts. They share one glass capsule as before: with no, one and two buttons the sheet is pixel-identical to 2.2.0 on the iOS 27 simulator, and with two buttons on iOS 26.2.

### Fixed — `CNTabBarNative` failed to build with Xcode 26.1

The bottom accessory used `tabViewBottomAccessory(isEnabled:)` whenever the compiler was Swift 6.2.1 or newer, but that API first ships in the iOS 26.2 SDK, so Xcode 26.1 stopped with an error. Xcode 26.2 and 26.3, whose compiler reports Swift 6.2, skipped it and showed the empty accessory pill that #93 fixed. The check now asks for the SwiftUI version of the iOS 26.2 SDK instead. Apps built with Xcode 27 are unaffected.

### Checked

The package's iOS Swift code was compiled against the iOS 26.0, 26.1, 26.2, 26.3, 26.4, 26.5, 27.0 and 27.1 SDKs, each with its Xcode's Swift version, and the macOS code against the macOS 26.5 and 27.2 SDKs. All compile. Xcode 16 was never supported (the package uses iOS 26 APIs throughout), and the App Store needs Xcode 26 anyway; the README now says so.

## 2.2.0

> macOS goes native. Every control that has an AppKit counterpart now uses it on every supported macOS (12 and later), not only on macOS 26: buttons, pop-up buttons, sliders, switches, steppers, date pickers, colour wells, segmented controls and the tab bar. Alerts are window sheets, action sheets are menus, search bars are search fields, and image assets and SVGs draw on macOS. New: `CNContextMenu` (right-click on macOS, long press on iOS) and `CNProgressIndicator`. Fixes the macOS hang in #47. Checked on macOS 27.2 and on the iOS 27 and 26.2 simulators; code that only runs on macOS 12–26 was reviewed and forced on macOS 27, not run on those versions.

### Fixed — #47 the example hung on macOS with a debugger attached

Some widgets sent the macOS view a method it did not implement (`setSemanticLabel`, `setInteraction`, `setLabelStyle`, the tab bar's search calls) without awaiting the call. The resulting `MissingPluginException` was uncaught, and a debugger that breaks on uncaught exceptions (the IDE default) paused the UI isolate. On macOS the UI isolate runs on the main thread (merged platform and UI threads), so the whole window stopped with a spinning cursor and no error. With `FLTEnableMergedPlatformUIThread` off the window kept answering but the Flutter content froze, which is why the workaround looked broken. Calls a platform may not implement now treat a missing implementation as "not supported here", the macOS views implement the missing methods, and macOS answers the `beginTransition` / `endTransition` calls `CNTransitionObserver` sends on every route change. A test now checks that every call a widget sends has an answer on macOS.

### macOS — native controls on every macOS

- **`CNButton` and `CNPopupMenuButton`** are AppKit buttons on every macOS. An icon-only button is a circle and a button with a title a capsule; before, every button was drawn as a 44 pt circle with its title spilling out. On macOS 26 the glass styles use the glass bezel, prominent styles `bezelColor` with `tintProminence`, and every style `borderShape` and a `controlSize` that follows the height; `clearGlass` is a borderless button in clear `NSGlassEffectView`. Before macOS 26 they use the push and circular bezels. `labelColor`, font size, family and weight apply. AppKit glass takes its look from the window's appearance, not from what is behind it: over a photo, set `labelColor` and icon colours.
- **`CNSlider`** is an `NSSlider`: tick marks for `numberOfTicks`, `tickValues` and `step`, `neutralValue` on macOS 26, and its colour from the first frame.
- **`CNStepper`, `CNDatePicker`, `CNColorWell`, `CNSegmentedControl`** use their AppKit controls on every macOS, and **`CNSwitch`** a SwiftUI toggle that draws the AppKit switch. `CNSegmentedControl.color` tints the selection and symbol colours apply; `CNDatePicker` compact is the date field with a calendar overlay and wheels the field with a stepper; `CNColorWell` follows `size`.
- **`CNTabBar`** shows each tab's symbol and label, keeps the selected tab readable (it was blue on blue), is no longer clipped at the window's bottom, uses the macOS 27 tabs role (in apps built with the macOS 27 SDK), draws badges, follows item, badge, font and selection changes, and turns a search item into a search tab.
- **`LiquidGlassContainer`** uses `NSGlassEffectView` on macOS 26, with its outline visible (it was clipped), and an `NSVisualEffectView` before 26.
- **Image assets, image bytes, SVGs and custom icons** draw on macOS in `CNIcon`, `CNButton`, `CNPopupMenuButton` (button and items), `CNTabBar` (`imageAsset`, `activeImageAsset`) and `CNGlassButtonGroup`. SVGs are read by `NSImage` (checked on macOS 27.2).
- **Native menus on macOS** (`CNPopupMenuButton`, `CNContextMenu`, `CNActionSheet`) are built the same way: disabled items are greyed out and can no longer be chosen, also inside submenus; destructive items are red; checked items show a checkmark; inline and palette sections end at a separator. Item icons stay visible on macOS 27, which hides them by default, and a single-colour icon with no colour follows the menu's text colour in light and dark. `keepsMenuPresented` has no AppKit equivalent and is ignored on macOS.
- **VoiceOver:** `semanticLabel` reaches VoiceOver on macOS for `CNButton`, `CNPopupMenuButton`, `CNSlider`, `CNSwitch`, `CNSegmentedControl`, `CNStepper`, `CNDatePicker` and `CNColorWell`.

### macOS — dialogs, menus and search

- **`CNAlert`** is a native `NSAlert` shown as a sheet on the window: the default action takes Return, cancel takes Escape, destructive actions are marked, and text fields (secure ones too) sit in the alert. Same API as on iOS.
- **`CNActionSheet`** is an `NSMenu` dropping down from `anchorRect`, or an `NSAlert` sheet without an anchor. Closing it resolves to null.
- **`CNSearchBar`** is a native `NSSearchField` on every macOS (it was a blank area). Escape clears the text, then ends the search and hands the keyboard back to Flutter; an expandable bar behaves like a toolbar search item. New `recentsAutosaveName` keeps recent searches.
- **`CNGlassButtonGroup`** is native Liquid Glass on macOS 26, with badges and menus (it was a blank area). Before 26 it stays a row of native buttons.
- **`CNPopupGesture`** also opens a native menu on a secondary click.
- `CNFloatingIsland` and the experimental `CNGlassCard` spotlight no longer create native views macOS does not have; they draw in Flutter there.

### Added

- **`CNContextMenu`**, a native context menu for any widget. On macOS a right, two-finger or Control-click opens an `NSMenu` at the pointer, also over a background window. On iOS 17.4 and later a long press opens the system menu at the pressed point. Elsewhere it uses the action sheet fallback. It takes the same entries as `CNPopupMenuButton` and reports the chosen path.
- **`CNProgressIndicator`**, a native progress bar or spinner, determinate or indeterminate, with tint and size: SwiftUI's `ProgressView`, which draws `NSProgressIndicator`, on macOS; `UIProgressView` / `UIActivityIndicatorView` on iOS 26 and later; Cupertino and Material fallbacks elsewhere. New enums `CNProgressStyle` and `CNControlSize`.
- **`PlatformVersion.shouldUseNativeControls`**: true on every macOS and on iOS 26 and later, for widgets whose native view is a standard control.
- **`CNSegmentedControl.semanticLabel`**, on iOS too.

### Fixed

- `CNTabBar` did not send a change of an item's `imageAsset`, `activeImageAsset`, image bytes or `customIcon` to the native bar once it was created, and after `setItems` an asset could be swapped for its blurry 1x file. Both are fixed, on iOS and macOS.
- iOS: a raster `imageAsset` in `CNTabBar` was drawn at its pixel size, far larger than the tab; it now fits the item.
- iOS: a PNG or JPG `imageAsset` on a `CNPopupMenuButton` (and wherever a raster asset is loaded with a size) was read at one pixel per point and not fitted, so a @3x icon was drawn three times too large and clipped: the popup's check-circle showed as a blurry zoomed checkmark, and a tinted one showed no icon. Raster assets now use their variant's density and fit the requested size.
- iOS: in debug builds the first SVG an app showed could be missing. SVGKit's device check threw on the first parse, which a warm-up parse raced; the warm-up now runs before any real SVG.
- iOS (#66): uncoloured single-colour image assets on `CNButton` and `CNPopupMenuButton` are now drawn as templates that take the tint or adapt to the glass, as 1.6.0 intended. The check that decides it never ran: Core Graphics rejected the bitmap context it used.
- iOS: `CNButtonConfig.labelFontWeight` was ignored.
- iOS 26/27: a stray outline above the context menu.

### Changed

- The plugin's macOS minimum is 12.0 (it was 11.0; Xcode 27.1 rejects lower deployment targets).

### Example

- Back buttons on macOS for the full-screen pages (Music, Files, iPhone Duo, Native Sheet).
- Captions on the Button page are readable in dark mode.
- New pages: Tab Bar, Search Bar, Glass Button Group, Progress Indicator, Context Menu.
- `lib/mac_page_entry.dart` opens any demo page by name on macOS, for screenshots and checks.

## 2.1.2

> Patch: `CNNativeSheet` failed to compile with some Xcode versions (#119). No API changes.

### Fixed — #119 a build error in `CNNativeSheet.swift`

Building or archiving an app with 2.1.0 or 2.1.1 could stop with "Static method 'buildExpression' requires that 'some ToolbarContent' conform to 'View'" in `CNNativeSheet.swift`, depending on the Xcode version. An availability check sat inside the sheet's toolbar builder, which not every Xcode accepts there. The check now sits outside it, with the same result: on the iOS 27 simulator the sheet is pixel-identical to 2.1.1.

## 2.1.1

> Patch: four fixes contributed by @yagizdo (#115-#118), and a follow-up to #116. Each was reproduced on 2.1.0 and verified with the fix on the iOS 27 simulator; #115, #117 and the #118 alert also on iOS 26.2. The changes below iOS 26 (#116, the #118 segmented control) were verified with the Flutter fallbacks forced on iOS 27 and with widget tests, as no iOS 18 simulator was available. No API changes.

### Fixed — #115 `CNTabBar` dropped split, font and icon size changes made together with a badge

When only the badges changed, the tab bar sent the badges and stopped, so a `split`, `labelFontSize`/`labelFontFamily` or `iconSize` change in the same `setState` never reached the native bar, until a later update that did not also change a badge. Everything changed in one rebuild now goes out together.

### Fixed — #116 the `CNSearchBar` fallback overflowed its parent

Below iOS 26 the fallback bar was as wide as the screen, so in a padded list, column or row it overflowed by the padding, and an expanded bar pushed its Cancel button off screen, where it could not be tapped. The bar now expands into the width its parent gives it, next to Cancel. It also works inside `IntrinsicHeight` and `IntrinsicWidth`. iOS 26 and later are unchanged.

### Fixed — #117 an uncoloured `CNIcon` was black on a dark theme

Without a `color`, the native icon was drawn black whatever the theme, so it almost disappeared on a dark page. That also hit every `CNButton` with an SF Symbol below iOS 26, and the `CNGlassButtonGroup` fallback. It now takes the theme's label colour (black in light, white in dark) and follows theme changes. A given colour, and the hierarchical, palette and multicolour modes, are unchanged.

### Fixed — #118 open modals and pickers follow the system appearance

- **`CNAlert` and `CNActionSheet`** in an app whose theme follows the system kept the old appearance when the system switched while they were open. Under a theme without a brightness they now follow the system; a theme with a brightness still sets theirs.
- **An open colour picker (`CNColorWell`) or compact date popover (`CNDatePicker`)** now switches with the app's brightness too, instead of keeping the one it opened with.
- **The `CNSegmentedControl` fallback** below iOS 26 drew white segments on a dark page. The segments now take the page's background colour.

### Example

- Check pages for #115-#118: `PROBE=pr115` to `pr118`.

## 2.1.0

> A native sheet over the Flutter app: `CNNativeSheet` rests at a few heights, keeps the screen behind it usable, holds a native list and tab bar, and collapses to a glass capsule with only the tab bar.

### Added

- **`CNNativeSheet`: a native sheet over the Flutter app,** drawn by UIKit and SwiftUI (`UISheetPresentationController`). It rests at `CNSheetDetent`s (`collapsed`, `medium`, `large`, a height or a fraction) and can be dragged between them; `collapsed` shrinks a sheet with a tab bar to a glass capsule holding only the tab bar, as Find My's does. Up to `undimmedDetent` the app behind it stays undimmed and keeps taking touches, so a map behind it still pans, and `dismissible: false` keeps it from being dragged closed. On iOS 26 it is Liquid Glass at its partial heights. The content is native: each `CNSheetPage` has a title, buttons beside it (`CNSheetButton`) and a list of `CNListItem`s, and with more than one page a tab bar sits inside the sheet. Checked against Find My's People sheet on iOS 27, at its middle height and collapsed: the title, buttons, rows, separators, capsule and tab bar land within a pixel of Find My's. Flutter widgets cannot be placed inside the sheet, because an iOS app has one Flutter view, and it stays behind. iOS 17 and later.
- **`CNListItem.leadingImage` and `trailingText`,** for a contact photo and a value such as a distance. `CNNativeSheet` rows show them.

### Example

- Native Sheet demo page over a drawn map, and `PROBE=sheet`.

## 2.0.0

> Major: four new native controls (`CNDatePicker`, `CNStepper`, `CNColorWell`, `CNPageControl`), SF Symbol effects in `CNIcon`, clear glass buttons, sliders without a thumb and with tick marks, tab bar items that open a menu (#113, thanks @johan-perso), palettes and inline sections in pop-up menus, and the iOS 27 prominent tab. Three APIs deprecated since 1.3.0 and 1.5.0 are removed, and `CNButtonStyle` gains two values; see "Breaking changes".

### Breaking changes

- **`PlatformVersion.initialize()` is removed.** It has been deprecated since 1.3.0: `PlatformVersion` reads the OS version the first time it is used. Delete the call.
- **`CNTabBarNative.checkIsEnabled()` is removed.** It has been deprecated since 1.5.0. Use the synchronous `CNTabBarNative.isEnabled`.
- **`CNTabBarNative.enable` no longer takes `onSearchSubmitted`, `onSearchCancelled` or `onSearchActiveChanged`.** They have been deprecated and never called since 1.5.0; the search tab reports through `onSearchChanged`. `CNTabBarSearchItem.onSearchActiveChanged` and `CNSearchScaffold.onSearchActiveChanged` are unchanged.
- **`CNButtonStyle` has two new values,** `clearGlass` and `prominentClearGlass`. An exhaustive `switch` over it needs two more cases.

The minimum Flutter and Dart versions do not change.

### Docs — four new showcase screens

The README's "What's new" section shows four new **Showcase** screens of the example app, built only from this package's widgets and recorded on the iOS 27 simulator: a New Event form (date pickers, a stepper, a colour well, pop-up menus), Notes (a "+" tab that opens a menu, and a menu with a formatting palette), a Welcome pager (symbol effects and page dots) and a photo Editor (clear glass buttons and a ticked slider). Run them with `flutter run -t lib/showcase/showcase_app.dart --dart-define=SCENE=event|notes|welcome|editor`.

### Added — `CNDatePicker`

A native date and time picker: `UIDatePicker` on iOS 26+, `NSDatePicker` on macOS 26+. It has `date`, `time`, `dateAndTime` and `yearAndMonth` modes in the `compact`, `inline` and `wheels` styles, with `minimumDate`, `maximumDate`, `minuteInterval`, `tint`, `locale` and `semanticLabel`. The native view reports its size, so the compact pill fits in a `Row` and the inline calendar takes its own height. Its popover opens from the pill and follows the app's theme. A UTC `DateTime` is shown and returned in UTC, a local one in the device's time zone. Below 26 it falls back to `CupertinoDatePicker`, with a pill that opens it in a popup for the compact style.

### Added — `CNStepper`

A native − / + stepper: the system stepper on iOS 26+, an `NSStepper` on macOS 26+, and a Flutter stepper shaped like the iOS 18 one below that. It takes `min`, `max`, `step`, `wraps`, `autorepeat`, `enabled` and a `color`, and VoiceOver reads it as one adjustable element with its `semanticLabel` and value. On iOS 26+ `UIStepper` ignores a tint and has no disabled look, so the native stepper is SwiftUI's, which draws the same control, takes the colour, and dims both buttons while disabled.

### Added — `CNColorWell`

A round colour well: `UIColorWell` on iOS 26+, which opens the system colour picker itself (grid, spectrum, sliders, eyedropper), an `NSColorWell` on macOS 26+, and below that a swatch that opens a sheet of system colours with an opacity slider. It takes `supportsAlpha`, `title`, `supportsEyedropper` (iOS 26) and `enabled`. The picker opens in the app's theme, not the phone's, and VoiceOver reads the well's `semanticLabel` and its colour. `onChanged` always receives an sRGB colour: a Display P3 pick is converted to sRGB and clipped to its gamut.

### Added — `CNPageControl`

Page dots: `UIPageControl` on iOS 26+, and drawn in Flutter with the same geometry on macOS, which has no native page control, and below iOS 26. Pass a PageView's `PageController` as `controller` and the dots follow the PageView, and a tap on them animates it. It takes `backgroundStyle` (automatic, prominent, minimal), `hidesForSinglePage`, `allowsContinuousInteraction`, `enabled` and dot colours. The colours default to the label colours, since UIKit's white dots vanish on a light background.

### Added — SF Symbol effects in `CNIcon`

- **`CNIcon.effect`** runs a `CNSymbolEffect` while it is set: `pulse`, `variableColor`, `scale`, and from iOS 18 / macOS 15 `bounce`, `wiggle`, `breathe` and `rotate`; switching between `drawOff` and `drawOn` (iOS 26 / macOS 26) draws the symbol out and back in. Set it to null to stop.
- **`CNIcon.triggeredEffect`** plays once each time **`effectTrigger`** changes (bounce by default): a bell that bounces on each new message.
- **`CNIcon.replaceTransition`** animates a change of `CNSymbol.name`: `replace`, `downUp`, `upUp`, `offUp`, or `magic` (iOS 18 / macOS 15).
- Effects take a direction, `byLayer` / `wholeSymbol` scope, speed and repeat (`once`, `periodic`, `continuous`). Each needs the OS version that introduced it (iOS 17 / 18 / 26, macOS 14 / 15 / 26); below it, and on other platforms, the icon stays still. Creation params are unchanged when no effect is used.

### Added — clear glass buttons

- **`CNButtonStyle.clearGlass`** and **`.prominentClearGlass`** use `UIButton.Configuration.clearGlass()` / `.prominentClearGlass()` on iOS 26, for buttons over photos and video. With a `glassEffectUnionId` or `glassEffectId` they use `Glass.clear`, tinted for the prominent style. `CNPopupMenuButton` and `CNGlassButtonGroup` take them too. On macOS without those IDs, and below iOS/macOS 26, they look like `glass` / `prominentGlass`.
- The label and icon of a `prominentClearGlass` button are white, as on `prominentGlass`. UIKit's own configuration keeps the dark label colour, which is unreadable on a dark tint. An icon colour overrides the white, and so does `labelColor` on a button without a glass ID.

### Added — thumbless and ticked `CNSlider`

- **`CNSlider.style: CNSliderStyle.thumbless`** draws a media-style slider without a thumb (iOS 26).
- **`numberOfTicks`** or **`tickValues`** draw tick marks, **`allowsTickValuesOnly`** (default true, as in UIKit) snaps to them, and **`neutralValue`** fills the track from a middle value, such as 0 on a -100…100 exposure slider (iOS 26 / macOS 26). Below iOS/macOS 26 the Flutter slider snaps to the same ticks but draws no marks.

### Added — #113 tab bar items that open a menu (thanks @johan-perso)

- **`CNTabBarItem.menuItems`** turns an item into a button that opens a native menu instead of selecting itself, for example a "+" that lets the user pick what to create. It takes the same entries as `CNPopupMenuButton`: items, dividers, subtitles and submenus. The menu opens from a clear button over the item's icon, placed the way the dot badges are found, since a `UITabBarItem` can't carry a menu. The item never gets selected nor calls `onTap`, and its glass still reacts under the finger. Sliding a finger along the bar onto it opens the menu too.
- **`CNTabBar.onMenuSelected(int index, List<int> path)`** gets the item and the path of the chosen entry, as `CNPopupMenuButton.onPathSelected` does.
- Without the iOS 26 native bar (iOS < 26, Android, web), the menu opens as a `CupertinoActionSheet` with a further sheet for each submenu, as `CNPopupMenuButton`'s fallback does. Both now use the same sheet.
- Menu entries show SF Symbols and image assets, not `customIcon`. On the iOS 26 bar with a `searchItem` and on the native macOS bar the item is a plain tab, and the bar is not sent its menus.
- VoiceOver reads each such item once, as the tab it is (the menu button over it is hidden from VoiceOver), and activating it opens the menu.
- `CNPopupMenuButton` and the tab bar now build their menus with the same code (`PopupMenuBuilder.swift`, and `popup_menu_fallback_sheet.dart` for the sheet); `CNPopupMenuButton` behaves as before.

### Added — `CNPopupMenuButton`: palettes, inline sections, items that keep the menu open

- **`CNPopupMenuSubmenu.style`** shows a submenu's items in the parent menu instead of a nested one: `inline` as a section under its label, `palette` as one row of icons (iOS 17+), like the formatting row of a text menu. Their items report the same paths as nested ones. On macOS both are a section with a header; the action sheet fallback lists them in place.
- **`CNPopupMenuSubmenu.elementSize`** (`small`, `medium`, `large`) sets how big its items are (iOS 16+): `small` fits several icons on a row.
- **`CNPopupMenuItem.keepsMenuPresented`** keeps the menu open after the item is chosen (iOS 16+), for actions the user repeats, such as zooming in.
- The same options work in `CNTabBarItem.menuItems`. A menu that uses none of them sends exactly the payload it did before.

### Added — `CNTab.isProminent`, the iOS 27 prominent tab

`CNTabBarNative` can mark one tab as prominent: iOS 27 draws it apart from the others, as a glass circle with its icon at the trailing end of the bar, for the tab users reach for most. A search tab then sits with the other tabs. Below iOS 27, and in apps built with an older SDK, it is a regular tab.

### Fixed

- **Dot badges in right-to-left layouts** were drawn on the mirrored item: the icons are found from left to right, and the first item is the rightmost there.
- **`CNButton` kept its last tint when `tint` was set back to null.** Only non-null tints were sent to the native button, so a button that lost its highlight stayed coloured. It now returns to the colour of a button created without a tint, on iOS and macOS.
- **`CNTab.activeSfSymbol` was never sent to the native tab bar**, so `CNTabBarNative` drew `sfSymbol` on the selected tab too. The selected tab now shows `activeSfSymbol`. The native bar already draws symbols filled, so pick a different symbol rather than the `.fill` one.

### Example

- Showcase scenes `SCENE=event|notes|welcome|editor` (see "Docs" above).
- Date Picker, Stepper, Color Well and Page Control demo pages; symbol effects, clear glass buttons over a photo, and iOS 26 sliders on the icon, button and slider pages.
- Testing screens: `PROBE=datepicker|stepper|colorwell|pagecontrol|controls|symboleffects|clearglass|slider26|tabmenus|prominent|menulayout`. Add `--dart-define=FALLBACK=true` to `stepper|colorwell|pagecontrol|controls` for the Flutter fallbacks.

## 1.9.1

> Patch: six fixes contributed by @yagizdo (#108-#111, #114) and @johan-perso (#112), with review follow-ups, and a fix for a squeezed tab bar on iOS 26. #109, #110, #111 and #112 were reproduced on 1.9.0 and verified with the fix on the iOS 26.2 and iOS 27 simulators. #108 and #114 change only what runs below iOS 26 and were verified by code review and widget tests, as no iOS 18 simulator was available. No API changes.

### Fixed — #108 `CNActionSheet` crashed on a large iPhone in landscape below iOS 26

1.8.3 (#95) set the presentation delegate when the window had a regular width, as on an iPad. A Plus or Pro Max iPhone in landscape has one too, but UIKit still presents the sheet as an alert there, and setting that controller's delegate threw `NSInternalInconsistencyException`. Below iOS 26 the delegate is now set only when the sheet is presented as a popover.

### Fixed — #110 a sheet undid tab bar changes made after the bar appeared

With `autoHideOnModal` (the default), `CNTabBar` removes its native bar while a sheet is up and creates it again when the sheet closes, from the values it was first created with. A badge, label, tint, theme, label font or split layout changed since then came back with its old value. The new bar now gets the current values.

### Fixed — #109 cut or shrunk labels after the tab bar changed width

On iOS 26 and 27 a bar first laid out narrow or invisible, inside `Opacity(0)` or built narrower off screen, kept labels sized for that width: "Favo…", missing labels, or a smaller font. The bar now lays its items out again when its width changes. A bar whose width animates does this on every frame.

### Fixed — #112 the split tab bar with five items, and `splitSpacing`, on iOS 26+

- **A single right item is a circle again with five items**, instead of a narrow pill with its icon and label shrunk. When the two groups are laid out by proportion, the right bar got 1/5 of the width with five items, and iOS 26 draws one item in a bar that narrow as a pill. The right group now gets at least 100 pt, the width it gets with four items on a 402 pt wide phone; two items or more already get enough.
- **`splitSpacing` is the gap between the two glass capsules.** iOS 26 draws each capsule at its content's size and centres it in its bar, leaving about 22 pt of empty bar on each side, so the visible gap was `splitSpacing` plus about 44 pt. The two bars now overlap by that empty part, which holds no item. With the default 12 pt the gap looks like the one in Apple's apps.

### Fixed — `CNTabBar.height` below the bar's own height on iOS 26

On iOS 26 the native bar measures about 97 pt for itself, the top 14 of them room for the selection pill. With a smaller `height`, such as 85, the glass capsule came out short and the labels sat on the icons. On iOS 26 such a bar now keeps its own height at the bottom of the box, its transparent top reaching above it; the space it takes in the layout does not change. Taller heights, and iOS 27, are unchanged.

### Fixed — #111 native widgets and modals follow the app theme

- **`CNSearchBar`, `CNFloatingIsland` and `CNGlassButtonGroup`** read the theme only when they were created. After a switch to dark they stayed light-styled on iOS 27; on iOS 26.2 the glass followed the backdrop, but the search placeholder stayed light. They now switch with the theme, as `CNButton`, `CNSlider` and the other controls already did.
- **`CNActionSheet` and `CNAlert`** opened in the system appearance instead of the app theme, so a light app on a dark phone got a dark sheet. Both now open in the app's brightness.

### Fixed — #114 tab badges below iOS 26

Below iOS 26 `CNTabBar` draws a Flutter fallback, which ignored `CNTabBarItem.badge` and `dotBadge`. Both fallback bars, with and without a `searchItem`, now draw them at the size and place `UITabBarItem` uses on iOS 18, and VoiceOver reads the count as the tab's value. Badges sit on the leading side in right-to-left layouts, keep their size with large text, and appearing or clearing no longer rebuilds the icon. `CNTabRail`'s fallback badge now uses the dark system red in dark mode.

### Example

- Testing screens for #109 / #110 (`PROBE=pr109fade|pr109narrow|pr110`, with `--dart-define=OBSERVER=true` for #110), #111 (`pr111`), #112 (`split5`), the iOS 26 height fix (`overlap`), and issues #60, #68 and #70 (`issue60|issue68|issue70`).

## 1.9.0

> Minor: subtitles and submenus in `CNPopupMenuButton` (#106, thanks @johan-perso), `CNTabBarNative.enable(showCloseButton:)`, fixes from @tgrushka (#94) and @Honahec (#107), and a new pub.dev page with native recordings of every component. Nothing changes for code that does not use the new options; `CNPopupMenuButton.onSelected` becomes nullable (see below).

### Docs — a new pub.dev page

The README opens with recordings of the example app's new **Showcase** screens (Display & Brightness, Files, Photos, Account, Music and iPhone Duo), built only from this package's native widgets and recorded on the iOS 27 simulator, followed by a close-up of each component and a Contributors section. The pubspec screenshots are the new showcase and four of the recordings, 2.5 MB instead of 6.4 MB.

### Added — subtitles and submenus in `CNPopupMenuButton`

- **`CNPopupMenuItem.subtitle`** shows a second line under the label: `UIAction.subtitle` on iOS, `NSMenuItem.subtitle` on macOS 14.4+, a smaller line in the `CupertinoActionSheet` fallback.
- **`CNPopupMenuSubmenu`** opens a nested menu of `items`, which can hold further submenus. It takes the same label, subtitle, icon and `enabled` options as an item. It is a nested `UIMenu` on iOS and an `NSMenuItem.submenu` on macOS; the fallback opens it as a second action sheet. `UIMenu` has no disabled state, so a disabled submenu is shown as a disabled action and cannot be opened.
- **`onPathSelected(List<int> path)`** is called for every selection with the path to the selected item, one index per level, dividers included: `[3]` for `items[3]`, `[2, 1]` for the second entry of the submenu at `items[2]`.
- **`onSelected` is now optional.** It keeps its index, and for an item inside a submenu it gets the index of the top-level submenu it is under, so every selection reaches whichever callback is set. A debug assertion requires at least one of the two callbacks, and another one `onPathSelected` when `items` contain a submenu, since `onSelected` alone cannot tell which of its items was chosen. Its type is now `ValueChanged<int>?`: call sites compile unchanged, but code that calls `button.onSelected(i)` on a `CNPopupMenuButton` needs a `?.` or `!`.

Verified on the simulator (iPhone 17, iOS 26.0) and on macOS 26.2: subtitles, nested submenus, a disabled submenu, and the values both callbacks receive.

The platform channel only gains keys: a level that uses no subtitle and no submenu is encoded to exactly the arrays it was before (covered by a test), and `itemSelected` still carries `index`, now with `path` beside it. Entries are now encoded by one recursive function, `encodePopupMenuEntries`, shared by creation and `setItems`, which also builds each submenu's level.

### Changed — `preserveTopToBottomOrder` uses the system's fixed order on iOS 16+

`preserveTopToBottomOrder` reversed the top-level items itself when the button sat in the lower 60 % of the screen, so that a menu opening upward still read 1, 2, 3 from the top. That reversal cannot reach a submenu: opened from a button at the bottom of the screen, its items showed in reverse. On iOS 16+ the option now sets `preferredMenuElementOrder = .fixed`, which keeps the given order whichever way the menu opens, submenus included; the top level reads the same as before. On iOS 15 the reversal is unchanged.

### Fixed — a `customIcon` after a divider showed another item's icon

The rendered custom icons were collected with one slot per entry, dividers included, but read back with a counter that only counted items. After the first divider every item read the slot before its own: the icon of the previous item, or the divider's empty one. The icons are now looked up by the icon itself (icon, size and colour), which submenus needed anyway, and which also finds them again after a rebuild whose items are new objects.

### Fixed — the `CNPopupMenuButton` fallback ignored `enabled`

The `CupertinoActionSheet` used below iOS 26 and on other platforms reported a disabled item when tapped and opened a disabled submenu. Both are now dimmed and ignore taps.

### Added — `CNTabBarNative.enable(showCloseButton:)`

`showCloseButton: false` hides the close button in each tab's navigation bar, for a root-mode app whose tab bar is the whole app; it then closes only through `disable()`. Defaults to `true`, as before.

### Fixed — #94 `CNTabBarNative` showed an empty accessory pill on iOS 26.1+ (#93)

Since iOS 26.1, `tabViewBottomAccessory` draws its pill even around an empty view, so `bottomAccessory: null` and `setBottomAccessory(null)` left an empty glass pill above the tab bar. The accessory is now disabled when there is none, through the iOS 26.1 `tabViewBottomAccessory(isEnabled:)`; switching it on and off keeps the selected tab. Apps built with Xcode 26.0, whose SDK lacks that call, keep the previous one. Verified on iOS 26.0, 26.2 and 27.0 simulators.

### Fixed — #107 `CNTabBar` resent its items on the first rebuild when `iconSize` was set

The native bar's `iconSize` was not remembered at creation, so the first rebuild after it (a theme change, any parent `setState`) saw a changed size and replaced every tab item of a bar that was already up to date. Bars without `iconSize` were not affected.

### Example

- New Testing screen: *PopupMenu subtitles & submenus*, with nested and disabled submenus, a custom icon after a divider, and a log of both callbacks.
- Testing screens for #94 (*TabBarNative null accessory*, `PROBE=pr94`) and for popup menu icons after a rebuild (`PROBE=pr106`), and widget tests for #107 and the popup menu fixes.

## 1.8.3

> Patch: six fixes contributed by @yagizdo (#95-#100). Each was reproduced on 1.8.2 and verified with the fix on the iOS 27 simulator (#100 also on iOS 26.0 and 26.2), and all six together on an iPhone with iOS 27.2; #95 by code review, as no iOS 18 simulator was available. No API changes.

### Fixed — #98 the tab bar selection jumped through every tab when the bar appeared (#101)

Right after a native `CNTabBar` was created, the label-refresh workaround (#6) selected each tab in turn, yielding to the run loop between them, so the Liquid Glass pill visited every tab — twice — before resting on `currentIndex` (#35, #101). The cycle now runs in one block without animation, so only the final state is drawn, in single and split mode; labels still render. It also no longer turns UIKit animations off app-wide during each cycle. Because a cycle can no longer be interrupted, two cycles can no longer overlap and restore the wrong tab after a sheet closes (#86).

### Fixed — #97 a flat Flutter tab bar flashed before the Liquid Glass bar

On iOS 26 and later every new `CNTabBar` showed the pre-iOS 26 `CupertinoTabBar` fallback for a frame or two (longer in debug builds) while the native bar was prepared. The slot now stays empty, at the bar's height, until the native bar lands. Added on top: if native preparation fails and every retry is used up, the bar shows the fallback after all, so a failure never leaves an app without a tab bar.

### Fixed — #100 `labelFontFamily` and `labelFontSize` on the native bar

The native bar now draws the label font itself: the appearance carries it before the items exist, and a change at runtime sets the items again so their views pick it up. `labelFontSize` without `labelFontFamily` now sizes the system font (SF Medium, SF Semibold in the selection pill), setting both back to null restores the native label, and a taller label moves the icon up by half its extra height and itself down by half, so the two stay clear of each other. This replaces 1.8.2's label override, which is reduced to letting a custom-font title shrink to fit a narrow tab — the lone tab in split mode.

### Fixed — #96 taps on a native `CNIcon` inside a button were lost

`CNIcon` draws SF Symbols in a `UiKitView`, whose recognizer won the gesture arena over an enclosing `CupertinoButton` or `GestureDetector`: the button dimmed but `onPressed` never ran, and only taps on the padding counted. The icon now stays out of the arena while keeping its hit area. This affects the iOS < 26 fallbacks of `CNButton.icon`, `CNPopupMenuButton` and the `CNTabBar` fallback, and any app that puts a `CNIcon` in its own button.

### Fixed — #99 `CNIcon` showed a filled circle before its native view (debug builds)

While `PlatformViewGuard` waits after a cold start or hot restart (debug and profile builds only), `CNIcon` drew a filled circle for SF Symbols and image assets. The slot now stays empty at the icon's size until the native view lands.

### Fixed — #95 `CNActionSheet` crashed on iPhone below iOS 26

Below iOS 26 a compact-width action sheet is presented by a controller that throws when its delegate is set. The delegate is now set only on iOS 26 and later or for popover presentations, and cleared only when it was set.

### Example

- Testing screens for #96 / #99 (`CNIcon` taps and placeholder), #97 / #98 (tab bar mount) and #100 (label font at runtime), and an integration test that taps a `CNIcon` inside a button through the gesture arena. `pr_probe_entry.dart` gains `PROBE=pr86|pr96|pr97|pr100` and `PROBE=tour`, which plays them one after another for a device recording.

## 1.8.2

> Patch: three `CNTabBar` fixes (#82, #103, #104) and one addition (#105, `CNTabBarItem.dotBadge`). Nothing changes for bars that do not use a custom label font, image assets in the fallback, items that change at launch, or dot badges.

### Fixed — #82 `labelFontFamily` had no effect on iOS 26 and 27

Two causes. `CupertinoTabBarPlatformView` built the bar's first `UITabBarAppearance` before reading `labelFontFamily` / `labelFontSize`, so a font passed at creation never reached it (found by @johndavid92 in PR #82). And since iOS 26.2 the Liquid Glass `UITabBar` ignores the `.font` in `titleTextAttributes` altogether, whether set on the appearance or per item (Apple Developer Forums thread 809225, FB21291879). The simulators for iOS 26.0 and 27 ignore it too.

The font is now read before the bars are built, and the bar puts its appearance's font on the tabs' title labels after every layout itself: both copies the Liquid Glass bar keeps of each title, re-measured, and allowed to shrink a little rather than truncate when a custom font is wider than a tab (the lone tab in split mode). Bars without a custom font are not touched.

Verified before and after on the simulator, iOS 27.0 and 26.0, in single and split mode: first appearance, selection changes, `setFont` from a size change, `setFont` sent straight to the native channel, remount, and a sheet round-trip.

### Fixed — #103 the bar could stay on its Flutter fallback when its items changed at launch

`_prepareCreationParams` awaits several times and read `widget.items` again after each await. When an app changed its items in between (a tab added once its data loads), it indexed a list built for the old items past its end; the error was swallowed and nothing prepared the bar again, so it stayed on the Flutter fallback for the session. A smaller window let the native bar appear with the old items. Preparation now uses one snapshot of the items, prepares again when the items change before the native bar exists, and logs and retries a failed preparation twice. Reported from the Kinetrio app.

Verified on the simulator (iOS 27.0, 26.0) by adding a fifth tab after the first frame and 16, 40 and 100 ms later: before, the fallback stuck or the bar kept four tabs; after, five tabs on the native bar every time.

### Fixed — #104 image assets drew black in the fallback

The Flutter fallback passed an `imageAsset` to `CNIcon` without a colour, so template images ignored the bar's active and inactive colours and drew black. They now take those colours, as the native bar tints them; an asset with a `color` of its own keeps it.

### Added — #105 `CNTabBarItem.dotBadge`

`badge: CNTabBarItem.dotBadge` shows a small red dot instead of a count. `UITabBarItem` has no dot badge, and on iOS 26 and 27 a badge keeps one size whatever its text, so `CNTabBar` draws the dot at the top-right of the item's icon itself, in single and split mode, and `CNTabRail` draws it too. The dot views are kept across layouts, so the bar does not lay itself out again on every frame (checked: no layouts while idle). Requested from the Kinetrio app.

### Example

- New Testing screens: *#103 / #104: TabBar items change early* and *#105: TabBar dot badge*; the PR #82 screen gains *Next tab*. `pr_probe_entry.dart` opens them with `PROBE=pr82|issue103|issue105`, and `AUTO=true` steps all three screens through their cases for device screenshots.

## 1.8.1

> Patch: `CNTabRail` (and so `CNTabScaffold`'s rail and sidebar) now draws image assets, and the first SVG image an app loads no longer occasionally fails to draw. No API changes.

### Fixed — `CNTabRail` ignored `imageAsset` / `activeImageAsset`

`CNTabRail` takes the same `CNTabBarItem`s as `CNTabBar`, but drew only SF Symbols and custom icons, so a tab set built from `CNImageAsset`s showed placeholder circles in the rail and the sidebar — including when `CNTabScaffold` moved tabs to the side on iPhone Duo. It now draws image assets (SVG or raster, from an asset path or `imageData`, with resolution variants) in both styles, natively and in the Flutter fallback, with the same priority as `CNTabBar`: `imageAsset` > `customIcon` > `icon`, and `activeImageAsset` for the selected tab when given. As in the system tab bar, icons are tinted and drawn at a fixed size.

### Fixed — the first SVG image could fail to draw

`SVGImageLoader` starts a warm-up parse on a background queue the first time it is used, and SVGKit's parser is not thread-safe. An SVG parsed on the main thread at the same moment could come back empty and fall back to a placeholder. Seen once on the first `imageAsset` of a `CNTabRail`; the same loader serves `CNTabBar`, `CNButton`, `CNIcon` and `CNPopupMenuButton`. SVG parsing is now serialised.

## 1.8.0

> Minor: iPhone Duo support (#102) through four new public APIs — `CNTabScaffold`, `CNTabRail`, `CNFoldable` / `CNFoldableScope` — a new `sidebarOnWideScreens` option on `CNTabBarNative.enable`, and VoiceOver names for native controls (#88) through a new `semanticLabel` on `CNButton`, `CNPopupMenuButton`, `CNSwitch` and `CNSlider`. Nothing changes for apps that do not use them.

### Added — #102 iPhone Duo: tabs that move to the side, and a foldable API

iPhone Duo (iOS 27.1) has an outer display and a larger inner display, and can stand partially open in a book or tabletop pose. On the outer display, and on the inner display in landscape, iOS moves the status bar and the tab bar to a vertical bar on one edge — but only for system containers. See the README's *iPhone Duo (foldable)* section.

- **`CNTabBarNative`** is a system container, so it gets the vertical bar with no code change once the app is built with Xcode 27.1. New `sidebarOnWideScreens: true` turns the tabs into a native sidebar on the open inner display (`.sidebarAdaptable`, with the sidebar as the default placement): beside the content in landscape, behind a sidebar button in portrait.
- **`CNTabScaffold`** brings the same behaviour to `CNTabBar`, which as a standalone bar never turns vertical. It shows a `CNTabBar` at the bottom, swaps it for a `CNTabRail` in the vertical-bar column whenever iOS uses one (moving it clear of the camera region), and with `sidebarOnWideScreens` shows a sidebar on screens at least 600 pt wide. The body stays mounted across every change, so folding never resets the page.
- **`CNTabRail`** is a vertical tab bar taking the same `CNTabBarItem`s: icons in a Liquid Glass capsule (`rail`), or icon-and-label rows in a glass panel (`sidebar`). Badges, custom icons, VoiceOver labels and the selected trait are supported; Cupertino-drawn fallback below iOS 26.
- **`CNFoldable`** reports the hinge (`UIHingeInteraction`: closed / partially open / fully open, and the angle), the physical side of the vertical bar, and the reserved regions — the fold and the camera — in Flutter's logical coordinates. **`CNFoldableScope`** exposes it to `CNFoldable.of(context)` and adds the active fold and the camera to `MediaQuery.displayFeatures`, which Flutter does not populate on iOS itself, so Flutter's dialogs and popups keep clear of the fold.

The iOS 27.1 APIs are compiled only with the iOS 27.1 SDK (`canImport(UIKit, _version: 9127.0.85)`). Built with an older Xcode the package still compiles, `CNFoldable` reports `CNFoldableState.unsupported`, and `CNTabScaffold` keeps a bottom bar.

Requested by @mark8055 (#102). Verified on the iPhone Duo simulator (Xcode 27.1, iOS 27.1, Flutter 3.44.0) in every pose: closed (vertical rail, 0°), open in landscape (vertical rail, 180°) and portrait (bottom bar or sidebar), book pose (a layout split left and right at the fold) and tabletop pose (split above and below it), and a cold start while unfolded.

### Added — #88 VoiceOver names for native controls, and an Accessibility section

- **`semanticLabel`** on `CNButton` (and `CNButton.icon`), `CNPopupMenuButton` (and `.icon`), `CNSwitch` and `CNSlider`: what VoiceOver reads for the native control. Without it, an icon-only button is read by its SF Symbol's built-in name — the example app's theme toggle was announced as "do not disturb", the name of the `moon` symbol — and a switch or slider has no name at all, because a native control cannot merge with the Flutter text beside it. The label is applied natively (the button's, slider's and SwiftUI toggle's accessibility label) and on the Flutter fallbacks.
- **`CNTabRail`** supports the Large Content Viewer, like the system tab bars: its icons keep a fixed size, and with a large text size a long press shows the item enlarged.
- **README *Accessibility* section:** what VoiceOver gets from each native widget, Dynamic Type, the Large Content Viewer, and a Flutter engine limitation that affects VoiceOver touch exploration over scrolling lists (flutter/flutter#194389).

Requested by @tgrushka (#88). Checked through the iOS accessibility tree on the iPhone Duo simulator (iOS 27.1): the names, roles and values of buttons, menus, the slider, switches, the segmented control and the rail, before and after `semanticLabel`.

### Changed — package

- `misc/` (the README's images and videos) and `tool/` (development scripts) are no longer published; the README already loads its media from GitHub. The archive is about 8 MB smaller.
- The pub.dev screenshots open with the iPhone Duo animation.

### Example app

- New *iPhone Duo* page (Navigation): a live hinge gauge, a player that splits at the fold, an even-numbered grid that reflows, and an overlay of the reserved regions.
- The home list now keeps clear of the iPhone Duo outer display's vertical status bar.
- The debug banner is off, so the light/dark toggle in the top-right corner can be tapped on macOS (#88).
- The icon-only buttons in the navigation bar have VoiceOver names.
- The macOS deployment target is 12.0: Xcode 27.1 rejects anything lower.

## 1.7.0

> Minor rather than patch: three new public APIs (`CNActionSheet`, `CNAlert`, `CNTabBar.precacheIcons`), and native widgets under a `CupertinoApp` whose theme leaves `brightness` unset now follow the system brightness instead of coming up light.

### Fixed — #80 Swift Package Manager builds fail on CocoaLumberjack 3.10.0

SVGKit 3.0.0 lets CocoaLumberjack resolve to 3.10.0 (released 2026-09-21), which requires iOS 15, while SVGKit's own target still declares iOS 9 (built as 12.0). Xcode's target-integrity check then rejects every Swift Package Manager build of an app that depends on this package: `The package product 'CocoaLumberjack' requires minimum platform version 15.0 for the iOS platform, but this target supports 12.0`. CocoaPods builds were not affected.

**Fix:** the iOS manifest caps CocoaLumberjack to `3.7.0..<3.10.0` and lists its product on the plugin target, which is what makes Swift Package Manager apply the cap. It can go once SVGKit ships a release with its own cap. An app that already resolved 3.10.0 may need Xcode's *File → Packages → Reset Package Caches* (or a deleted `Package.resolved`) to pick the cap up.

Reported by @dogankarakus, fixed by @yagizdo (PR #83). Verified with a fresh Swift Package Manager app on Flutter 3.44.0: 1.6.0 resolves CocoaLumberjack 3.10.0 and fails to build; this release resolves 3.9.1 and builds.

### Added — #78 `CNActionSheet`, a native action sheet

`CNActionSheet.show` presents a real `UIAlertController` in `.actionSheet` style on every supported iOS version, so the sheet is the system control: destructive red, disabled actions, VoiceOver, Dynamic Type, and the Liquid Glass look on iOS 26. Pass `anchorRect` to anchor it to the control that opened it; from iOS 26 that is how action sheets present on iPhone as well as iPad. Other platforms fall back to `CupertinoActionSheet`. See the README's *Action Sheet* section.

Because it is a UIKit presentation rather than a Flutter route, inline CN widgets on the page stay mounted while it is open. Under a Flutter `CupertinoActionSheet` route, `ModalHideMixin` tears them down and recreates them on dismiss.

Hardened before release:

- **iPad:** an unanchored sheet whose presenter reports compact width (an iPad form sheet, for example) got no popover source, and UIKit throws on that. Whether a synthetic source is needed is now decided by the device and the window, not the presenter.
- A sheet with no `cancelLabel` and no *enabled* action is refused (asserts in debug, resolves to `null` without presenting in release). Below iOS 26 such a sheet cannot be dismissed. Previously only a sheet with no actions at all was refused.

Contributed by @yagizdo (PR #78). Verified on an iPhone (iOS 26.5.2): system look, anchored presentation, inline widgets stay mounted, an outside tap resolves to `null`, and back-to-back, superseding and chained calls all resolve. The unanchored iPad path was checked on an iPad Pro simulator.

### Added — #79 `CNAlert`, a native alert with text fields

`CNAlert.show` presents a `UIAlertController` in `.alert` style: default, cancel and destructive actions, disabled actions, and text fields (secure entry included) whose contents come back in `CNAlertResult.textFields`. Other platforms fall back to `CupertinoAlertDialog`. On iOS a second `show` replaces the alert on screen and resolves the first call to `null`. Configurations UIKit cannot render (no enabled action, two cancel or two default actions) assert in debug. See the README's *Alert* section.

Contributed by @yagizdo (PR #79). Verified on an iPhone (iOS 26.5.2): system look, typed text returned, inline widgets stay mounted, back-to-back and chained calls resolve.

### Added — #73 `CNTabBar.precacheIcons`

A bar whose items use `customIcon` renders those icons to images before its native view can be created, so its first mount showed the Flutter fallback bar for a few frames: a visible flash when the bar appears right after the native splash. `CNTabBar.precacheIcons(items, iconSize: …)` renders them into the existing icon cache ahead of time. Pass the same items and `iconSize` as the bar.

Reported and contributed by @TjarkGomollaDev (PR #90). On an iPhone (iOS 26.5.2, release build), a first mount showed the fallback for 5 frames (113–281 ms); after `precacheIcons` it showed 1 frame (49–50 ms), the same as a mount with cached icons. That last frame stays in every case because the bar builds its creation parameters asynchronously.

### Fixed — #76 `CNPopupGesture` menu invisible until a hot reload, wrong item index

- The menu sat under `Opacity(animation.value)`, which `showGeneralDialog`'s page builder reads once (0.0) and never rebuilds, so the menu stayed invisible until a hot reload. The route's transition already fades it in, so the wrapper is gone.
- Every item reported the same out-of-range index (one shared counter). Each item now reports its own index, dividers excluded.
- SF Symbol icons were drawn as a placeholder circle. They now render through `CNIcon`.

Reported by @dogankarakus. Fixed in PR #89 and verified on an iPhone (iOS 26.5.2).

### Changed — #84 widgets follow the system brightness when the theme sets none

`ThemeHelper` read `Theme.of(context).brightness`, which under a `CupertinoApp` comes from the Cupertino theme with a **light** fallback. An app whose `CupertinoThemeData` leaves `brightness` null, i.e. follows the system, therefore created its native widgets light on a dark device. It now uses `CupertinoTheme.brightnessOf(context)`, which falls back to the platform brightness. `CNSearchBar`, `CNFloatingIsland`, `CNGlassCard` and `CNToast` now take their brightness from `ThemeHelper` too.

Apps that set `brightness` explicitly see no change. An app that left it null and relied on the light result now gets dark widgets on a dark device.

Contributed by @yagizdo (PR #84). Verified on an iPhone (iOS 26.5.2) with the theme set to none, dark and light.

### Known limitations

- iOS 26.2 and later ignore custom tab bar title fonts, so `CNTabBar.labelFontFamily` and `labelFontSize` have no visible effect there (Apple Feedback FB21291879). Verified on iOS 26.5.2, both through `UITabBarAppearance` and per item.

## 1.6.0

> Minor rather than patch because `CNGlassEffect` gains a value (`clear`). That is source-breaking for anyone with an exhaustive `switch` over the enum. 1.5.5 was tagged during development and never published; everything it contained is here.

### Added — #69 `CNGlassEffect.clear`, and `LiquidGlassConfig.effect` is now honoured

`LiquidGlassConfig.effect` was serialised over the channel as `'effect': config.effect.name`, parsed natively, stored, handed to the SwiftUI view and even used as an `.animation(_:value:)` key — and then `glassEffectForConfig()` ignored it and hardcoded `Glass.regular` on both iOS and macOS. `CNGlassEffect.regular` and `CNGlassEffect.prominent` therefore rendered identically, and SwiftUI's third variant, `Glass.clear`, was unreachable.

`clear` matters for glass over imagery: `regular` frosts what is behind it, `clear` lets it through — the treatment Apple's own media controls use over video and artwork.

**Fix:** `CNGlassEffect.clear` is added and both containers honour the value they were already being given.

**`prominent` is unchanged and still falls back to `regular`** — SwiftUI's `Glass` has no prominent counterpart to map onto. The enum value is kept so existing code compiles and so the mapping can be filled in later; it is now documented as a fallback rather than left to be discovered by screenshot. Note also that `clear` barely blurs, so content layered on top of it needs its own contrast handling (a shadow or scrim) in a way `regular` does not.

Reported and fixed by @johndavid92 (PR #69). Verified on an iPhone 16 Pro / iOS 26 simulator with panels of identical size and position over vertical stripes that never vary along y — so every panel sees a pixel-identical backdrop and any difference is the glass alone. RMSE between panel interiors:

| comparison | RMSE |
|---|---|
| before — `regular` vs `prominent` | 0.0010 |
| *noise floor (same panel shifted 1px)* | *0.0027* |
| after — `regular` vs `prominent` | 0.0010 (unchanged) |
| after — `regular` vs `clear` | 0.337 |

Before the fix the two effects differed by less than a one-pixel shift of the same image: peak difference 1/255, zero differing pixels at 2% fuzz. macOS could not be built in the verification environment (pre-existing Swift Package Manager scaffolding issue, unrelated to the change), so the macOS `glassEffectForConfig` body was type-checked against the MacOSX26.0 SDK directly instead.

`CNGlassButtonGroup` still hardcodes `Glass.regular` in `GlassButtonSwiftUI.swift` on both platforms — a separate surface that does not take `CNGlassEffect`, left for a follow-up.

### Fixed — #66 Uncoloured `imageAsset` icons don't adapt to Liquid Glass

An `imageAsset` supplied without an explicit `color` was handed to UIKit as a non-template `UIImage`, so it kept its baked pixels. On an iOS 26 glass button the material resolves its light/dark appearance from the **backdrop**, so a black-baked glyph over a dark backdrop went invisible — and a white-baked one did the same over a light backdrop. `customIcon` and SF Symbols already receive `.alwaysTemplate` and were unaffected, which is what made the inconsistency easy to miss until an app mixed the two.

**Fix:** uncoloured image assets are rendered as templates in `CupertinoButtonPlatformView` and `CupertinoPopupMenuButtonPlatformView`, so the control's tint — and Liquid Glass's automatic foreground adaptation — applies. Explicit `imageAsset.color` values keep their existing baked-tint behaviour.

Templating is gated on the artwork actually being single-colour. `.alwaysTemplate` keeps only the alpha channel: lossless for a black glyph or a grey stroked SVG, but it flattens anything multi-colour to a silhouette. `ImageUtils.isEffectivelyMonochrome(_:)` samples the image on a capped 32×32 grid, compares only near-opaque pixels (so antialiased edges don't read as a second colour) and returns on the first distinct colour — so **multi-colour assets are left exactly as they were**.

Also in this change:

- `GlassButtonSwiftUI.effectiveIconColor` was `tint ?? iconColor`, so a control-level tint overrode an explicit per-icon colour. Now `iconColor ?? tint`.
- The `setButtonIcon` template pass is scoped to image assets. Applied to every icon source it would also template SF Symbols, so a `multicolor`/`palette` symbol without an explicit colour rendered correctly on creation and then flattened after any icon update.

**Behaviour change:** the plain `glass` style no longer sends a forced theme-accent tint from Dart, so the native side can resolve its own foreground. On iOS 26 this is mostly invisible for **icons** — `UIButton.Configuration.glass()` already overrode the image foreground, so a glass SF Symbol rendered as the adaptive system colour rather than the accent even before this release. It *is* visible on glass button **labels**, which now use the system label colour instead of `CupertinoThemeData.primaryColor`. Set `CNButton.tint` explicitly to keep an accent-coloured glass label. `prominentGlass` keeps its accent fallback, and the pre-iOS-26 fallback still reads `primaryColor` from the Cupertino theme.

Reported and fixed by @azharul-islam (PR #66). Reproduced and verified on an iPhone 16 Pro / iOS 26 simulator: over a black backdrop in light mode, a black-baked `imageAsset` was invisible on the glass before the fix and adapts to white after, while a deliberately four-colour asset keeps all four colours.

### Fixed — #67 `customIcon` glyphs pixelated on thin strokes

`iconDataToImageBytes` painted the glyph at 1× `fontSize`, then the "scale to fill" re-blit **upscaled** the cropped ink — icon fonts pad their glyphs inside the em box, so the ink is smaller than the requested `size`. At 1× there is no sub-pixel detail to upscale from, so thin strokes (chevrons, checkmarks, plus signs, outline glyphs) came out with visible staircase edges. Every `customIcon` path in the package routes through this function: `CNButton`, `CNPopupMenuButton`, `CNTabBar`, `CNIcon`, `CNGlassButtonGroup`.

**Fix:** the glyph is rasterised onto a canvas scaled to 2× the device pixel ratio, and the re-blit downscales with `FilterQuality.high` instead of the `Paint()` default of `FilterQuality.none`. Output dimensions are unchanged.

Measured on an iPhone 16 Pro / iOS 26 simulator against a ground-truth render — mean absolute alpha error, chevron at 20 pt, 3× screen:

| | intermediate buffer | MAE |
|---|---|---|
| before | 27k px | 7.00 |
| `FilterQuality` change alone | 27k px | 6.82 |
| **2× canvas + `FilterQuality.high`** | **108k px** | **2.98** |
| 4× linear (font *and* canvas) | 434k px | 1.78 |

The `FilterQuality` change on its own is close to a no-op — the re-blit is only a ~1.1× upscale, so the filter barely matters and it measured *worse* on 5 of 12 glyph/size combinations. The intermediate resolution was the actual problem. The last row is what PR #67 originally proposed; it measures better but is not distinguishable at real icon sizes, and it costs 16× the pixels in a buffer that is walked pixel-by-pixel to find the ink bounds.

Reported and fixed by @azharul-islam (PR #67), refined to 2× on merge.

### Performance — `iconDataToImageBytes` is now memoised

There was no cache on icon rasterisation, and `CNButton` and `CNIcon` build `FutureBuilder(future: iconDataToImageBytes(...))` inside `build()` — so every rebuild re-ran three canvas passes plus a pixel-by-pixel scan of the intermediate buffer.

Results are memoised per (glyph, font, size, colour, device pixel ratio). Futures rather than results are cached, so concurrent callers share one rasterisation; and because `FutureBuilder` only re-subscribes when its future's identity changes, those widgets now keep their snapshot across rebuilds instead of dropping back to a blank placeholder. The map is capped at 256 entries with oldest-first eviction, since `size` is caller-supplied and can be animated. `clearIconImageCache()` is exported for tests and for apps that swap icon fonts at runtime.

### Example app

- New: `Testing → PR #66: glass imageAsset tint` — puts the same artwork through SF Symbol, `customIcon`, uncoloured `imageAsset` and explicitly coloured `imageAsset` on a glass button, over a selectable backdrop (black / white / photo / split) and either brightness. Includes a deliberately four-colour row as the regression check for template flattening, plus popup-menu and button-group rows.
- New: `Testing → PR #67: icon supersampling` — renders the same glyph through the renderer with the supersample factor and `FilterQuality` exposed as separate knobs, blown up nearest-neighbour so real pixels are visible, with mean-alpha-error and intermediate-buffer cost per variant.
- New: `Testing → PR #69: LiquidGlass config.effect` — one panel per `CNGlassEffect.values` over vertical stripes that never vary along y, so every panel sees a pixel-identical backdrop and two panels that render differently can only differ because of the glass. Backdrop switches to a photo for the over-imagery case.
- New: `example/lib/pr_probe_entry.dart` — an alternate entrypoint that boots straight into one test page in one configuration via `--dart-define`, for capturing before/after screenshots without tapping through the demo list.

---

## 1.5.4

### Fixed — #64 `LiquidGlassContainer` glass renders short in the bottom safe area

When a `LiquidGlassContainer`'s frame reached into the bottom safe area — the common "floating bottom panel" layout on home-indicator devices — the native glass stopped short of the frame it was given. Flutter-drawn children stayed in the right place, so they visually spilled outside the glass.

**Cause:** `LiquidGlassContainerPlatformView` hosts the SwiftUI glass in a `UIHostingController`, which propagates the screen's safe area into its SwiftUI content. Where the platform view's frame overlapped the home-indicator inset, the hosted `GeometryReader`/shape was inset by that overlap, so the glass filled only the reduced size.

**Fix:** `self.hostingController.safeAreaRegions = []`, matching the intent of the existing `safeAreaInsets` override in `CupertinoSwitchPlatformView.swift`. `safeAreaRegions` is iOS 16.4+ and the class is already `@available(iOS 26.0, *)`, so no extra availability guard is needed.

Reported and fixed by @fbernack (PR #64), who measured up to **22 pt** short on an iPhone 17 Pro (iOS 26.4 simulator). Independently reproduced and verified on a physical iPhone running **iOS 26.5**: with a 140 pt panel pinned flush to the bottom of a 34 pt inset, the glass fell **~21 pt** short of its frame before the fix and filled it completely after.

macOS is unaffected — `LiquidGlassContainerNSView` uses `NSHostingController`, and macOS windows have no bottom safe-area inset in practice.

### Example app

- New: `Testing → PR #64: LiquidGlass safe-area clip` — a glass panel whose bottom offset, height, and shape (`rect` / `capsule` / `circle`) are adjustable live. A solid red strip fills exactly the safe-area inset (the zone the bug leaves uncovered), a Flutter-drawn magenta outline marks the panel's true frame, and a cyan dashed line marks the safe-area boundary — so "glass short of frame" is directly visible rather than a judgement call. Sliding the bottom offset past the boundary shows whether the glass stays attached to its frame.

---

## 1.5.3

### Fixed — #62 `CNTabBar` taps swallowed by ancestor gesture recognizers

`CNTabBar` stopped responding to taps whenever any ancestor widget held an active gesture recognizer over the same region. The reporter's minimal repro:

```dart
GestureDetector(
  onLongPress: () {},        // any active recognizer is enough
  child: CNTabBar(items: [...], currentIndex: i, onTap: ...),
)
```

Tapping a tab did nothing. In the wild this surfaced via `requests_inspector`, which wraps the whole app in a long-press `GestureDetector` — installing it silently killed the tab bar.

**Cause:** `_buildNativeTabBarPlatformView` constructed the iOS `UiKitView` / macOS `AppKitView` without a `gestureRecognizers` set. With none supplied, the platform view is a passive arena participant and only receives touches if nothing else claims them, so the ancestor won uncontested.

**Fix:** both platform-view branches now pass `Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer())`. `EagerGestureRecognizer.addAllowedPointer` immediately calls `resolve(GestureDisposition.accepted)`, so the platform view claims the pointer on pointer-down and touches forward to the native `UITabBar` regardless of what is competing.

Note the trade-off: gestures made **directly over the tab bar** (long-press, drag) now go to the native bar instead of bubbling to ancestor recognizers. This is the intended behaviour for a tab bar, which is only ever tapped.

Reported and originally patched by @MohamedAboElM3aTy (#62, PR #63). The submitted patch used a bare `TapGestureRecognizer()`, which is a no-op — Flutter's `TapGestureRecognizer.isPointerAllowed` returns `false` when none of `onTapDown`/`onTap`/`onTapUp`/`onTapCancel`/`onTapMove` are set, so the recognizer never enters the arena. Amended to `EagerGestureRecognizer` before merge and verified on-device (iPhone, iOS 26.5).

### Known — same gap remains in other components (#65)

The identical issue affects other platform-view widgets and is tracked in #65. It is **not** a uniform fix, so it was deliberately kept out of this release:

- `button.dart`, `switch.dart`, `slider.dart`, `popup_menu_button.dart` pass a bare `TapGestureRecognizer()` and therefore carry the same latent no-op.
- `segmented_control.dart`, `glass_button_group.dart`, `icon.dart`, `liquid_glass_container.dart`, `floating_island.dart`, `search_bar.dart`, `search_scaffold.dart` pass no `gestureRecognizers` at all.
- Several of those **must not** get a claiming recognizer — `icon.dart` is decorative (it would steal taps from parent widgets), `liquid_glass_container.dart` / `floating_island.dart` / `search_bar.dart` deliberately wrap the platform view in `IgnorePointer` and handle interaction Flutter-side, and `search_scaffold.dart`'s view is `Positioned.fill` behind all Flutter content.
- The button-like components need an *armed* tap recognizer (`TapGestureRecognizer()..onTap = () {}`) rather than an eager one, so drags still fall through to a parent scrollable — `button.dart:654` documents that intent explicitly.

### Example app

- New: `Testing → #62 / PR #63: CNTabBar tap gesture arena` — three switchable scenarios verifying the fix on-device: an ancestor `GestureDetector(onLongPress:)` (the reporter's minimal repro), an ancestor `PageView` (drag-vs-tap competition), and a no-ancestor baseline for regression coverage. Each scenario avoids nesting a `Scrollable` in the gesture region so ancestor gestures resolve deterministically.

---

## 1.5.2

### Fixed — #61 `CNBottomSheet.showCupertino` compile error on Flutter < 3.44

`CNBottomSheet.showCupertino` in v1.5.1 called Flutter's `showCupertinoSheet()` with a `scrollableBuilder:` named parameter. That parameter was only added to `showCupertinoSheet` in Flutter **3.44.0** (via [flutter/flutter#177337](https://github.com/flutter/flutter/pull/177337), 2026-01-23). Anyone consuming the package on stable **3.35 – 3.41.x** — including a substantial share of production Flutter users, FlutterFlow environments, and CI setups — hit a hard compile error:

```
No named parameter with the name 'scrollableBuilder'.
```

Fix: switched to `builder:` (the current API on 3.35 – 3.41; deprecated-but-still-accepted on 3.44+). The lambda didn't use its `ScrollController` anyway, so the swap is behaviour-preserving. Compatible from Flutter 3.35 through today's master.

Thanks @ArkayGit for the clean, precisely-scoped bug report.

### Fixed — #46 `CNToast` queue deadlock after route pop

`CNToast` stored the caller's `BuildContext` on each queued `_ToastEntry` and re-resolved `Overlay.of(entry.context)` inside `_showNext()` — which fires from a `Timer` after each toast's duration. If the caller's widget was disposed while toasts were pending (typical: user shows a toast then taps back), the framework crashed with:

```
Looking up a deactivated widget's ancestor is unsafe.
```

Worse, after the throw, `_isShowing` was left `true` and the queue was **permanently stuck** — every subsequent `CNToast.show/success/error/warning/info` call would silently `_queue.add()` without displaying, until app restart. Only `CNToast.loading()` still worked (it bypasses the queue and inserts into the overlay directly).

Fix (in `lib/components/toast.dart`):

- `_ToastEntry` now stores an `OverlayState` (resolved eagerly at `CNToast.show()` time), not a `BuildContext`. `_showNext()` no longer touches the caller's context and cannot throw on a deactivated widget.
- Added `entry.overlay.mounted` short-circuit and a `try/catch` around `overlay.insert(...)` — if the OverlayState disappears between enqueue and display (extremely rare), the entry is dropped and the queue keeps draining. `_isShowing` is guaranteed to reset.

### Fixed — #46 `CNToast` renders with yellow double-underline under `MaterialApp` (reporter's screenshot)

The same issue also carried a second, unrelated defect surfaced by @macedondev's screenshot: text rendered as **dim red monospace with a yellow double-underline**. That's `MaterialApp._errorTextStyle` (`flutter/lib/src/material/app.dart:45`), Flutter's built-in "your Text has no Material ancestor" debug fallback. `MaterialApp` installs it as the ambient `DefaultTextStyle` at the app root; `_ToastOverlay` renders its `Text` inside an `OverlayEntry` with no `Material` between them, so the fallback style wins. `CupertinoApp` doesn't install `_errorTextStyle`, which is why the maintainer couldn't reproduce the bug locally.

Fix: wrap the toast content in `Material(type: MaterialType.transparency, ...)` inside `_ToastOverlay.build()`, positioned **between `IgnorePointer` and `Align`** so `Positioned` still sees the `Overlay`'s `Stack` as its direct parent (a `Material` between them would break `Positioned`'s parent-data contract and throw `Incorrect use of ParentDataWidget`). Transparent Material paints nothing, so `CupertinoApp` users see no visual change; MaterialApp users get proper text-style resolution and the yellow underlines are gone. Applies to both the queued (`_showNext()`) and direct-insert (`loading()`) toast paths.

Thanks @macedondev for the report.

### Example app

- New: `Testing → #46: CNToast use_build_context_synchronously` — two labeled scenarios. **Bug A** (queue crash on dispose): spam-and-pop button that queues 5 toasts then pops the route ~250ms in, reproducing the "Looking up a deactivated widget's ancestor" crash pre-fix and demonstrating the queue-drains-cleanly behaviour post-fix. **Bug B** (yellow underlines): a route whose body is a nested `MaterialApp` so `CNToast` fires into an overlay with the ambient `_errorTextStyle` — reproduces the reporter's exact rendering. Plus a quick-trigger row for all six `CNToast.*` variants for regression coverage.

---

## 1.5.1

### Fixed — #53 PlatformView z-order bleed under bottom sheets

iOS hybrid composition was reusing the same `PlatformViewContainer` for both a host-page CN-widget and a CN-widget inside a presented sheet, causing the host-page widget's pixels to leak through the sheet's scrim (and vice-versa).

**Fix:** new `ModalHideMixin` (in `lib/utils/modal_hide_mixin.dart`) applied to **all 9** CN widgets that use a PlatformView — `CNButton`, `CNGlassButtonGroup`, `CNSwitch`, `CNSegmentedControl`, `CNPopupMenuButton`, `CNSearchBar`, `CNLiquidGlassContainer`, `CNFloatingIsland`, `CNSlider`. Each widget now destroys its PlatformView (with a same-size placeholder reserving the layout slot) while a sheet covers it, and recreates it when the sheet dismisses.

Each affected widget gained an `autoHideOnModal: bool = true` constructor parameter so users can opt out per-instance.

### New — `CNBottomSheet` + `CNSheetGeometryProbe`

For the modal-hide to be **position-aware** (only widgets actually behind the sheet hide, not the entire host route), the sheet has to publish its rect each frame. Two new public APIs cover this:

- **`CNBottomSheet`** (in `lib/components/bottom_sheet.dart`) — drop-in wrappers that inject the probe automatically:

  ```dart
  CNBottomSheet.show(context: context, builder: (ctx) => MySheet());
  CNBottomSheet.showCupertino(context: context, builder: (ctx) => MySheet());
  CNBottomSheet.showModalPopup(context: context, builder: (ctx) => MySheet());
  ```

- **`CNSheetGeometryProbe`** — wrap your own sheet builder manually if you need to keep using the framework APIs directly:

  ```dart
  showModalBottomSheet(
    context: context,
    builder: (ctx) => CNSheetGeometryProbe(child: MySheet()),
  );
  ```

Without one of these the package falls back to a conservative "hide every CN-widget on this route while any modal is up" behavior — safe, but coarser than needed (an app-bar CN-button could disappear behind a 30%-height sheet).

`CNTabBarRouteObserver` also gained `topModalRect: ValueNotifier<Rect?>` and `publishTopModalRect(Rect?)`, used by the probe.

### Fixed — #55 `CNPopupMenuItem.isDestructive`

`CNPopupMenuItem` gained `isDestructive: bool = false`. When true:

- iOS 14+ adds `UIMenuElement.Attributes.destructive` → the **label** renders in the system destructive red (previously only the icon could be red via `iconColor`).
- iOS 13 legacy fallback uses `UIAlertAction.Style.destructive`.
- iOS < 26 / non-iOS Cupertino fallback uses `CupertinoActionSheetAction(isDestructiveAction: true)`.

Thanks @ashellz for the report.

### Fixed — CNGlassButtonGroup remount blink

`CNGlassButtonGroup`'s `FutureBuilder` returned `SizedBox.shrink()` for one frame between the modal-hide placeholder removal and the platform view actually mounting — text below jumped up then back down on every sheet dismiss. The pending branch now mirrors the placeholder's axis-aware dimensions so the layout slot is held across the swap.

### Fixed — PR #57 macOS `CNSwitch` rendered as a checkbox

The macOS `Toggle` defaulted to a checkbox under recent SDKs. Applied `.toggleStyle(.switch)` to force the switch appearance. iOS unaffected. Thanks @jonathanfristedt.

### Fixed — `MissingPluginException` storm during transitions

`ch.invokeMethod('setTransitioning', …)` calls now use `.catchError((_) {})` to swallow async rejections, and fallback platform-view classes (iOS < 26) register no-op `MethodChannel` handlers so Dart-side calls from `ModalHideMixin` and route-transition containment don't throw.

### Docs

- `pubspec.yaml` `documentation:` now points to https://gunumdogdu.com/docs.
- README documents `CNBottomSheet` / `CNSheetGeometryProbe` usage and the navigatorObserver requirement for modal-hide to work.

### Example app

- New: `Testing → #53: CNButton under bottom sheet` — four sheet-opener variants over a host page full of CN widgets.
- New: `Testing → #55: PopupMenu isDestructive` — text, icon, and mixed menus with destructive items.
- New: `Testing → Glass widgets modal halo test` — all 9 CN widgets behind sheets.
- New: `Testing → CNButton modal halo test` — modal route push/pop animations.
- New: `Testing → #37: CNAppBar button halo test`.

### Known limitations

- `CNGlassButtonGroup` glass merging at default spacing still shows a "dumbbell" between buttons. The single-uniform-pill rewrite hit a SwiftUI hit-testing limitation (`.glassEffect()` intercepts touches at a layer below `.allowsHitTesting(false)`); a UIKit `UIVisualEffectView` rewrite is queued for the next release.

## 1.5.0

### New — CNTabBarNative gains minimize, native lists, accessory & root mode

Building on the existing `CNTabBarNative` (the native iOS 26 Liquid Glass tab bar), this release adds:

- **Minimize-on-scroll** (resolves #32) — `minimizeBehavior:` with `CNTabMinimizeBehavior.{automatic, never, onScrollDown, onScrollUp}`, changeable at runtime via `setMinimizeBehavior(...)`. Requires a tab backed by a `CNNativeList`, since iOS drives the minimize from a real native scroll view.
- **Native list tabs** — `CNTab(nativeList: CNNativeList(items: [CNListItem(...)]))` renders a native scrollable list; `onListItemTap(tabIndex, itemIndex)` reports taps. New `CNNativeList` / `CNListItem` models (now exported from the package).
- **Bottom accessory pill** — `bottomAccessory: CNTabAccessory(...)` floats above the bar and slides inline when it minimizes; `onAccessoryTap` reports taps; show/update/hide at runtime with `setBottomAccessory(...)` (pass `null` to hide).
- **Presentation modes** — `asRoot:` selects modal presentation (default) or root presentation; in root mode a tab with no `nativeList` hosts your real Flutter UI.
- **Search filtering option** — `nativeSearchFilter` (default `true`) filters the search tab's own list locally; set `false` to drive results yourself via `onSearchChanged` + `setItems`.
- **Mutation API** — `setItems(...)` for dynamic/paginated data, plus `onDismissed` (fires when the bar is closed natively, e.g. via the ✕ button).

The native manager was rewritten (`CNNativeTabBar.swift` replaces `CNNativeTabBarManager.swift`) on a stable SwiftUI `TabView` view tree.

### Docs

- Rewrote the README **"Native iOS 26 Tab Bar (CNTabBarNative)"** section: native-takeover mental model, a `CNTabBar` vs `CNTabBarNative` comparison table, presentation modes, and a per-method API reference. Added a preview GIF (minimize + accessory + search).
- Documented that `CNTabBarNative` is a **native takeover, not a Flutter bottom-nav** — for Flutter screens per tab, use `CNTabBar` (clarifies #7).

### Deprecated

- `CNTabBarNative.enable` parameters `onSearchSubmitted`, `onSearchCancelled`, `onSearchActiveChanged` — the search tab now reports through `onSearchChanged`; these are no longer fired and will be removed in a future major release.
- `CNTabBarNative.checkIsEnabled()` — use the synchronous `isEnabled` getter instead.

### Notes

- **#48 (color the unselected tab item):** investigated and intentionally **not** added to `CNTabBar`. iOS 26's Liquid Glass tab bar enforces the system color for unselected items and ignores customization — verified on-device with both the legacy `UITabBar.unselectedItemTintColor` and the modern `UITabBarAppearance` per-state `iconColor` / title `foregroundColor`. The selected `tint` is honored; the unselected state is system-owned, so a public knob would silently no-op on the package's target OS.

## 1.4.6

### Bug Fixes

- **Fixed #39 / merged PR #42** — `CNTabBar.iconSize` is now honored for `customIcon` items (any `IconData` like `CupertinoIcons.house` or `Icons.home`). Previously the custom-icon rasterizer was hardcoded to 25pt regardless of the bar-level `iconSize` or per-item `icon.size`. Bug originally surfaced via #39 (SVG `imageAsset` layout glitch on v1.4.3) and addressed by @Azzeccagarbugli's PR #42, with an extra refinement on top:
  - `lib/components/tab_bar.dart`: `_prepareCreationParams` now passes `widget.iconSize ?? item.icon?.size ?? 25.0` to `iconDataToImageBytes`; same precedence on `activeCustomIcon`; `_buildTabIcon` (Flutter fallback) mirrors the precedence across all icon kinds.
  - `lib/utils/icon_renderer.dart`: full rewrite of `iconDataToImageBytes`. Drops the heavy `RenderRepaintBoundary` + `BuildOwner` setup in favor of a `TextPainter` + canvas + alpha-channel crop approach. **Final step (refinement on top of the PR)**: re-blit the cropped glyph into a square `size × size` canvas with the glyph **scaled to fill**, so custom icons at a given pointSize match SF Symbol's visible ink at the same pointSize (matches SF Symbol's "pointSize is ink size" convention — previously, font em-box padding made customIcon visually smaller than equivalent SF Symbols at the same size).
  - `test/widget_test.dart`: 6 new widget tests verifying the `iconSize > icon.size > 25pt` precedence across SF Symbol / customIcon / imageAsset in the Flutter fallback path.

### New

- **Swift Package Manager support** — fixes #44. The plugin now ships a `Package.swift` manifest for both iOS and macOS targets and is recognized by `pana` as "Swift PM-ready".

  Flutter's SPM rollout is well underway: SPM support landed in Flutter **3.24** (Aug 2024) as opt-in, became the **default for new apps in Flutter 3.44**, and CocoaPods is being phased out — Firebase stops publishing to CocoaPods in **October 2026** and the CocoaPods registry becomes **read-only on December 2, 2026**. Plugins without SPM support already lose pana points and trigger build warnings on modern Flutter versions.

  **Compatibility (no users locked out)**: the plugin's own pubspec constraints stay at `sdk: ^3.9.0` / `flutter: '>=3.3.0'`. The SPM `Package.swift` sits alongside the existing podspec and is only consulted by Flutter 3.24+. Older Flutter consumers continue to resolve the package via CocoaPods exactly as before — the podspec's `source_files` path was updated to point at the new SPM-shaped source directory (`ios/cupertino_native_better/Sources/cupertino_native_better/**`, mirrored on macOS) so both build paths produce the same result.

  | Consumer Flutter | Build path |
  |---|---|
  | 3.3 – 3.23 (pre-SPM) | CocoaPods via podspec. Package.swift ignored. Unchanged from v1.4.5. |
  | 3.24 – 3.43 (SPM opt-in) | CocoaPods by default; SPM if `flutter config --enable-swift-package-manager` is set. Both paths work. |
  | 3.44+ (SPM default) | SPM via `Package.swift`. |

  Thanks to @josec-ecw for the PR.

### Example app

- **Added**: `Testing → PR #42: CNTabBar iconSize (customIcon)` — three side-by-side `CNTabBar`s (SF Symbol / customIcon / SVG imageAsset) with an `iconSize` slider so all three icon kinds can be verified to scale identically. Four Stratis UI Figma SVGs bundled (`camera-01`, `card-add`, `chromecast`, `home-03`) — same source as #39 reporter — for SVG verification.

### Pana

- 160/160 (now includes "**Swift PM-ready**" recognition)

---

## 1.4.5

### Bug Fixes

- **Fixed #35 / #41 (recreate animation on launch + navigation)** — `CNTabBar` no longer plays a visible "morph through every tab" animation on app launch or after navigating away and back.
  - **Launch glitch (#35)**: Swift `refresh` cycles `bar.selectedItem` through every tab to force UITabBar's label layout (workaround for an old "5 items, sporadic missing labels" bug — Issue #6). On iOS 26 with Liquid Glass, that cycling was visible as the selection pill morphing through every tab. The cycle is now wrapped in `UIView.setAnimationsEnabled(false) … true` — labels still render correctly, but the pill no longer animates between items. Tab bar appears instantly with the configured `currentIndex`.
  - **Recreate-on-return (#41 part 1)**: `autoHideOnPageTransition` previously swapped the platform view to a `SizedBox` during route slides, destroying the native `UITabBar`. On return, a fresh view was created and `_onCreated` re-ran `setSelectedIndex` + `refresh` → visible animate-to-index. Fix: when `autoHideOnPageTransition` is on, `CNTabBar.build` now always returns an `IndexedStack` (children: `[SizedBox, UiKitView]`); only the painted index toggles between 0 and 1 across the transition. The `UiKitView`'s element stays mounted in both states, so the native `UITabBar` is preserved across navigation. Bar just appears with the correct index, no animation.

- **Fixed #41 (PlatformViewGuard 500 ms fallback flash on first build)** — non-iOS26 fallback widgets briefly visible during cold start.
  - Cause: `PlatformViewGuard.ensureScheduled` always delayed platform-view creation by 500 ms to give Flutter's `FlutterPlatformViewsController` time to purge stale registrations from a previous Dart isolate after a hot restart. That race only exists in debug; release builds (cold-start, no isolate recycling) were paying the same flash-of-fallback cost for nothing.
  - Fix: `PlatformViewGuard` is now ready immediately in `kReleaseMode`. Native iOS 26 widgets render from the first frame in production; debug-mode hot-restart safety is preserved unchanged.

- **Fixed #36 follow-up** — `LiquidGlassContainer`'s rectangular layer drop shadow leaking past its rounded glass corners while a modal/sheet was presented above (was already targeted in v1.4.4 but only clipped the rectangular layer bounds; rounded clip wasn't applied across all shape configurations correctly). The corner-radius clip in `applyTransitionContainment` now consistently matches `rect` (configured cornerRadius), `capsule` (`min(width, height)/2`), and `circle` (`min(width, height)/2`) — no more square shadow nubs.

### New

- **Fixed #40 (CNButton label customization)** — `CNButtonConfig` now accepts:
  - `labelFontFamily` — custom font family (must be registered in `Info.plist` or as a Flutter font asset).
  - `labelFontSize` — point size override.
  - `labelColor` — explicit foreground color (overrides the `tint`-derived default for non-filled styles, and the system default for filled / borderedProminent / prominentGlass).
  - `labelFontWeight` — Flutter `FontWeight` override.

  Implementation: Swift side applies them via `UIButton.Configuration.titleTextAttributesTransformer`, so the overrides take effect on the native label without losing the iOS 26 Liquid Glass / prominent / tinted button background. Both creation-time (creationParams) and runtime (`setLabelStyle` channel call from `_syncPropsToNativeIfNeeded`) updates are supported. Flutter `FontWeight.value` (0-8) is mapped to `UIFont.Weight`.

  Example:
  ```dart
  CNButton(
    label: '1',
    tint: CupertinoColors.systemOrange,
    onPressed: () {},
    config: const CNButtonConfig(
      style: CNButtonStyle.prominentGlass,
      width: 80, minHeight: 80,
      labelFontSize: 36,
      labelFontWeight: FontWeight.w600,
      labelColor: CupertinoColors.white,
    ),
  )
  ```

### Behavioural details

- `CNTabBar.autoHideOnPageTransition` keeps its default `true`. With the IndexedStack-based hide it's now zero-cost: state is preserved across navigation while still preventing the original page-wide PlatformViewLayer occlusion artifact during route slides.
- Multi-label `CNButton` (e.g. dial-pad style: large number + small letters underneath) is intentionally **not** added to `CNButton`'s API. The same effect composes cleanly via `LiquidGlassContainer` wrapping a `Column` of two Flutter `Text`s — full `TextStyle` freedom on both labels with the native iOS 26 Liquid Glass background. See the closing comment on Issue #40 for a snippet.

### Example app

- **Added**: `Testing → #40: CNButton label style` — interactive screen for verifying the new label-style params (font-size slider, color swatches, font-family segmented control, style picker).

### Pana

- 160/160

---

## 1.4.4

### Bug Fixes

- **Fixed #36** — `LiquidGlassContainer`'s rectangular layer drop shadow leaking past its rounded glass corners while a modal/sheet was presented above. Visible as four square shadow nubs at the card's corners through the modal's scrim, even though the visible glass was rounded.
  - Root cause: `applyTransitionContainment(true)` (added in v1.4.3 for the dynamic halo containment) only set `clipsToBounds = true` on the container's CALayer, which clips to the **rectangular** layer bounds — leaving the four corners outside the rounded glass shape unclipped. The layer's drop shadow rendered into those corners and bled through the modal scrim.
  - Fix: in `LiquidGlassContainerView.swift`, `applyTransitionContainment(true)` now also sets `container.layer.cornerRadius` (and the hosting view's) to match the configured glass shape:
    - `rect` shape → uses the configured `cornerRadius`
    - `capsule` / `circle` → `min(width, height) / 2`
  - The clip is now rounded, matching the visible glass exactly. Reverted to 0 when containment goes inactive so it doesn't affect the at-rest visual.

### Documentation

- **README**: added a prominent "Required Setup: register `CNTabBarRouteObserver`" section directly under Quick Start, documenting:
  - Why the observer is needed (hybrid composition, halo containment, z-order with sheets).
  - Where to register it: `CupertinoApp` / `MaterialApp` / `GoRouter` snippets.
  - What it fixes across all 7 glass widgets, with explicit references to Issues #29, #31, #36.
  - Manual `markAnyModalActive` / `markAnyModalInactive` API for non-route overlays (`Scaffold.showBottomSheet`).
  - Several users reported needing this observer to fix sheet bleed-through; with this section it should now be impossible to miss during initial setup.

### Example app

- **Added**: `Testing → #36: LiquidGlassContainer behind modal` — focused reproduction page for Issue #36. Card-shaped `LiquidGlassContainer` matching the issue reporter's `_AdaptiveGlassContainer` widget exactly (`cornerRadius: 15`, `rect`, `EdgeInsets.all(13)`, no tint), four sheet variants including the reporter's exact `showModalBottomSheet` invocation (rounded top, scaffold-bg, `Clip.antiAlias`, bounce animation, `useRootNavigator: true`), and a `CalendarDatePicker` inside each sheet matching the modal content from the issue's screenshots. White scaffold + black/white pill buttons mirror the reporter's app styling.

### Pana

- 160/160

---

## 1.4.3

### Bug Fixes

- **Fixed #34** — CNButton glass capsule not stretching with its parent frame; icon overflowing a small pill when wrapped in `SizedBox` / `Expanded`. Regression introduced in v1.4.0.
  - Root cause: the v1.4.0 "feat: fixes" commit added always-on `container.clipsToBounds = true` + `uiButton.clipsToBounds = true` (plus layer shadow/background clearing) across every iOS 26 glass widget as part of the #29 halo containment. `UIButton.Configuration.glass()` renders its capsule via an internal background subview whose visual size includes a soft-edge glow extending slightly beyond the button's layer bounds — the always-on clipping was cropping that glow AND preventing the capsule from growing with a stretched frame.
  - Fix: reverted all the always-on clipping across `CNButton`, `CNPopupMenuButton`, `CNFloatingIsland`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar`. Containers are unclipped at rest, so the glass capsule renders its full soft-edge glow and stretches properly with `SizedBox` / `Expanded` / `Container(width: ...)`.

- **Fixed #29 (fully)** — the original halo-during-route-transition artifact is now resolved via a **dynamic** containment pattern instead of always-on clipping. This also catches the popup/sheet bleed cases that the v1.4.0 fix didn't cover (popup routes, persistent bottom sheets).
  - New native method `setTransitioning(active:)` on `CNButton`, `CNPopupMenuButton`, `CNFloatingIsland`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar`, and the regular `CNTabBar` variant. When active, it applies the halo-containment clipping + shadow/background clearing; when inactive, it reverts.
  - Dart side listens to two signals and calls `setTransitioning(true)` when either fires:
    1. `ModalRoute.secondaryAnimation` — catches `CupertinoPageRoute` / `MaterialPageRoute` forward/reverse transitions.
    2. A new `CNTabBarRouteObserver.anyModalDepth` counter that tracks any `PopupRoute` / Sheet / Popup / Dialog-named route (`showCupertinoSheet`, `showCupertinoModalPopup`, `showModalBottomSheet`, `DialogRoute`, etc.).
  - For the split-search variant of `CNTabBar` (whose native container is intentionally unclipped so the floating search orb can render above the bar), the auto-hide trigger is broadened to `anyModalDepth` so popups over a search-enabled tab bar no longer leak shadow through the sheet's top edge.

### New

- **`CNTabBarRouteObserver.anyModalDepth`** (read-only `ValueListenable<int>`) — broader counter than the existing `modalDepth`. Tracks every modal-like route (all `PopupRoute`s plus any route whose runtime type contains `Sheet` / `Popup` / `Dialog`). Used internally by the glass widgets for halo-containment activation.

- **`CNTabBarRouteObserver.markAnyModalActive()` / `markAnyModalInactive()`** — public manual API for non-route overlays that `NavigatorObserver` can't see, notably `Scaffold.showBottomSheet` (persistent bottom sheet anchored to `ScaffoldState`, not the Navigator):
  ```dart
  final controller = Scaffold.of(context).showBottomSheet(...);
  CNTabBarRouteObserver.markAnyModalActive();
  controller.closed.whenComplete(CNTabBarRouteObserver.markAnyModalInactive);
  ```

### Example app

- **Added**: `Testing → CNButton modal halo test` — stretched CNButton variants + 4 sheet types (`showCupertinoSheet`, `showCupertinoModalPopup`, `showModalBottomSheet`, `showBottomSheet`) for verifying halo containment across every overlay variant.
- **Added**: `Testing → Glass widgets modal halo test` — same 4-sheet matrix against `CNPopupMenuButton`, `CNGlassButtonGroup`, `LiquidGlassContainer`, `CNSearchBar`, `CNFloatingIsland`.
- **Updated**: `Stack+Positioned tab bar` and `Split-search clip repro` screens now include all 4 sheet types for regression coverage.
- **Added**: `DefaultMaterialLocalizations.delegate` to the root `CupertinoApp` so demos can mix `showModalBottomSheet` (Material) with Cupertino routes without adding `flutter_localizations`.

### Behavioural details

- At rest, glass widgets render the full iOS 26 Liquid Glass capsule (including the soft-edge glow that extends slightly beyond the view's layer bounds) and stretch to fill bounded parent frames. This matches native iOS behaviour.
- During a route transition or while a modal/sheet/popup/dialog is above the widget's route, the native container is clipped and layer shadows are suppressed — the visible change is essentially invisible (the widget's visible frame is unchanged), but Flutter snapshots of the outgoing/incoming page no longer include a halo that extends past the platform-view bounds.
- `CNTabBar` without `searchItem` still uses the narrow Sheet-only `modalDepth` heuristic for its auto-hide (avoids the recreate-and-restore flash on quick action-sheet popups). `CNTabBar` with `searchItem` uses the broader `anyModalDepth` because its container can't be clipped (the floating search orb needs to render above the bar's top edge).

### Pana

- 160/160

---

## 1.4.2

### New

- **`CNTabBarRouteObserver`** — a `NavigatorObserver` that lets `CNTabBar` auto-hide while a full-screen sheet is presented over its route. Resolves Issue #31 (Material `TextField` invisible inside `showCupertinoSheet` when `CNTabBar` is in the bottom nav slot).

  The native `UITabBar` is rendered inside a Flutter `UiKitView`. When a Flutter-rendered sheet route is presented over the same navigator, hybrid composition can leave the tab bar's UIView at a higher z-index than the modal's Flutter content — making `TextField`s inside the sheet invisible and letting the bar bleed through during sheet drags. Auto-hide swaps the platform view for an empty placeholder while the sheet is up, mirroring what iOS does natively when a `UITabBarController` presents a full-screen modal.

  **Setup** (one line per app):
  ```dart
  CupertinoApp(
    navigatorObservers: [CNTabBarRouteObserver()],
    // ...
  )
  ```
  Or `MaterialApp(navigatorObservers: [CNTabBarRouteObserver()], ...)`. Without this observer registered, `CNTabBar` still renders correctly — it just won't auto-hide on top of sheets and you may hit the Issue #31 z-order glitch.

- **`CNTabBar(autoHideOnModal: bool = true)`** — opt-out for the auto-hide behaviour. Default `true`. Set `false` to keep the tab bar visible behind sheets (rare; typically requires a native sheet that won't trigger the z-order issue).

### Bug Fixes

- **Fixed**: tab bar's selected index resetting to 0 after a modal/sheet closed and the platform view was recreated (Issue #2 page repro).
  - Root cause: in `_onCreated` we called `refresh` before `setSelectedIndex`. The native `refresh` method (a workaround for the 5-item-label-rendering bug Issue #6) captures `bar.selectedItem` at start, cycles through items asynchronously, then "restores" the captured value — overriding the `setSelectedIndex(currentIndex)` we sent right after, leaving the bar stuck at the stale `creationParams.selectedIndex = 0`.
  - Fix: swapped the order — `setSelectedIndex` now runs BEFORE `refresh`. Refresh then captures the correct index and restores to it. Applied to both the 50ms and 200ms recreation passes.

### Behavioural details

- Auto-hide is intentionally narrow: it triggers only for routes whose runtime type name contains `Sheet` (`CupertinoSheetRoute`, `ModalBottomSheetRoute`). Action-sheet popups (`CupertinoModalPopupRoute`), dialogs, and regular page pushes do NOT trigger auto-hide. This avoids a visible "platform view recreate + index restore" jump animation on quick popups, while still fixing the z-order issue for full-screen sheets.

### Example app

- **Added**: `Testing → #31: TextField — NO search variant (hypothesis test)` — same flow as the Issue #31 reproduction but with `CNTabBar` configured without `searchItem` and `autoHideOnModal: false`, used to verify the bug isn't search-specific.
- **Added**: registered `CNTabBarRouteObserver()` on the example app's `CupertinoApp` so all demo screens benefit from auto-hide.

### Pana

- 160/160

---

## 1.4.1

### Bug Fixes

- **Fixed**: `CNTabBar` iOS 26 Liquid Glass selection pill was being cropped at its top edge after the v1.4.0 Issue #2 fix.
  - Root cause: v1.4.0 clipped the platform-view container to block the Liquid Glass drop shadow from bleeding over modal bottom sheets. The same clip also cut off the selection pill, which extends ~12–14pt above the bar's top during its morphing animation between tabs.
  - Resolution: the container still clips (shadow containment preserved), but the UITabBar is now positioned 14pt below the container's top edge, and the reported intrinsic height is bar-height + 14pt. The Liquid Glass selection pill — including its morph animation when rapidly switching tabs — renders fully inside the clipped container. Bar's visible position is unchanged at the bottom of the allocated space.
  - Applied to all 5 layout sites: single-bar init, split-bar init, and the equivalent setLayout rebuilds, for both iOS 26+ and iOS < 26 code paths.

### Example app

- **Added**: `Testing → #33: SVG in CNTabBar` — reproduction screen mirroring the SVG-icons-in-CNTabBar pattern reported in Issue #33, including the reporter's `NavBarItem` wrapper, `iconSize: 24`, and `tint` configuration. Local iOS 26 verification shows SVGs render correctly; the screen is published so the reporter (and future users hitting the same symptom) can confirm on their own setup.
- **Added**: `Testing → Stack+Positioned tab bar` — demonstrates the `Stack` + `Positioned(bottom: 0)` layout pattern as an alternative to `Scaffold.bottomNavigationBar` for users who need custom z-order control.
- **Enhanced**: `Testing → CNTabBar split-search clip` — bright teal background and a modal-bottom-sheet trigger button so both the search-orb top-edge clip and the Issue #2 shadow-bleed scenarios can be verified side-by-side on one screen.
- **Bumped**: example app iOS deployment target from 14.0 to 15.0 (required by the plugin's `s.platform = :ios, '15.0'`).

### Known issues

- **iOS simulator (not real device)**: iOS 26 Liquid Glass rendering on the simulator is software-rasterized and has visible differences from real Metal hardware. You may see the Liquid Glass selection pill appear slightly clipped at the top, or a brief rectangular outline around buttons on press. These artifacts **do not appear on real iOS 26 devices**. Always verify Liquid Glass behavior on a real iPhone/iPad before treating a visual quirk as a package bug.

### Pana

- 160/160

---

## 1.4.0

### Bug Fixes

- **Fixed**: `CNTabBar` top-edge shadow bleeding over modals / bottom sheets — the regression of Issue #2 that landed between v1.3.0 and v1.3.8 (Issue #2)
  - Root cause: in v1.3.3 the `clipsToBounds = true` containment from the original v1.3.0 fix was made conditional and disabled on iOS 26+. That removed the only thing keeping the UITabBar's top-edge hairline inside the platform view's bounds.
  - `container.clipsToBounds = true` restored unconditionally on the regular tab-bar platform view (5 sites — single-bar and split-bar in both `init` and `setLayout`)
  - Added `bar.shadowImage = UIImage()` on every `UITabBar` instance as belt-and-suspenders against iOS 26 ignoring the appearance-level shadow override

- **Fixed**: Liquid Glass halo rendering outside platform-view bounds during iOS route transitions — the "placeholder square" reported across CNButton, CNTabBar, and other widgets (Issue #29)
  - Root cause: iOS 26 Liquid Glass effects (`UIButton.Configuration.glass()`, `UITabBar` glass material, `.glassEffect()` SwiftUI modifier) render a translucent halo that extends slightly outside the view's frame. Without containment, that halo became visible during route transitions as a square outline around the widget on the outgoing page.
  - Same containment pattern as Issue #2 applied to: `CNButton`, `CNPopupMenuButton`, `CNSearchBar`, `CNFloatingIsland`, `CNLiquidGlassContainer`
  - `container.clipsToBounds = true`, `container.layer.shadowOpacity = 0`, `container.layer.backgroundColor = clear`, `container.isOpaque = false` plus the same on the inner subview where applicable

- **Fixed**: `CNTabBar` with `searchItem` — the floating Liquid Glass search orb's top edge was being cropped (commented in Issue #31 by @el2zay)
  - The iOS 26+ search-tab-bar variant (`CupertinoTabBarSearchPlatformView`) now leaves its container un-clipped so the search orb can render its top edge correctly. Top-edge hairline is still suppressed via `bar.shadowImage = UIImage()` and `bar.layer.shadowOpacity = 0`, so the original Issue #2 shadow bleed does not return.

- **Fixed**: `CNGlassButtonGroup` badge X-position — the last badge floated near the screen edge instead of sitting on its button when buttons were centered as a tight pill inside a wider container
  - `updateBadgePositions()` now estimates each button's rendered width from icon size + padding + minHeight (capsule width = max(intrinsic, minHeight)), computes the centered-HStack starting offset, and places each badge at the actual button's top-right corner instead of dividing container width evenly across button count.

- **Fixed**: `CNGlassButtonGroup` Auto Layout `_UITemporaryLayoutWidth = 0` warning on initial mount — silenced by lowering hosting-view constraint priorities to `.defaultHigh` so UIKit can break them silently during the brief temp-width=0 phase without logging.

### Test demos added

- `Testing → #2: Modal bottom sheet shadow` — opens a `CupertinoModalPopup` over a `CNTabBar` so the top-edge shadow bleed (or its absence) is easy to inspect
- `Testing → #29: Per-widget halo test` — one slow-transition push per widget so each can be verified in isolation
- `Testing → CNTabBar split-search clip` — `CNTabBar` with a `searchItem` so the floating orb is easy to inspect at the bottom-right
- `Testing → #31: TextField disappear in modal` — Material `Scaffold` + `CNTabBar` (with `searchItem`) in `bottomNavigationBar`, opens a modal sheet with a Material `TextField` and a `CupertinoTextField` for comparison

### Pana

- 160/160

---

## 1.3.9

### New Features

- **Added**: `checked` property on `CNPopupMenuItem` for checkmark/selected state (Issue #28)
  - Native iOS uses `UIAction.state = .on` for native checkmark display
  - Supports single-selection, multi-selection, and mixed checked+disabled states
  - Flutter fallback shows a checkmark icon before the label

### Bug Fixes

- **Fixed**: `PlatformException(recreating_view)` on iOS hot restart (PR #30 by @lucakramberger)
  - New `PlatformViewGuard` utility delays platform view creation during startup
  - `CNTabBar` refactored from nested FutureBuilders to state-managed async pipeline
  - Native `deinit` cleanup added to tab bar platform views

---

## 1.3.8

### Bug Fixes

- **Fixed**: macOS build — resolved 5 compilation errors in native Swift code
  - `badgeCount` parameter missing from `setupSwiftUIButton` method
  - `.clear` color inference on `CALayer.backgroundColor` (now uses `NSColor.clear.cgColor`)
  - `FlutterPlatformView` protocol replaced with `NSView` for LiquidGlassContainer
  - Removed invalid `namespace` argument from `GlassButtonSwiftUI` call
  - `NSButton.title` non-optional handling

---

## 1.3.7

### New Features

- **Added**: Popup menu button support in `CNGlassButtonGroup` via `CNButtonData.popup()` (PR #23 by @byackee)
  - Mix regular icon buttons and popup menu buttons in the same glass button group
  - Native SwiftUI rendering with `UIMenu` support
  - `CNButtonDataPopupItem` model for popup menu items
- **Added**: `labelFontFamily` and `labelFontSize` properties for `CNTabBar` (PR #26, Issue #16 by @byackee)
  - Customize tab bar label font with any registered font family
  - Dynamic font updates via method channel

### Bug Fixes

- **Fixed**: `buttonCustomIconColor` now works on iOS 26 with Liquid Glass rendering (PR #24, Issue #21 by @byackee)
  - Color is now sent to the native side via `capturedButtonIconColor`
  - Native side applies `.withTintColor(.alwaysOriginal)` to preserve custom icon colors
  - Menu item `iconColor` also supported for custom `IconData` icons
- **Fixed**: `CNSwitch` no longer pushed upward by keyboard (PR #25, Issue #4 by @byackee)
  - iOS 16.4+: uses `safeAreaRegions.remove(.keyboard)` official API
  - Pre-iOS 16.4: runtime fix targeting the hosting view's private keyboard notification handler

---

## 1.3.6

### Bug Fixes

- **Fixed**: Horizontal glass button group "waist" effect — reduced toolbar shrinkage between adjacent buttons by enforcing minimum 80pt glass spacing for horizontal groups with 2+ buttons (PR #20 by @byackee)
- **Fixed**: `CNTabBar` now shows a Flutter fallback tab bar while the native view initializes, instead of blank space for ~2 seconds (Issue #5)
- **Fixed**: `CNTabBar` with 5 items no longer has sporadic missing labels — added a second refresh pass for slow-to-initialize native views (Issue #6)

### Improvements

- **Added**: macOS podspec for CocoaPods support (Issue #10)

---

## 1.3.5

### Bug Fixes

- **Fixed**: `CNTabBar` `iconSize` now correctly applies to `CNImageAsset` (SVG/image) icons (Issue #19)
  - Previously, only SF Symbol icons respected the `iconSize` property
  - Image assets loaded via `loadFlutterAsset` and `createImageFromData` now receive the size parameter

---

## 1.3.4

### New Features

- **Added**: `interaction` property for `CNButtonConfig` and `CNButtonDataConfig` (PR #15 by @anirudhrao-github)
  - Allows disabling button touch handling without changing visual appearance
  - When `interaction: false`, button maintains normal look but doesn't respond to touches
  - Useful for conditional interactivity while preserving UI consistency

### Improvements

- **Improved**: `LiquidGlassContainer` layout simplified for better parent alignment control

---

## 1.3.3

### New Features

- **Added**: `customIconSize` property for `CNButtonConfig` and `CNButtonDataConfig` (PR #12 by @anirudhrao-github)
  - Allows customizing the size of custom icons (IconData) in buttons
  - Previously hardcoded to 20.0 points, now configurable

- **Added**: `iconSize` property for `CNTabBar` to control SF Symbol icon sizes
  - Supports dynamic icon sizing with automatic height adjustment
  - Note: Icons above 30pt may have minor visual quirks due to UITabBar constraints

### Bug Fixes

- **Fixed**: `CNGlassButtonGroup` no longer forces equal width on all buttons (PR #12 by @anirudhrao-github)
  - Buttons now use their intrinsic width based on content
  - Label buttons can now be wider than icon-only buttons in the same group
  - Uses SwiftUI `.fixedSize(horizontal: true, vertical: false)` for proper sizing

- **Fixed**: `CNTabBar.onTap` now fires for reselects (Issue #13)
  - Previously, tapping the already-selected tab did not trigger the callback
  - Now all taps fire `onTap`, allowing scroll-to-top or navigation reset on reselect

- **Fixed**: `CNTabBar` icon clipping on iOS 26+ Liquid Glass
  - Disabled `clipsToBounds` on iOS 26+ to allow proper Liquid Glass pill overflow
  - Tab bar height now adjusts dynamically based on icon size

### Improvements

- **Improved**: Initial layout rendering for `CNGlassButtonGroup`
  - Added immediate layout pass after view creation for correct first render

---

## 1.3.2

### New Features

- **Added**: Badge support for `CNGlassButtonGroup` icon buttons (PR #11 by @anirudhrao-github)
  - New `badgeCount` property on `CNButtonData.icon()` for displaying notification badges
  - Badges display as red circles with white text, showing "99+" for counts over 99
  - Uses UIKit overlay on iOS to prevent glass effect sampling artifacts
  - Proper clipping during page transitions

### Improvements

- **Improved**: Added library-level documentation for better API discoverability
  - Enhanced dartdoc comments for `button`, `button_data`, `button_style`, and `cupertino_native` libraries
  - 91.4% API documentation coverage

- **Fixed**: Dart formatting issues for pub.dev compliance
  - Resolved formatting in `button.dart` and `glass_button_group.dart`
  - Achieves 160/160 pana score

---

## 1.3.1

### Bug Fixes

- **Fixed**: Tint color now works correctly when buttons are inside `CNGlassButtonGroup` (PR #8 by @anirudhrao-github)
  - Previously, button tint colors were ignored when placed inside grouped glass buttons
  - Now buttons properly inherit and display their configured tint colors within button groups

---

## 1.3.0

### New Features

- **Added**: `CNTabBarNative` - Native iOS 26 Tab Bar with full UITabBarController integration
  - Uses native `UITabBarController` + `UISearchController` for authentic iOS 26 liquid glass effects
  - `CNTabBarNative.enable()` / `CNTabBarNative.disable()` for app-level tab bar management
  - `CNTab` class for tab configuration with SF Symbols and search tab support
  - Callbacks: `onTabSelected`, `onSearchChanged`, `onSearchSubmitted`, `onSearchCancelled`, `onSearchActiveChanged`
  - Full badge count support and dynamic styling

- **Added**: `CNSearchScaffold` - Native search scaffold controller for standalone search UI

- **Added**: `CNToast` - Toast notification widget with Liquid Glass effects
  - Static methods: `show()`, `success()`, `error()`, `warning()`, `info()`, `loading()`
  - Duration presets: short (2s), medium (3.5s), long (5s)
  - Position options: top, center, bottom
  - Auto-dismiss with queue management
  - `CNLoadingToastHandle` for dismissing loading toasts

- **Added**: `label` property to `CNTabBarSearchItem` for customizing the search tab label
  - Defaults to 'Search' to match iOS native behavior

- **Added**: `preserveTopToBottomOrder` property to `CNPopupMenuButton` (Issue #3)
  - When `true`, menu items maintain top-to-bottom order (1,2,3,4) regardless of menu direction
  - Default `false` preserves native iOS behavior where item 1 stays closest to the button
  - Uses `UIDeferredMenuElement.uncached` for dynamic position detection

### Improvements

- **Enhanced**: `PlatformVersion` now auto-initializes on first access
  - No longer need to call `await PlatformVersion.initialize()` in `main()`
  - Just use `PlatformVersion.isIOS26OrLater` directly
  - Old `initialize()` method kept for backwards compatibility (marked deprecated)

- **Added**: New helper properties to `PlatformVersion`:
  - `isIOS`, `isMacOS`, `isAndroid`, `isApple`
  - `isIOSVersionInRange(min, max)`, `isMacOSVersionInRange(min, max)`

### Bug Fixes

- **Fixed**: `CNPopupMenuButton.icon` now respects the order defined in items (Issue #3)
  - Added `preserveTopToBottomOrder` parameter to control item ordering behavior
  - Native iOS behavior keeps first item closest to button; set `preserveTopToBottomOrder: true` for consistent top-to-bottom order

- **Fixed**: Tab bar shadow artifact appearing over modals and bottom sheets (Issue #2)
  - Changed `configureWithDefaultBackground()` to `configureWithTransparentBackground()`
  - Added explicit shadow removal: `shadowColor = .clear`, `shadowImage = UIImage()`
  - Added `container.clipsToBounds = true` and `layer.shadowOpacity = 0`

- **Fixed**: Search bar keyboard auto-opening behavior (Issue #1)
  - `automaticallyActivatesSearch: false` now properly prevents keyboard from auto-opening
  - This is native iOS behavior - the search bar expands but keyboard only opens on text field tap

---

## 1.2.0

### New Features

- **Added**: iOS 26 Search Tab Feature for CNTabBar with animated Liquid Glass expansion
  - Native `UISearchTab`-style search integration that follows Apple's iOS 26 design
  - Search button expands into a full search bar with smooth spring animation
  - Tabs collapse to icon-only mode when search is active
  - Full Flutter fallback for iOS < 26 with identical behavior

- **Added**: `CNTabBarSearchItem` configuration class for search tab customization
  - `placeholder`: Custom placeholder text for the search field
  - `onSearchChanged`: Callback for live filtering as user types
  - `onSearchSubmit`: Callback when user submits search
  - `onSearchActiveChanged`: Callback for expand/collapse state changes
  - `automaticallyActivatesSearch`: Control keyboard auto-activation behavior

- **Added**: `CNTabBarSearchStyle` for visual customization
  - Icon sizes, colors, and active states
  - Search bar dimensions, padding, and border radius
  - Animation duration control
  - Clear button visibility toggle

- **Added**: `CNTabBarSearchController` for programmatic search control
  - `activateSearch()` / `deactivateSearch()`: Expand/collapse search programmatically
  - `text` property: Get/set search text
  - `clear()`: Clear search text with optional deactivation
  - Listener support for reactive state management

### Improvements

- **Enhanced**: `automaticallyActivatesSearch` now properly controls keyboard behavior
  - When `false`: Search bar expands but keyboard only opens when user taps the text field
  - When `true` (default): Keyboard opens automatically when search expands
  - Mirrors `UISearchTab.automaticallyActivatesSearch` from UIKit

### Bug Fixes

- **Fixed**: `MissingPluginException` errors during hot reload for `setItems` and `refresh` methods
  - Added try-catch error handling to prevent crashes during development
  - Search view now handles all expected method channel calls

---

## 1.1.9

### New Features

- **Added**: Lightweight `setBadges` method for CNTabBar to update badge values without rebuilding the entire tab bar
  - Previously, badge updates required recreating all tab bar items which caused visible flicker
  - New implementation only updates `badgeValue` on existing UITabBarItems for smooth, instant badge changes
  - Automatically detected when only badges changed (not labels, icons, or symbols) and uses fast path

### Improvements

- **Optimized**: CNTabBar now detects badge-only updates in `_syncPropsToNativeIfNeeded()` and calls lightweight native `setBadges` method instead of full `setItems` rebuild
- **Performance**: Badge updates are now instant with no view recreation or animation interruption

---

## 1.1.8

### Fixes

- **Fixed**: Visual update - minor bug fixes and improvements

---

## 1.1.7

### Fixes

- **Fixed**: Split mode tab selection bug where the wrong tab appeared selected on first load
  - **Issue**: When using `split: true` in CNTabBar, the right bar (e.g., Rewards tab) would incorrectly appear selected even when the left bar tab (e.g., Discover) was actually selected
  - **Root Cause**: In the `refresh` method, when restoring selection after cycling through tabs for label rendering, the code was incorrectly setting `right.selectedItem = rightItems.first` when `rightOriginal` was nil
  - **Solution**: Changed to restore the original selection directly (`right.selectedItem = rightOriginal`), which correctly keeps the right bar unselected when a left bar tab is active

- **Fixed**: Added `setSelectedIndex` call after `refresh` in Flutter widget to ensure correct selection state after view initialization

---

## 1.1.6

### Fixes

- **Fixed**: Attempted fix for split mode tab selection (superseded by 1.1.7)

---

## 1.1.5

### Breaking Changes

- **iOS Minimum Version**: Raised iOS deployment target from 13.0 to **15.0**
  - Required for `@FocusState` and other iOS 15+ SwiftUI features
  - Most production apps already target iOS 15+ (released September 2021)

### Fixes

- **Fixed**: Swift compiler error `'FocusState' is only available in iOS 15.0 or newer`
- **Fixed**: Swift compiler error `'self' used before 'super.init' call` in CNSearchBar
- **Fixed**: Pod installation issues when used in projects with iOS 15+ deployment target

---

## 1.1.4

### Fixes

- **Fixed**: Minor internal improvements

---

## 1.1.3

### Fixes

- **Fixed**: Full 50/50 pub.dev static analysis score (160/160 pana points)
- **Fixed**: All remaining lint and formatting issues

---

## 1.1.2

### Fixes

- **Fixed**: Dart formatter compliance

---

## 1.1.1

### Fixes

- **Fixed**: Resolved `use_build_context_synchronously` lint warnings

---

## 1.1.0

### Documentation Overhaul

- **Added**: Complete documentation for all widgets with real iOS 26 screenshots
- **Added**: CNSwitch documentation with controller examples
- **Added**: CNPopupMenuButton documentation with text and icon variants
- **Added**: CNSegmentedControl documentation with SF Symbols support
- **Added**: Button Styles Gallery showcasing multiple button styles
- **Added**: Popup menu opened state preview image
- **Enhanced**: Features table with Controller column
- **Enhanced**: All images now use centered alignment for better presentation

### New Screenshots

- Real iOS 26 Liquid Glass component screenshots (replacing AI-generated placeholders)
- Button styles gallery (4 preview images)
- Switch, Slider, Popup Menu, Segmented Control, Tab Bar previews
- Popup menu opened state preview

### Test Suite Updates

- **Added**: Comprehensive widget tests for CNSearchBar, CNFloatingIsland, CNGlassButtonGroup
- **Added**: Controller tests for CNSearchBarController, CNFloatingIslandController, CNSliderController
- **Added**: Data model tests for CNButtonData, CNButtonDataConfig, CNSymbol, CNImageAsset
- **Updated**: Platform and method channel tests with error handling and null response tests
- **Updated**: Enum tests for all new enums (CNGlassEffect, CNGlassEffectShape, CNSpotlightMode, etc.)
- **Total**: 82 tests covering all major components and APIs

---

## 1.0.6

### Improvements

- **Fixed**: Dart formatting issues to achieve full 50/50 static analysis score on pub.dev
- **Added**: Preview image for pub.dev package page

---

## 1.0.5

### Improvements

#### Static Analysis Cleanup
- **Fixed**: All `use_build_context_synchronously` warnings by capturing context-derived values before async gaps
- **Fixed**: `dangling_library_doc_comments` warning
- **Fixed**: `unnecessary_library_name` and `unnecessary_import` warnings
- **Improved**: Pub points score (static analysis section)

---

## 1.0.4

### Bug Fixes

#### CNButton Tap Detection (iOS < 26 Fallback)
- **Fixed**: Unreliable tap detection in CupertinoButton fallback mode
- **Issue**: Buttons showed press animation but `onPressed` didn't fire consistently
- **Solution**: Added `minSize: 0` to prevent CupertinoButton's internal minimum size from conflicting with SizedBox constraints
- **Added**: Explicit `borderRadius` and `pressedOpacity` for better hit testing and visual feedback

---

## 1.0.3

### Bug Fixes

#### Critical: iOS 18 Crash Fix
- **Fixed**: Reverted GestureDetector overlay that caused crash on iOS 18
- **Error**: `unrecognized selector sent to instance 'onTap:'`
- **Solution**: Removed Stack/GestureDetector approach, kept simple CupertinoButton

#### Icon Button Padding (kept from 1.0.2)
- **Fixed**: Increased default padding for icon buttons from 4 to 8 pixels

---

## 1.0.2 (BROKEN - DO NOT USE)

### Bug Fixes

#### CNButton Tap Detection (iOS < 26 Fallback)
- **BROKEN**: Added GestureDetector overlay that crashed on iOS 18
- Use 1.0.3 instead

#### Icon Button Padding
- **Fixed**: Increased default padding for icon buttons from 4 to 8 pixels
- Icons now have proper breathing room from the button border

---

## 1.0.1

* **Pub Points Improvement**: Addressed static analysis issues to improve package score.
* **Fix**: Resolved `use_build_context_synchronously` warnings across multiple components.
* **Fix**: Replaced deprecated `Color.value` and `withOpacity` usages with modern alternatives.
* **Documentation**: Added missing documentation for public members.

## 1.0.0

**Major Release - Complete iOS Fallback Fixes**

This release addresses critical issues that caused components to malfunction on iOS versions below 26.

### Breaking Changes
- Package renamed from `cupertino_native_plus` to `cupertino_native_better`
- Main import changed to `package:cupertino_native_better/cupertino_native_better.dart`

### Bug Fixes

#### CNButton Label Disappearing (iOS < 26)
- **Fixed**: Buttons with both icon AND label now correctly display both elements in fallback mode
- **Root Cause**: `widget.isIcon` was returning `true` for any button with an icon, even if it also had a label
- **Solution**: Changed fallback check to `widget.isIcon && widget.label == null` to only treat truly icon-only buttons as icon-only

#### CNTabBar Icons Not Showing (iOS < 26)
- **Fixed**: Tab bar icons now render correctly using CNIcon instead of empty placeholder circles
- **Root Cause**: Fallback code only checked for `customIcon`, ignoring SF Symbols (`icon`/`activeIcon`)
- **Solution**: Added `_buildTabIcon()` helper that properly handles all icon types with correct priority

#### CNIcon/CNButton/CNPopupMenuButton Showing "..." (iOS < 26)
- **Fixed**: All CN components now properly render SF Symbols on older iOS versions
- **Root Cause**: Components were checking `shouldUseNativeGlass` (iOS 26+) for SF Symbol support, but SF Symbols work on iOS 13+
- **Solution**: Added new `supportsSFSymbols` getter that always returns true on iOS/macOS

### New Features
- Added `PlatformVersion.supportsSFSymbols` for checking SF Symbol availability (iOS 13+, macOS 11+)
- Comprehensive dartdoc documentation for all public APIs
- Full comparison table with other packages in README

### Documentation
- Complete rewrite of README with feature comparison
- Migration guide from cupertino_native_plus
- Comprehensive code examples for all widgets

---

## 0.0.9

* Package preparation for public release
* Updated repository URLs

## 0.0.8

* Fixed SF Symbol rendering in fallback mode for CNButton
* Fixed SF Symbol rendering in fallback mode for CNPopupMenuButton
* Added proper imports for CNIcon in button and popup components

## 0.0.7

* Added `supportsSFSymbols` getter to PlatformVersion
* SF Symbols now render natively on all iOS versions (13+), not just iOS 26+
* Separated Liquid Glass support (iOS 26+) from SF Symbol support (iOS 13+)

## 0.0.6

* **Dark Mode Support for LiquidGlassContainer**: Added automatic dark mode detection and synchronization for LiquidGlassContainer, ensuring the glass effect correctly adapts to Flutter's theme changes
* **Gesture Detection Fixes**: Fixed gesture handling in LiquidGlassContainer by wrapping platform views in IgnorePointer, preventing the native view from intercepting touch events and allowing child widgets to receive gestures properly
* **Brightness Syncing Improvements**: Enhanced brightness synchronization for icons and other components, ensuring they automatically update when the system theme changes

## 0.0.5

* **Performance Improvements**: Added method channel updates for button groups to prevent full rebuilds and eliminate freezes when updating button parameters
* **Preserved Animations**: Button groups now update smoothly without losing native animations when button properties change (icon, color, image asset, etc.)
* **Efficient Updates**: Implemented granular updates for individual buttons in groups, only updating changed buttons instead of rebuilding the entire group
* **Reactive SwiftUI Updates**: Converted button group SwiftUI views to use ObservableObject pattern for efficient reactive updates
* **Button Parameter Updates**: Individual buttons in groups can now be updated dynamically via method channels without full view rebuilds

## 0.0.4

* **PNG Image Support**: Added full support for PNG images in all components (buttons, icons, popup menus, tab bars, glass button groups)
* **Automatic Asset Resolution**: Implemented automatic asset resolution based on device pixel ratio, similar to Flutter's automatic asset selection. The system now automatically selects the appropriate resolution-specific asset (e.g., `assets/icons/3.0x/checkcircle.png` for @3x devices) or falls back to the closest bigger size
* **ImageUtils Consolidation**: Consolidated all image loading, format detection, scaling, and tinting logic into a shared `ImageUtils.swift` class for better code maintainability and consistency
* **Fixed PNG Rendering**: Fixed PNG image rendering issues in buttons and glass button groups
* **Fixed Image Orientation**: Fixed image flipping issues for both PNG and SVG images when colors are applied
* **Made buttonIcon Optional**: Made `buttonIcon` parameter optional in `CNPopupMenuButton.icon` constructor, allowing developers to use only `buttonImageAsset` or `buttonCustomIcon`
* **Improved Glass Effect Appearance**: Fixed glass effect appearance synchronization with Flutter's theme mode to prevent dark-to-light transitions on initial render
* **Enhanced Image Format Detection**: Improved automatic image format detection from file extensions and magic bytes
* **Better Fallback Handling**: Improved fallback behavior when asset paths fail to load, ensuring images still render from provided image bytes

## 0.0.3

* Updated README to showcase all icon types (SVG assets, custom icons, and SF Symbols)
* Added comprehensive examples for all icon types in Button, Icon, Popup Menu Button, and Tab Bar sections
* Added icon support overview at the beginning of "What's in the package" section
* Clarified that all components support multiple icon types with unified priority system

## 0.0.2

* Updated README with corrected version requirements and improved documentation
* Fixed iOS minimum version requirement (13.0 instead of 14.0)
* Removed incorrect Xcode 26 beta requirement
* Added Contributing and License sections
* Improved package description and introduction

## 0.0.1

* Initial release
* Fixed iOS 26+ version detection using Platform.operatingSystemVersion parsing
* Native Liquid Glass widgets for iOS and macOS
* Support for CNButton, CNIcon, CNSlider, CNSwitch, CNTabBar, CNPopupMenuButton, CNSegmentedControl
* Glass effect unioning for grouped buttons
* LiquidGlassContainer for applying glass effects to any widget
