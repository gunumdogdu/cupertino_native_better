## 2.27.0

> On macOS, SF Symbols with a colour are drawn at the size and weight they ask for. **Coloured icons in macOS apps get larger:** they used to be drawn at 13 points, whatever their size. iOS is unchanged.

### Fixed — a colour took away a symbol's size and weight on macOS
- **The bug.** A `CNSymbol` with a `color`, `paletteColors`, or the `hierarchical` or `multicolor` mode was drawn at the system's 13 points in regular weight. `CNSymbol('heart', size: 28, weight: CNSymbolWeight.heavy)` came out right, and the same symbol with `color: CupertinoColors.systemRed` was half as large and thin.
- **Where.** `CNButton`, `CNPopupMenuButton`, the menus of `CNPopupMenuButton`, `CNContextMenu`, `CNPopupGesture` and `CNActionSheet` (the red icon of a destructive item too), and `CNToolbar`, whose items lost the weight. `CNIcon` had the right size but lost the weight, except with a plain `color`.
- **Why.** The size and the colour are two symbol configurations. UIKit adds the second to the first; AppKit's `withSymbolConfiguration` replaces it.
- **The fix.** The configurations are combined. A coloured symbol now has the size, weight and position of the same symbol without a colour, which hasn't changed and matches a stock AppKit or SwiftUI button. **If you raised a `size` to make up for this, set it back.**

### Fixed — `xmark.circle.fill` without its cross on macOS
- In one plain colour, a symbol with a cut-out, such as `xmark.circle.fill` or `checkmark.seal.fill`, was a solid shape in the controls above, in `CNSegmentedControl` and as a tinted `CNSearchBar.searchIconName`. The cut-out stays open now, as on iOS.

### Fixed — `tint` made some symbols smaller on macOS
- On a glass, gray or bordered `CNButton` or `CNPopupMenuButton`, a tall or wide symbol such as `square.and.arrow.up` shrank by about a fifth when the button had a `tint`, and a button with a title next to it asked for more height (48 points instead of 36). Both are now the same with and without a tint.
- **Checked.** A repro screen (`PROBE=macsymbols`) on macOS 27.2 shows each symbol without a colour next to every way to colour it, and all of a row now measure the same. Menus, the toolbar, the search bar, custom icons, image assets and disabled buttons were compared between 2.26.2 and this version in the plugin's own code; custom icons and image assets are drawn as before.

## 2.26.2

> A `CNSegmentedControl` keeps its selection when its colour changes, on a light/dark switch for example (#271). A `CNPopupMenuButton` that changes and changes back within a few seconds reports its menu's selections again. Symbol colours are drawn on Liquid Glass in every rendering mode.

### Fixed — a segmented control lost its selection when `color` changed (#271)
- **The bug.** On iOS, a `CNSegmentedControl` whose `color` changed, such as one that follows light and dark mode, showed no selected segment from then on. `selectedIndex` hadn't changed, so nothing selected it again.
- **Why.** The native control builds its segments again when its style changes, and removing them clears the selection.
- **The fix.** The selection is kept while the segments are built again, and they are built again only when the icons' style changed. macOS kept its selection already.
- `iconColor`, `iconRenderingMode`, `iconPaletteColors` and `iconGradientEnabled` now apply when they change, on iOS and macOS. Before, they applied only when the control was created. A `color` set back to null gives the system's colour again.

### Fixed — `CNSegmentedControl.iconSize` had no effect
- It is documented to override the size of all symbols, but every `CNSymbol` has a size (24 by default) and that one was used. **If your app sets `iconSize`, its symbols now take that size.**

### Fixed — a popup menu button could stop reporting selections
- **The bug.** A `CNPopupMenuButton` that changed and changed back within about five seconds, by its symbol (play, pause, play) or by light and dark mode, still opened its menu, but `onSelected` was no longer called, and it could show the other symbol or the other mode's colours. Since 2.8.0.
- **Why.** Such a change shows another native button, and the previous one is kept for a moment to be shown again. When it was, letting go of the other one also disconnected the one just shown. The outgoing button was also given the new symbol and colours before it was put away.
- **The fix.** Each native button is let go of by itself, with a record of what it really shows, and one that is about to be replaced is left as it is.

### Fixed — symbol colours on Liquid Glass, and colours that were taken away
- On iOS, `CNButton`, `CNPopupMenuButton` and `CNToolbar` drew a symbol with a `color` and `CNSymbolRenderingMode.hierarchical` in black or white on glass. `CNPopupMenuButton` did so for a `color` without a mode as well, and ignored it in every style with `monochrome`. `CNToolbar` drew `multicolor` symbols in one colour. They now have their colours, as the other styles do.
- A `color`, `mode` or `paletteColors` that is changed or taken away from the symbol of a `CNButton`, `CNPopupMenuButton` or `CNIcon` now applies to the control on screen. So do `CNSlider.thumbColor` and `trackBackgroundColor` when they are set back to null.
- `CNIcon` draws `paletteColors` on macOS.
- A `CNButton` with an `imageAsset` sent its image to the native button on every rebuild; it sends it when it changes.
- **Checked.** A repro screen (`PROBE=issue271`) on the iPhone 17 Pro simulator (iOS 26.2), the iPhone 18 Pro simulator (iOS 27.0) and macOS 27.2: each control is updated in place next to a new one with the same values, through light, dark, other icon styles, no style and back, and the two look the same at every step. With real touches on iOS 26.2, play, pause, play and then a menu item: 2.26.1 shows "pause" and counts no selection, and now it shows "play" and counts it. The hierarchical colours were compared with the system's own over 20 symbols on both iOS versions, with no differing pixel. The Dart tests for all of this fail on 2.26.1.

Thanks to @bernd70 for #271, with the cause, an example and a proposed fix.

## 2.26.1

> On Flutter versions before 3.50.3, hiding a page with one of these controls and showing it again no longer empties the accessibility tree on iOS (#269).

### Fixed — going back to a page could leave the app without accessibility elements (#269)
- **The bug.** On iOS with Flutter before 3.50.3: go to another tab of an `IndexedStack` and back to one with a control of this package, and VoiceOver and UI tests could find nothing in the app until it restarted. The screen looked normal and took taps.
- **Why.** Every control kept an `OverlayPortal` open to draw in when it needs to, and an open one has an accessibility node even while it draws nothing. When the page around the control leaves the accessibility tree and comes back, those Flutter versions list that node without sending it again, and the iOS engine can then lose the whole tree (flutter/flutter#194541, fixed in 3.50.3).
- **The fix.** The portal is open only while it draws, and closes when the accessibility tree no longer reaches the control. It still opens in the same frame as before, so what #192, #205, #254 and #256 fixed stays fixed.
- It wasn't only tabs. In tests that follow the engine's list of nodes, the same faulty update came from opening a `Drawer`, from a dialog or page that fades in with a control on it, from a push over a hidden tab, and from a tab change under an open popover. None of them sends it now.
- The README now recommends Flutter 3.50.3 or later for iOS apps, because other widgets that draw in an overlay, such as Flutter's own `Slider`, can still cause this on earlier versions.
- **Checked.** The example from the issue (`PROBE=issue269`), reading the real accessibility tree, on Flutter 3.44.0 (iPhone 17 Pro simulator, iOS 26.2) and 3.47.9 (iPhone 18 Pro simulator, iOS 27.0). Back on the first tab, 2.26.0 had no labelled elements left in 3 of 3 launches on both, and with the fix all 6 are there in 3 of 3. VoiceOver itself and a physical device weren't tried.
- **Drawing.** The screens of #192, #205, #254 and #256 look the same as in 2.26.0 on Flutter 3.44.0 and 3.47.9, and draw everything on 3.50.4. In recordings of #254 and #256, no frame shows the first page through the pushed one; with the portal kept closed, nearly every frame does on 3.47.9.

Thanks to @jplopez99 for #269, with the cause, an example and a proposed fix.

## 2.26.0

> The dot of a `CNTabBarItem.dotBadge` item stays in its place while a tab is pressed (#267), and `CNScrollEdgeEffect` can round its own corners, for a sheet with rounded corners (#265).

### Fixed — a tab bar item's dot moved while another tab was pressed (#267)
- **The bug.** On the iOS 26 tab bar, pressing a tab for about 0.3 s moved the dots of the other items up and out by 3.6 pt, and they came back about a second later.
- **Why.** While a finger is on the bar, UIKit enlarges the copy of the items that shows through its glass by 16% and lays the bar out. The dot was placed from the enlarged icon, and nothing placed it again until the glass had settled: 1.1 s later on iOS 26, about 0.25 s on iOS 27.
- **The fix.** The dot is placed from where the icon rests, without that enlargement. `CNTabBar.onItemFrames` and the bar's touch areas read the same frames, so a press no longer changes them either.
- **Checked.** A repro screen (`PROBE=issue267`) with real presses, following the dot in a recording. Before the fix it was off its place in 190 of 206 frames on the iPhone 17 Pro simulator (iOS 26.2), 46 of 240 on the iPhone 18 Pro (iOS 27.0) and 100 of 353 on the iPhone Duo (iOS 27.1). With the fix it stays in its place on all three, through presses, taps and a drag along the bar, and right to left. Resting dots are in the same pixels as in 2.25.2: on one item or all, split, right to left and in landscape.

### Added — `CNScrollEdgeEffect.cornerRadius`, for a sheet with rounded corners (#265)
- The corners of an effect in a rounded sheet had to come from a Flutter clip, and the engine puts a mask over a native view whose corners a clip cuts. @Ashhad08 saw scrolling in such a sheet jerk on a 120 Hz iPhone, and not without the clip's rounded corners. With `cornerRadius` the native view rounds its own two corners at its `edge`, so only the scrolling content needs a clip. The default is 0, square, as before. From @Ashhad08's PR #266.
- The corners are circular, as a `ClipRRect`'s are. A native layer's own default on iOS 26 and 27 is a different curve, which left a thin line of the content uncovered along the corner.
- **Checked.** A repro screen (`PROBE=issue265`) on the iPhone 17 Pro simulator (iOS 26.2) and the iPhone 18 Pro simulator (iOS 27.0), with a 24 pt radius: at the top and the bottom edge, soft and hard, `cornerRadius` looks the same as a `ClipRRect` around the effect, pixel for pixel, and a radius changed while the effect is on screen applies. The engine's mask is there with the clip and gone with `cornerRadius`. The smoother scrolling needs a 120 Hz device and wasn't measured here.

Thanks to @maxim-velich-gismart for #267, with an exact description and an example, and to @Ashhad08 for #265 and #266.

## 2.25.2

> The month and year wheels of an inline `CNDatePicker` can be turned inside a scroll view (#263), and its calendar no longer comes out too short on some launches.

### Fixed — an inline date picker's month and year wheels didn't turn in a scroll view (#263)
- **The bug.** An inline `CNDatePicker` in a `SingleChildScrollView` or a `ListView`: a tap on the month above the days shows the month and year wheels, but a drag on them scrolled the page and the wheels stayed where they were. Sideways drags and day taps worked.
- **Why.** Flutter decides whether a drag goes to a native view or to the page around it. The inline picker asked for taps and sideways drags only, because the page should scroll from a calendar, and Flutter couldn't see that the calendar was showing wheels.
- **The fix.** The native view tells Dart whether a touch landed on a wheel, before the touch itself arrives, and the picker takes a vertical drag only if it starts on one. From the days, the header and the space around the wheels, a vertical drag still scrolls the page.
- **Checked.** A repro screen (`PROBE=issue263`) with real touches, on the iPhone 18 Pro simulator (iOS 27.0) and the iPhone 17 Pro simulator (iOS 26.2), with Flutter 3.44, and on iOS 26.2 with Flutter 3.50. Before the fix, a drag on either wheel scrolled the page by 250 to 300 pt and the value didn't change. Now both wheels turn, `onChanged` gets the new month and year, and the page stays put. It scrolls from the days and from above, below and beside the wheels, also right after a wheel was turned, and a sideways drag still turns the calendar's page.

### Fixed — an inline calendar was too short on some launches
- **The bug.** Now and then an inline `CNDatePicker` was about 50 pt too short, and what follows it was drawn over the last week.
- **Why.** Dart asks the native view for its size when it is created, and the native view also reports its size when it changes. The answer can be measured before the calendar has its width (324 pt tall instead of 375 pt), and the engine can deliver it after a newer report. It then replaced the right size. `CNPopUpButton` and `CNGauge` ask for their size the same way.
- **The fix.** In all three, on iOS and macOS, an answer that arrives after a newer report is ignored.
- **Checked.** On the iPhone 18 Pro simulator (iOS 27.0), the answer came last in 2 of 38 cold launches before the fix and the calendar kept 324 pt. With the fix it came last in 1 of 38 and the calendar kept its 375 pt. Dart tests cover the three widgets, and each fails without the fix.

Thanks to @lthurr for #263, with an example that showed it right away.

## 2.25.1

> On iOS 26, a `CNTabBar` now appears on its selected item, with or without titles, instead of sliding its selection in from the first item at launch and whenever it is created again (#261).

### Fixed — the tab bar's selection slid in from the first item on iOS 26 (#261)
- **The bug.** A `CNTabBar` whose selected item isn't the first: at launch, or when the bar is created again (after a modal closes, for example), the Liquid Glass selection appeared on the first item and slid to the selected one in about a quarter of a second.
- **Why.** One run loop turn after creating the bar, an old workaround laid it out and set its items again, so the background and titles render on older iOS. On iOS 26 that turn comes before the bar is in a window, and when the bar reached the screen, UIKit drew the selection moving in from the first item.
- **The fix.** @IbiliAze's PR skipped the workaround for bars without titles. It now doesn't run on iOS 26 and later for any bar, and runs as before on older iOS. In its place, every label is laid out once the bar is in a window, before its first frame, the way the bar already did 50 ms after creation. A bar with a custom label font no longer moves its items a frame after it appears.
- **Checked.** A repro screen (`PROBE=pr261`) on the iPhone 17 Pro simulator (iOS 26.2), cold launched by script, with a marker that tells each launch's frames from iOS's snapshot of the previous launch. On 2.25.0 the selection slid from the first item to the third in all 10 launches: icons only, titles, split, split with titles, and a custom label font. With the fix it slid in none of 10, and not when the bar was created again. A 267 pt bar with a 12 pt label font moved its items a frame after appearing in 2 of 3 launches with the workaround only skipped, and in none of 5 with the labels laid out in a window. On the iPhone 18 Pro simulator (iOS 27.0) the selection didn't slide before or after the fix. Settled bars, with titles, badges and custom label fonts, match 2.25.0 to within a pixel.

Thanks to @IbiliAze for #261, with the cause, the fix and a frame-by-frame check.

## 2.25.0

> A menu left open while its widget is rebuilt with new entries now runs the callback of the entry chosen, not the newest one (#259). On iOS, a multi-colour image tab bar item keeps its colours, and the new `CNTabBar.onItemFrames` says where each item is (#258).

### Fixed — a menu rebuilt while open ran the newest callback (#259)
- **The bug.** A page rebuilds while one of its menus is open, with new entries and a new callback: an entry reads "Exclude day" until a timer or a stream changes it to "Include day". A `CNContextMenu`, with or without `showsPreview`, and a `CNTabBarItem.menuItems` menu keep showing the entries they opened with, so the user picked "Exclude day" and the include action ran.
- **Why.** A choice ran the widget's callback as it was when the choice came back, by then the rebuilt widget's. iOS updates an open button menu in place, so `CNPopupMenuButton`, the `CNGlassButtonGroup` popup and `CNToolbarMenu` showed the new entry and ran the matching action; the context menu and the tab bar's item menus keep theirs.
- **The fix.** Each menu sent to a native view carries a version, the native view reports the version of the menu a choice came from, and the choice runs the callback that came with that menu, or a newer one given while its entries stayed the same. The plain `CNContextMenu` and the Flutter action sheets of `CNContextMenu`, `CNTabBar`, `CNPopupMenuButton` and `CNToolbarMenu` run the callback they opened with, unless the widget still has the very same `items` list. A `showsPreview` menu whose entries are rebuilt equal is no longer sent again.
- **Checked.** A repro screen (`PROBE=issue259`) on the iPhone 18 Pro simulator (iOS 27.0), with real touches: each menu was opened while it read "Exclude day" and picked after the page changed it to "Include day". Before the fix, the context menu, the context menu with preview and the tab bar item menu ran "Include day"; now they run "Exclude day". A menu opened after the change shows and runs "Include day". The popup button, the button group and the toolbar menu update in place and run what they show, as before. Dart tests cover the five components, both context menu paths and the versions the native views send; 8 of them fail without the fix.

### Changed — a multi-colour image tab bar item keeps its colours on iOS (#258)
- `UITabBar` draws an image without a set rendering mode as a template, so a colour image given as a `CNImageAsset` (a flag, a logo, an avatar) showed as a one-colour shape in the tint. A multi-colour image is now drawn in its own colours, as native apps mark such images. A one-colour image still follows the tint, and an image whose rendering mode is already set is left as it is.
- **Checked.** On the iPhone 18 Pro simulator (iOS 27.0), a colour avatar keeps its colours, selected or not, while a one-colour PNG and SF Symbols still take the tint when selected.

### Added — `CNTabBar.onItemFrames`, where each item is (#258)
- On iOS 26 and later the bar is a capsule narrower than the widget, so the items aren't where an even split of its width puts them. `onItemFrames` gets each item's icon frame, in item order and in the bar's own coordinates, after each layout of the native bar that moves one: to open a popover from an item, or to point at it in an app tour. The docs show how to put a frame on the screen when it is used. It gets null while the icons can't be told apart one per item. Only the native iOS bar without a search item calls it.
- **Checked.** A check screen (`PROBE=pr258`) draws outlines where the frames put the items. They sit on the icons, also after the bar slides up 160 pt. As the PR was first written, the frames were screen rects taken when the native bar laid out, and they stayed behind when the bar moved without laying out again; they are now in the bar's coordinates. Dart tests cover the frames and null for missing or malformed ones.

Thanks to @bernd70 for #259, with the cause and a fix to start from, and to @dezwier for #258.

## 2.24.2

> On Flutter 3.47, a pushed page no longer goes dark after a native view in a rounded clip (a card, a round button) while it slides in or out over a page with native views, or while it shows over one (#256).

### Fixed — a pushed page went dark after a native view in a rounded clip, on Flutter 3.47 (#256)
- **The bug.** Page B has a CN widget inside a rounded clip (a `CNButton` on a card with `ClipRRect`, or in a `ClipOval`), and page A under it has CN widgets. While B slides in or out, what B paints after that clip is dark, in B's background colour: its title, its rows, its tabs. B's native views and what it paints before the clip show. At rest B is right. A scroll view paints its slivers last to first, so the dark part can sit above the clip on screen. It came with 2.24.1.
- **Why.** Flutter 3.47's engine draws what follows a native view inside a rounded clip above the native views only inside that clip; outside it, only in the base layer, under every native view (flutter/flutter#182662, reverted in Flutter 3.50). Since 2.24.1, while a route shows over page A, A places an empty native view covering the screen after its content, so that the route's content is drawn above A's native views (#254). On that engine the base layer is then cut out under it, so what B painted after the clip, which was only in the base layer, wasn't painted at all.
- **The fix.** On Flutter 3.47 in an iOS app, while a route shows the routes under it (sliding in or out, or a dialog or sheet over a page), a CN widget inside a rounded clip also places an empty native view that covers the screen right after each rounded clip around it, outside the clip. What follows the clip then follows a native view without a rounded clip, and is drawn in an overlay above the native views again. It is placed as each frame is put together, so a clip painted again on its own (an image fading in beside the native view) keeps it. A few of these views are kept ready while CN widgets are on screen, as many as the most rounded clips around them on one page, so a pushed page has them from its first frame. Flutter 3.44 and 3.50 don't need them and don't get them, and neither do widget tests.
- **Checked.** A repro screen (`PROBE=issue256`) on the iPhone 18 Pro simulator (iOS 27.0) with Flutter 3.47.9: page B has a card with a `CNButton` between its photo and its title. In a normal-speed recording of two push and pop cycles, B's title and the rows under it were dark in 45 of the 55 frames where B shows on 2.24.1, and are in none of 59 with the fix. With B's buttons in `ClipOval`s instead, none of 89 is dark. The #192, #205, #205 stacked-pages and #254 screens match 2.24.1. Dart tests: one empty native view right after a rounded clip around a pushed page's native view while it slides, ready before the push and reused by the next one, none after the cards of the page under, none at rest or on Flutter 3.50, one per clip with two native views in it, one after each nested clip and after a circle, still there after the clip is painted again without its native view, while a dialog is up, and all disposed with the last native view. Each fails with the placing turned off.

Thanks to @des-aperitiv for #256, with a recording that showed exactly what went dark.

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

---

Releases 1.9.1 and earlier are in [CHANGELOG_1.x.md](https://github.com/gunumdogdu/cupertino_native_better/blob/main/CHANGELOG_1.x.md).
