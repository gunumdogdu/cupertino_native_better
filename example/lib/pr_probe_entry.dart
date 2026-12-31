// Headless-ish probe entrypoint for PR verification.
//
// The simulator has no tap automation available here, so instead of driving
// the demo list by hand this entrypoint boots straight into one PR test page
// in one configuration, chosen by --dart-define. Screenshot with
// `xcrun simctl io booted screenshot`.
//
//   flutter run -t lib/pr_probe_entry.dart \
//     --dart-define=PROBE=pr66 --dart-define=BACKDROP=split --dart-define=BRIGHTNESS=light
//
//   flutter run -t lib/pr_probe_entry.dart \
//     --dart-define=PROBE=pr67 --dart-define=ICON=chevron --dart-define=SIZE=20
//
//   flutter run -t lib/pr_probe_entry.dart \
//     --dart-define=PROBE=pr72 --dart-define=SCENARIO=collapse --dart-define=LABEL=before
//   (SCENARIO: resize | collapse | zero | offscreen | detach; the page auto-toggles.)
//
//   flutter run -t lib/pr_probe_entry.dart \
//     --dart-define=PROBE=actionsheet --dart-define=SCENARIO=destructive
//   (SCENARIO: destructive | nocancel | titleonly | disabled | longlist |
//    anchored; the sheet opens itself on the first frame.)
//
//   flutter run -t lib/pr_probe_entry.dart \
//     --dart-define=PROBE=alert --dart-define=SCENARIO=textfield
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=pr82
//     (also pr86, issue103, issue105, pr96, pr97, pr100, and tour, which plays
//     them one after another for a screen recording; --dart-define=AUTO=true steps all three
//     through their cases on their own, for device screenshots)
//   (SCENARIO: twobutton | destructive | threebutton | titleonly | disabled |
//    textfield | secure | twofields | supersede; the alert opens itself on the
//    first frame.)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=submenus
//     (CNPopupMenuButton subtitles and submenus; open the menus by hand)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=split5
//     (CNTabBar split with five items; use the buttons by hand)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=tabmenus
//     (CNTabBarItem.menuItems; open the menus by hand)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=datepicker \
//     --dart-define=SCENARIO=inline --dart-define=AUTO=true --dart-define=BRIGHTNESS=system
//     (CNDatePicker; SCENARIO: compact | inline | inlineTime | wheels |
//     limits, or leave it out for every section; AUTO moves the value to a
//     new month every 4 s; BRIGHTNESS=system follows
//     `xcrun simctl ui <udid> appearance`; FALLBACK=true draws the Flutter
//     fallback, which iOS 26+ never shows, by claiming to be Android)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=symboleffects
//     (2.0.0: CNIcon symbol effects and replace transitions, on timers)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=clearglass
//     (2.0.0: CNButton clearGlass / prominentClearGlass over a photo)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=slider26
//     (2.0.0: CNSlider thumbless style, ticks and neutral value, on a timer)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=tabbar
//     (CNTabBar badges, tint and font, search tab, changing items;
//     AUTO=true changes them on a timer)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=stepper
//     (CNStepper; the values and the tint change every 1.5 s. Add
//     --dart-define=FALLBACK=true to draw the Flutter fallbacks instead.)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=colorwell
//     (CNColorWell; the colours change every 1.5 s. FALLBACK=true as above;
//     add --dart-define=SCENARIO=sheet to open the fallback palette sheet.)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=pr115
//     (PRs #115-#118, demos/prs_115_118_test.dart: pr115 tab bar badge with
//     split/font/icon size, pr116 search bar fallback width (FALLBACK=true
//     on iOS 26+), pr117 uncoloured CNIcon on a dark theme, pr118 modals and
//     pickers following the system (BRIGHTNESS=system, SCENARIO=alert opens
//     the alert) and the segmented fallback (FALLBACK=true BRIGHTNESS=dark))
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=sheetdismiss
//     (email 2026-11-04: menus in bottom sheets that do not close on an
//     outside tap; host page with a native tab bar, OBSERVER=true, a
//     floating + menu in sheet 1, "…" menus in the stacked sheet 2)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=sheet
//     (2.1.0: CNNativeSheet over a map-style screen; BG=<image file> and
//     AVATARS=<png>,<png> draw local files for screenshot comparisons;
//     MIDDLE=<points> rests the sheet at that height instead of medium;
//     SMALL=<points> replaces the collapsed height; START=small opens there;
//     ROWS=name|place|distance;... replaces the People rows; SINGLE=true
//     shows the People page alone, without a tab bar)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=pagecontrol
//     (CNPageControl; the pages turn every 1.5 s. FALLBACK=true as above.)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=controls
//     (CNStepper, CNColorWell and CNPageControl on one screen, changing on
//     a timer.)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=popupbutton
//     (2.3.0: CNPopUpButton; AUTO=true changes every picker's value every
//     2 s and prints `CNB_SHOT cycle<n>` for screenshots; SCROLL=<points>
//     starts the list further down)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue124 \
//     --dart-define=OBSERVER=true
//     (#124: glass CNButton with autoHideOnModal: false under a dialog;
//     AUTO=true opens each dialog, SLOW=true in slow motion)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue126
//     (#126 to #132: the same with issue127 ... issue132; one screen each;
//     AUTO=true runs the steps of #126 to #130 and prints `CNB_SHOT <step>`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue134 \
//     --dart-define=OBSERVER=true
//     (#134 to #138: the same with issue135 ... issue138; AUTO=true runs the
//     steps of #134 to #136 and prints `CNB_SHOT <step>`; #134 needs
//     OBSERVER=true; #140 uses PROBE=issue132)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue141
//     (#141 to #144: the same with issue142 ... issue144; ARABIC=true starts
//     #142 in Arabic; AUTO=true runs #143 and #144 and prints `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue146
//     (#146 and #147, the latter as issue147; AUTO=true pushes and pops the
//     page over the rail / changes the sort label, printing `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue149
//     --dart-define=OBSERVER=true
//     (#149; AUTO=true opens and closes each sheet, printing `CNB_SHOT`;
//     #151 is issue151, tapped by hand)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue156
//     --dart-define=OBSERVER=true
//     (#156: a glass button under a sheet built like a sheet package's, and
//     a dialog away from it; AUTO=true opens each, printing `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue159
//     --dart-define=OBSERVER=true
//     (#159: a glass button under a page pushed over it and popped off it;
//     AUTO=true pushes and pops twice, printing `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue161
//     --dart-define=OBSERVER=true
//     (#161: glass buttons on a page in a PageRouteBuilder under a sheet
//     route held mid-drag, and showCupertinoSheet; AUTO=true opens each,
//     printing `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue162
//     (#162: taps above and beside CNTabBar's capsule reach the list behind
//     it; AUTO=true taps both, full and short bar, printing `CNB_TAP` and
//     `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue165
//     (#165: LiquidGlassContainer bars with appearance adaptive, light and
//     dark over white, grey, black and a dark gradient; AUTO=true scrolls
//     each under the bars in a light and a dark app, printing `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue166
//     (#166: a CNPopupMenuButton mounted again after a loading placeholder;
//     AUTO=true reloads six times, printing `CNB_RELOAD`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue167
//     (#167: CNPopupMenuButton menus left to right and right to left)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue168
//     (#168: checkedIcon on CNPopupMenuButton menus and CNPopover rows)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue169
//     (#169: contentPadding on CNPopupMenuButton and CNButton; AUTO=true
//     prints `CNB_SHOT 169`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue170
//     (#170: CNSearchBar's glass shadow beside plain SwiftUI references,
//     initialText and a setText made before the view exists; AUTO=true
//     mounts and opens the bars, printing `CNB_STATE` and `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue171
//     (#171: placeholderColor and clearButtonColor; FALLBACK=true for the
//     bar drawn in Flutter; AUTO=true prints `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue173
//     (#173: CNSearchBar right to left beside left to right, a runtime
//     switch and a pubspec font; AUTO=true prints `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue176
//     (#176: CNAccessibility.reduceTransparency and
//     CNScrollEdgeEffect.reduceTransparencyHeight; RT_MODE=34|none|0 picks
//     the height; AUTO=true prints `CNB_RT on|off` on every change)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue178
//     (#178: a right-to-left popup menu laid out right to left from the
//     first frame of its open animation; AUTO=true prints `CNB_READY 178`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue179
//     (#179: right to left, an icon and zero content padding keep the
//     popup button's label on one line; AUTO=true prints `CNB_READY 179`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue181
//     (#181: itemLabelFontFamily on the popup menu's item titles, left to
//     right and right to left; ITEM_FONT=system|Tajawal|Georgia; AUTO=true
//     prints `CNB_READY 181`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue184
//     (#184: CNSearchBar, CNSwitch, CNStepper and a glass union CNButton
//     in the middle of the screen, reaching into the home-indicator area,
//     and in a sheet header opened four times; AUTO=true prints `CNB_RECT`
//     and `CNB_SHOT` lines; ISLAND=true shows three CNFloatingIslands
//     instead, in the status bar, the middle and the home-indicator area)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue187
//     (#187: glass CNButtons with each CNButtonConfig.appearance over
//     white, grey, black and gradient content, in a light and a dark app;
//     AUTO=true prints `CNB_RECT187` and `CNB_SHOT` lines)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue190
//     (#190: a CNGlassButtonGroup on each side of a bar, the right one
//     switching between 1, 2 and 3 buttons, with and without a badge;
//     AUTO=true steps through them and prints `CNB_RECT190`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue188
//     --dart-define=OBSERVER=true
//     (#188: glass CNButtons in a Material app bar, and a DropdownButton,
//     a PopupMenuButton, a small sheet and a dialog below; AUTO=true opens
//     each and prints `CNB_RECT188` with the measured modal rect and
//     `CNB_SHOT` lines)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue192
//     --dart-define=OBSERVER=true
//     (#192: a sheet with a CNSearchBar and a red bar below it over a
//     CNTabScaffold page; TABHIDE / HOSTHIDE set the tab bar's and the host
//     views' autoHideOnModal (default false), HOST=false / TAB=false leave
//     them out, SHEET=cupertino uses a Cupertino sheet, CLIP=true clips the
//     dialog, FORM=true adds a CNSwitch row after the red bars,
//     AUTOFOCUS=true / MAXLEN=<n> set the bar's autofocus / maxLength,
//     STAY=true stops with the keyboard up; AUTO=true
//     opens the sheet, focuses the bar, opens the dialog and prints
//     `CNB_RECT192` and `CNB_SHOT` lines)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=edge
//     (#150, #195 CNScrollEdgeEffect: AUTO=true steps through rest, scrolled
//     (automatic), soft, hard, back to automatic, off and the end of the
//     list, printing `CNB_SHOT`; PROBE=edgetabs for
//     CNTabScaffold's bottomScrollEdgeEffect, NOEFFECT=true without it)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue198
//     (#198 CNGlassButtonGroup in the safe-area inset; AUTO=true rotates the
//     app and prints `CNB_SHOT`; PROBE=issue199 for #199, the scroll edge
//     band's appearance, and PROBE=issue201 for #201, spacingForGlass)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue205
//     (#205 opaque route over two live native views; AUTO=true pushes,
//     swipes and pops page B slowly, printing `CNB_SHOT`; MANY=true adds
//     ten CNSwitch rows to page B and prints `CNB_TIMING205`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue209
//     (#209 CNContextMenu.previewBuilder: four tiles to long-press;
//     PROBE=contextmenu for the CNContextMenu demo page)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue211
//     (#211 a theme set through cupertino_ui reaches the native views)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue215
//     (#215 CNTabBarNative root mode with Flutter in several tabs; AUTO=true
//     turns it on, switches tabs and prints `CNB_SHOT 215-<step>a/b` 1.5 s
//     apart; FLUTTER_TABS=1 for the one-Flutter-tab control; SCENARIO=hide
//     for CNTabBarNative.setHidden, printing `CNB_SHOT 215h-<step>`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue218
//     (#218 CNSwitch and CNStepper rows after a fast fling; AUTO=true flings
//     the list down and up, printing `CNB_RECT 218-<step>` per control and
//     `CNB_SHOT 218-<step>` once it settles; REPORT=true prints them each
//     time a scroll made with real touches comes to rest)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=symbolweight
//     (#218 CNSymbol.weight in each component, ultra light beside black;
//     AUTO=true also opens CNTabBarNative, printing `CNB_SHOT 218w-<step>`)
//   flutter run -d macos -t lib/pr_probe_entry.dart --dart-define=PROBE=pr221
//     (PR #221, a macOS sidebar selecting a section header with a row;
//     AUTO=true selects rows 0, 1, 3 and 0, then opens CNTabBarNative and
//     switches tabs, printing `CNB_SHOT pr221-<step>`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue154
//     (#153 and #154, the former as issue153; AUTO=true flips #153's third
//     row / steps #154's counter and remounts it, printing `CNB_SHOT`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue247 \
//     --dart-define=OBSERVER=true
//     (#247: inline CNDatePicker in a showCupertinoModalPopup, closed by a
//     tap on the dimmed area; prints `CNB247_CLOSED <n>` per closed popup)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=pr249 \
//     --dart-define=KIND=0
//     (PR #249, CNTabBarItem.accessibilityIdentifier; KIND 0 plain, 1 split,
//     2 with a search tab)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue251
//     (#251 and #252, the size of a customIcon: CNGlassButtonGroup's
//     customIconSize, and narrow glyphs scaled to their ink; EMBOX=true
//     starts with CNIconFit.emBox)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue254
//     (#254, an opaque page pushed over a page with native views: what it
//     paints before its first native view; AUTO=true pushes and pops over
//     8 s, printing `CNB_SHOT 254-<step>`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue256 \
//     --dart-define=BCLIP=card
//     (#256, a pushed page with a native view in a rounded clip, over a page
//     with native views; BCLIP card, buttons or none; AUTO=true pushes and
//     pops over 8 s, printing `CNB_SHOT 256-<step>`)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue259
//     (#259, every menu rebuilt with a new label and callback every FLIP
//     seconds, 4 by default; pick an item after a flip and read "Ran")
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=pr258
//     (PR #258, colour and monochrome image items; red outlines where
//     onItemFrames puts the items, also after "Move bar")
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=pr261 \
//     --dart-define=START=2
//     (PR #261, a tab bar that should appear on its item with no selection
//     slide; TITLES=on, SPLIT=on, RECREATE=on, also from pr261.env in the app bundle)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue263
//     (#263, an inline date picker in a scroll view; open the month and year
//     wheels and drag them, "Scroll" should stay at 0)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue265
//     (#265 / PR #266, scroll edge effects in a rounded sheet: rounded by a
//     clip, by cornerRadius, or square)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue267
//     (#267, press Search for 0.3 s; the dot on Inbox should not move)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue269
//     (#269, read the accessibility tree after Tab 2 and Tab 1: the page's
//     elements should be there; EXTRA=true adds a drawer and a dialog)
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue271
//     (#271, tap Next: in each pair the upper control should look like the
//     lower one, with a selection; AUTO=true steps by itself; SYSTEM=true
//     with BRIGHTNESS=system is the reporter's example; ICONS=true shows
//     buttons and icons; MODES=true every rendering mode; MENU=true: tap
//     Play / pause twice, then choose from the menu, which must count it)
//   flutter run -d macos -t lib/pr_probe_entry.dart --dart-define=PROBE=macsymbols
//     (macOS: each row is one symbol at one size, without and with colours;
//     all of a row should be equally large)
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=gauge
//     (2.3.0: CNGauge; AUTO=true moves the value every 2.5 s through the
//     normal, warning and critical zones and prints `CNB_SHOT gauge<n>`;
//     SCROLL=<points> as above)
//
// PROBE=pr67report additionally dumps the MAE/cost table to the run log.

import 'dart:async';

import 'package:cupertino_native_better/components/context_menu.dart'
    show debugContextMenuDetailDelay;
import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart' show DefaultMaterialLocalizations;

import 'demos/action_sheet.dart';
import 'demos/pr66_glass_image_asset_tint_test.dart';
import 'demos/pr67_icon_supersample_test.dart';
import 'demos/pr69_glass_effect_test.dart';
import 'demos/pr72_glass_resize_test.dart';
import 'demos/pr82_tabbar_font_first_build_test.dart';
import 'demos/pr87_tabbar_selection_after_sheet_test.dart';
import 'demos/issue103_tabbar_items_change_test.dart';
import 'demos/issue105_tabbar_dot_badge_test.dart';
import 'demos/pr96_99_icon_tap_placeholder_test.dart';
import 'demos/pr97_98_tabbar_mount_test.dart';
import 'demos/pr100_tabbar_font_runtime_test.dart';
import 'demos/pr94_tab_accessory_null_test.dart';
import 'demos/alert.dart';
import 'demos/tabbar_overlap_variants_test.dart';
import 'demos/pr111_runtime_theme_test.dart';
import 'demos/sheet_menus_dismiss_test.dart';
import 'demos/prs_115_118_test.dart';
import 'demos/issue60_tabbar_labels_after_pop_test.dart';
import 'demos/bottom_nav_indexed_test.dart';
import 'demos/issue70_tabbar_background_test.dart';
import 'demos/prs_109_110_tabbar_test.dart';
import 'demos/popup_menu_submenus_test.dart';
import 'demos/tabbar_split_five_items_test.dart';
import 'demos/tabbar_item_menus_test.dart';
import 'demos/native_tab_bar_demo.dart';
import 'demos/popup_menu_button.dart';
import 'demos/pr106_popup_menu_rebuild_test.dart';
import 'demos/date_picker.dart';
import 'demos/upgrades_2_0_probes.dart';
import 'demos/stepper.dart';
import 'demos/color_well.dart';
import 'demos/page_control.dart';
import 'demos/native_sheet_demo.dart';
import 'demos/tab_bar_demo.dart';
import 'demos/pop_up_button.dart';
import 'demos/gauge.dart';
import 'demos/issue124_button_dialog_halo_test.dart';
import 'demos/issue43_glass_interactable_under_modal_test.dart';
import 'demos/issue126_search_bar_controller_test.dart';
import 'demos/issue127_popover_present_after_test.dart';
import 'demos/issue128_floating_island_resize_test.dart';
import 'demos/issue129_popover_rows_test.dart';
import 'demos/issue130_icon_replace_color_test.dart';
import 'demos/issue131_split_tab_action_test.dart';
import 'demos/issue132_icon_only_tab_bar_test.dart';
import 'demos/issue134_search_bar_state_test.dart';
import 'demos/issue135_popover_gauge_failure_test.dart';
import 'demos/issue223_popover_row_style_test.dart';
import 'demos/issue233_popover_separator_style_test.dart';
import 'demos/issue243_popover_on_row_selected_test.dart';
import 'demos/issue244_duo_tab_bar_reduce_transparency_test.dart';
import 'demos/issue247_date_picker_popup_dismiss_test.dart';
import 'demos/pr249_tab_bar_identifiers_test.dart';
import 'demos/issue251_252_custom_icon_size_test.dart';
import 'demos/issue254_push_early_content_test.dart';
import 'demos/issue256_rounded_clip_push_test.dart';
import 'demos/issue259_menu_rebuild_test.dart';
import 'demos/issue263_date_picker_wheels_scroll_test.dart';
import 'demos/issue265_scroll_edge_corners_test.dart';
import 'demos/issue267_dot_badge_press_test.dart';
import 'demos/issue269_accessibility_tree_test.dart';
import 'demos/issue271_segmented_selection_test.dart';
import 'demos/macos_symbol_size_test.dart';
import 'demos/pr258_tab_bar_frames_test.dart';
import 'demos/pr261_tab_bar_launch_test.dart';
import 'demos/issue226_foldable_cold_start_test.dart';
import 'demos/issue227_tab_rail_press_labels_test.dart';
import 'demos/issue229_glass_glow_seam_test.dart';
import 'demos/issue235_glass_group_symbol_size_test.dart';
import 'demos/issue237_alert_rtl_first_frame_test.dart';
import 'demos/issue239_glass_outset_rtl_push_test.dart';
import 'demos/issue136_tab_bar_measure_search_test.dart';
import 'demos/issue137_slider_seek_test.dart';
import 'demos/issue138_context_menu_preview_test.dart';
import 'demos/issue141_popup_menu_button_test.dart';
import 'demos/issue142_tab_bar_font_rtl_test.dart';
import 'demos/issue143_segmented_font_labels_test.dart';
import 'demos/issue144_alert_font_rtl_test.dart';
import 'demos/issue146_tab_rail_pushed_page_test.dart';
import 'demos/issue147_popup_label_change_test.dart';
import 'demos/issue149_glass_button_under_sheet_test.dart';
import 'demos/issue156_glass_button_package_sheet_test.dart';
import 'demos/issue159_glass_button_page_pop_test.dart';
import 'demos/issue161_glass_button_page_route_builder_sheet_test.dart';
import 'demos/issue162_tab_bar_touch_regions_test.dart';
import 'demos/issue165_glass_light_appearance_test.dart';
import 'demos/issue166_popup_menu_remount_test.dart';
import 'demos/issue167_popup_menu_rtl_test.dart';
import 'demos/issue168_popup_menu_checked_icon_test.dart';
import 'demos/issue169_button_content_padding_test.dart';
import 'demos/issue170_search_bar_glass_shadow_test.dart';
import 'demos/issue171_search_bar_placeholder_color_test.dart';
import 'demos/issue173_search_bar_rtl_test.dart';
import 'demos/issue176_reduce_transparency_test.dart';
import 'demos/issue178_popup_menu_rtl_open_test.dart';
import 'demos/issue179_popup_menu_rtl_zero_padding_test.dart';
import 'demos/issue181_popup_menu_item_font_test.dart';
import 'demos/issue184_search_bar_safe_area_test.dart';
import 'demos/issue187_button_glass_appearance_test.dart';
import 'demos/issue190_glass_button_group_resize_test.dart';
import 'demos/issue188_dropdown_modal_rect_test.dart';
import 'demos/issue192_search_bar_sheet_paint_test.dart';
import 'demos/issue151_thumbless_slider_seek_test.dart';
import 'demos/issue153_button_label_color_light_dark_test.dart';
import 'demos/issue154_button_label_width_padding_test.dart';
import 'demos/issue198_glass_group_safe_area_test.dart';
import 'demos/issue199_scroll_edge_appearance_test.dart';
import 'demos/issue201_glass_group_spacing_test.dart';
import 'demos/issue205_opaque_route_slice_test.dart';
import 'demos/issue205_stacked_pages_block_test.dart';
import 'demos/context_menu.dart';
import 'demos/issue209_context_menu_preview_builder_test.dart';
import 'demos/issue211_cupertino_ui_theme_test.dart';
import 'demos/issue215_tab_bar_root_flutter_tabs_test.dart';
import 'demos/issue218_switch_fling_offset_test.dart';
import 'demos/issue218_symbol_weight_test.dart';
import 'demos/pr221_sidebar_selection_test.dart';
import 'demos/scroll_edge_effect.dart';

const String _probe = String.fromEnvironment('PROBE', defaultValue: 'pr67');
const bool _observer = bool.fromEnvironment('OBSERVER');
const int _maxLength192 = int.fromEnvironment('MAXLEN');
const String _backdrop = String.fromEnvironment(
  'BACKDROP',
  defaultValue: 'split',
);
const String _brightness = String.fromEnvironment(
  'BRIGHTNESS',
  defaultValue: 'light',
);
const String _icon = String.fromEnvironment('ICON', defaultValue: 'chevron');
const String _size = String.fromEnvironment('SIZE', defaultValue: '20');
const String _accent = String.fromEnvironment('ACCENT', defaultValue: 'blue');
const String _scenario = String.fromEnvironment(
  'SCENARIO',
  defaultValue: 'resize',
);

const bool _auto = bool.fromEnvironment('AUTO');
const bool _arabic = bool.fromEnvironment('ARABIC');

/// Takes the widgets' Flutter fallbacks on an iOS 26+ simulator.
const bool _fallback = bool.fromEnvironment('FALLBACK');

/// Stamped into the nav bar so a before/after screenshot pair can't be mixed up.
const String _label = String.fromEnvironment('LABEL', defaultValue: '');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (_fallback) debugDefaultTargetPlatformOverride = TargetPlatform.android;
  if (_probe == 'pr67report') {
    WidgetsBinding.instance.addPostFrameCallback((_) => pr67PrintReport());
  }
  if (_probe == 'issue226') issue226StartEarly();
  runApp(const _ProbeApp());
}

class _ProbeApp extends StatelessWidget {
  const _ProbeApp();

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      navigatorObservers: [if (_observer) CNTabBarRouteObserver()],
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        DefaultMaterialLocalizations.delegate,
        DefaultCupertinoLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      theme: CupertinoThemeData(
        brightness: switch (_brightness) {
          'dark' => Brightness.dark,
          // Follows the device, for light/dark screenshots of one run.
          'system' => null,
          _ => Brightness.light,
        },
        primaryColor: _accent == 'pink'
            ? CupertinoColors.systemPink
            : CupertinoColors.systemBlue,
      ),
      home: _home(),
    );
  }

  Widget _home() {
    if (_probe.startsWith('pr66')) {
      return Pr66GlassImageAssetTintTestPage(
        initialBackdrop: _backdrop,
        initialBrightness: _brightness,
      );
    }
    if (_probe == 'pr67native') {
      return Pr67NativeStripPage(label: _label);
    }
    if (_probe.startsWith('pr69')) {
      return Pr69GlassEffectTestPage(
        initialBackdrop: _backdrop == 'photo' ? 'photo' : 'stripes',
        initialTinted: _accent == 'pink',
      );
    }
    if (_probe == 'actionsheet') {
      return ActionSheetDemoPage(autoScenario: _scenario);
    }
    if (_probe.startsWith('pr72')) {
      return Pr72GlassResizeTestPage(
        initialScenario: _scenario,
        label: _label,
        autoCycle: true,
      );
    }
    if (_probe == 'issue43') {
      return const Issue43GlassInteractableUnderModalTestPage();
    }
    if (_probe == 'issue124') {
      return const Issue124ButtonDialogHaloTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue126') {
      return const Issue126SearchBarControllerTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue127') {
      return const Issue127PopoverPresentAfterTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue128') {
      return const Issue128FloatingIslandResizeTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue129') {
      return const Issue129PopoverRowsTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue130') {
      return const Issue130IconReplaceColorTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue131') {
      return const Issue131SplitTabActionTestPage();
    }
    if (_probe == 'issue132') {
      return const Issue132IconOnlyTabBarTestPage();
    }
    if (_probe == 'issue134') {
      return const Issue134SearchBarStateTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue223') {
      return const Issue223PopoverRowStyleTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue233') {
      return const Issue233PopoverSeparatorStyleTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue243') {
      return const Issue243PopoverOnRowSelectedTestPage();
    }
    if (_probe == 'issue244') {
      return const Issue244DuoTabBarReduceTransparencyTestPage(
        dark: bool.fromEnvironment('DARK'),
      );
    }
    if (_probe == 'issue247') {
      return const Issue247DatePickerPopupDismissTestPage();
    }
    if (_probe == 'issue254') {
      return const Issue254PushEarlyContentTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue256') {
      return const Issue256RoundedClipPushTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue259') return const Issue259MenuRebuildTestPage();
    if (_probe == 'pr258') return const Pr258TabBarFramesTestPage();
    if (_probe == 'pr261') return const Pr261TabBarLaunchTestPage();
    if (_probe == 'issue265') {
      return const Issue265ScrollEdgeCornersTestPage();
    }
    if (_probe == 'issue267') return const Issue267DotBadgePressTestPage();
    if (_probe == 'issue269') {
      return const Issue269AccessibilityTreeTestPage();
    }
    if (_probe == 'issue271') {
      return const Issue271SegmentedSelectionTestPage(autoCycle: _auto);
    }
    if (_probe == 'macsymbols') return const MacosSymbolSizeTestPage();
    if (_probe == 'issue263') {
      return const Issue263DatePickerWheelsScrollTestPage();
    }
    if (_probe == 'issue251') {
      return const Issue251CustomIconSizeTestPage(
        initialEmBox: bool.fromEnvironment('EMBOX'),
      );
    }
    if (_probe == 'pr249') {
      return const Pr249TabBarIdentifiersTestPage(
        initialKind: int.fromEnvironment('KIND'),
      );
    }
    if (_probe == 'issue226') {
      return const Issue226FoldableColdStartTestPage();
    }
    if (_probe == 'issue227') {
      return const Issue227TabRailPressLabelsTestPage(
        initialLabels: bool.fromEnvironment('LABELS', defaultValue: true),
      );
    }
    if (_probe == 'issue235') {
      return const Issue235GlassGroupSymbolSizeTestPage();
    }
    if (_probe == 'issue237') {
      return Issue237AlertRtlFirstFrameTestPage(
        auto: _auto,
        sheet: _scenario == 'sheet',
      );
    }
    if (_probe == 'issue239') {
      return const Issue239GlassOutsetRtlPushTestPage(auto: _auto);
    }
    if (_probe == 'issue229') {
      return Issue229GlassGlowSeamTestPage(
        scenario: _scenario,
        auto: _auto,
        interactive: bool.fromEnvironment('INTERACTIVE'),
      );
    }
    if (_probe == 'issue135') {
      return const Issue135PopoverGaugeFailureTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue136') {
      return const Issue136TabBarMeasureSearchTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue137') {
      return const Issue137SliderSeekTestPage();
    }
    if (_probe == 'issue138') {
      return const Issue138ContextMenuPreviewTestPage();
    }
    if (_probe == 'issue141') {
      return const Issue141PopupMenuButtonTestPage();
    }
    if (_probe == 'issue142') {
      return const Issue142TabBarFontRtlTestPage(arabic: _arabic);
    }
    if (_probe == 'issue143') {
      return const Issue143SegmentedFontLabelsTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue144') {
      return const Issue144AlertFontRtlTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue146') {
      return const Issue146TabRailPushedPageTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue147') {
      return const Issue147PopupLabelChangeTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue149') {
      return const Issue149GlassButtonUnderSheetTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue156') {
      return const Issue156GlassButtonPackageSheetTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue159') {
      return const Issue159GlassButtonPagePopTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue161') {
      return const Issue161GlassButtonPageRouteBuilderSheetTestPage(
        autoCycle: _auto,
      );
    }
    if (_probe == 'issue162') {
      return const Issue162TabBarTouchRegionsTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue165') {
      return const Issue165GlassLightAppearanceTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue166') {
      return const Issue166PopupMenuRemountTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue167') {
      return const Issue167PopupMenuRtlTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue168') {
      return const Issue168PopupMenuCheckedIconTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue169') {
      return const Issue169ButtonContentPaddingTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue170') {
      return const Issue170SearchBarGlassShadowTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue171') {
      return const Issue171SearchBarPlaceholderColorTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue173') {
      return const Issue173SearchBarRtlTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue176') {
      return const Issue176ReduceTransparencyTestPage(
        autoCycle: _auto,
        initialMode: String.fromEnvironment('RT_MODE', defaultValue: '34'),
      );
    }
    if (_probe == 'issue178') {
      return const Issue178PopupMenuRtlOpenTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue179') {
      return const Issue179PopupMenuRtlZeroPaddingTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue187') {
      return Issue187ButtonGlassAppearanceTestPage(
        autoCycle: _auto,
        tallHeight: const int.fromEnvironment(
          'TALL',
          defaultValue: 72,
        ).toDouble(),
      );
    }
    if (_probe == 'issue190') {
      return const Issue190GlassButtonGroupResizeTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue188') {
      return const Issue188DropdownModalRectTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue192') {
      return const Issue192SearchBarSheetPaintTestPage(
        autoCycle: _auto,
        tabBarHides: bool.fromEnvironment('TABHIDE'),
        hostHides: bool.fromEnvironment('HOSTHIDE'),
        hostViews: bool.fromEnvironment('HOST', defaultValue: true),
        tabBar: bool.fromEnvironment('TAB', defaultValue: true),
        cupertinoSheet: String.fromEnvironment('SHEET') == 'cupertino',
        clipDialog: bool.fromEnvironment('CLIP'),
        form: bool.fromEnvironment('FORM'),
        autofocus: bool.fromEnvironment('AUTOFOCUS'),
        maxLength: _maxLength192 > 0 ? _maxLength192 : null,
        stay: bool.fromEnvironment('STAY'),
      );
    }
    if (_probe == 'issue184') {
      return const Issue184SearchBarSafeAreaTestPage(
        autoCycle: _auto,
        islands: bool.fromEnvironment('ISLAND'),
      );
    }
    if (_probe == 'issue181') {
      return const Issue181PopupMenuItemFontTestPage(
        autoCycle: _auto,
        initialFont: String.fromEnvironment(
          'ITEM_FONT',
          defaultValue: 'Tajawal',
        ),
      );
    }
    if (_probe == 'issue151') {
      return const Issue151ThumblessSliderSeekTestPage();
    }
    if (_probe == 'issue153') {
      return const Issue153ButtonLabelColorLightDarkTestPage(autoCycle: _auto);
    }
    if (_probe == 'edgetabs') {
      return const ScrollEdgeEffectTabsDemoPage(
        autoCycle: _auto,
        effect: !bool.fromEnvironment('NOEFFECT'),
      );
    }
    if (_probe == 'issue198') {
      return const Issue198GlassGroupSafeAreaTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue199') {
      return const Issue199ScrollEdgeAppearanceTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue201') {
      return const Issue201GlassGroupSpacingTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue205') {
      return Issue205OpaqueRouteSliceTestPage(
        autoCycle: _auto,
        many: const bool.fromEnvironment('MANY'),
        clip: Issue205Clip.values.byName(
          const String.fromEnvironment('CLIP', defaultValue: 'none'),
        ),
      );
    }
    if (_probe == 'issue205b') {
      return const Issue205StackedPagesBlockTestPage(
        autoCycle: _auto,
        clipNone: bool.fromEnvironment('CLIPNONE'),
        chips: bool.fromEnvironment('CHIPS'),
      );
    }
    if (_probe == 'contextmenu') {
      return const ContextMenuDemoPage();
    }
    if (_probe == 'issue209') {
      if (const bool.fromEnvironment('SLOW')) {
        debugContextMenuDetailDelay = const Duration(milliseconds: 1500);
      }
      return const Issue209ContextMenuPreviewBuilderTestPage();
    }
    if (_probe == 'issue211') {
      return const Issue211CupertinoUiThemeTestPage();
    }
    if (_probe == 'issue215') {
      return const Issue215TabBarRootFlutterTabsTestPage(
        autoCycle: _auto,
        autoFlutterTabs: int.fromEnvironment('FLUTTER_TABS', defaultValue: 3),
        autoScenario: _scenario == 'hide' ? 'hide' : 'switch',
      );
    }
    if (_probe == 'issue218') {
      return const Issue218SwitchFlingOffsetTestPage(
        autoCycle: _auto,
        reportScrollEnds: bool.fromEnvironment('REPORT'),
      );
    }
    if (_probe == 'symbolweight') {
      return const Issue218SymbolWeightTestPage(autoCycle: _auto);
    }
    if (_probe == 'pr221') {
      return const Pr221SidebarSelectionTestPage(autoCycle: _auto);
    }
    if (_probe == 'edge') {
      return const ScrollEdgeEffectDemoPage(autoCycle: _auto);
    }
    if (_probe == 'issue154') {
      return const Issue154ButtonLabelWidthPaddingTestPage(autoCycle: _auto);
    }
    if (_probe == 'symboleffects') {
      return const SymbolEffectsProbePage();
    }
    if (_probe == 'clearglass') {
      return const ClearGlassProbePage();
    }
    if (_probe == 'slider26') {
      return const Slider26ProbePage();
    }
    if (_probe == 'pr106') {
      return const Pr106PopupMenuRebuildTestPage(autoCycle: true);
    }
    if (_probe == 'submenus') {
      return const PopupMenuSubmenusTest();
    }
    if (_probe == 'split5') {
      return const TabBarSplitFiveItemsTestPage();
    }
    if (_probe == 'menulayout') {
      return const PopupMenuButtonDemoPage();
    }
    if (_probe == 'prominent') {
      return const NativeTabBarDemoPage(
        autoLaunch: true,
        initialAsRoot: true,
        initialProminent: bool.fromEnvironment('PROMINENT', defaultValue: true),
      );
    }
    if (_probe == 'tabmenus') {
      return const TabBarItemMenusTestPage();
    }
    if (_probe == 'pr82') {
      return const Pr82TabBarFontFirstBuildTestPage(autoCycle: _auto);
    }
    if (_probe == 'issue103') {
      return const Issue103TabBarItemsChangeTestPage(autoCycle: _auto);
    }
    if (_probe == 'pr86') {
      return const Pr87TabBarSelectionAfterSheetTestPage();
    }
    if (_probe == 'tour') {
      return const _Tour();
    }
    if (_probe == 'pr96') {
      return const Pr96And99IconTapPlaceholderTestPage();
    }
    if (_probe == 'pr97') {
      return const Pr97And98TabBarMountTestPage(autoCycle: _auto);
    }
    if (_probe == 'pr100') {
      return const Pr100TabBarFontRuntimeTestPage(autoCycle: _auto);
    }
    if (_probe == 'pr94') {
      return const Pr94TabAccessoryNullTestPage(autoCycle: true);
    }
    if (_probe == 'issue105') {
      return const Issue105TabBarDotBadgeTestPage(autoCycle: _auto);
    }
    if (_probe.startsWith('pr109') || _probe == 'pr110') {
      return Prs109110TabBarTestPage(
        mode: switch (_probe) {
          'pr109fade' => 'fade',
          'pr109narrow' => 'narrow',
          _ => 'props',
        },
      );
    }
    if (_probe == 'issue70') {
      return const Issue70TabBarBackgroundTestPage();
    }
    if (_probe == 'issue60') {
      return const Issue60TabBarLabelsAfterPopTestPage();
    }
    if (_probe == 'issue68') {
      return const BottomNavIndexedTestPage();
    }
    if (_probe == 'overlap') {
      return const TabBarOverlapVariantsTestPage();
    }
    if (_probe == 'pr115') return const Pr115TabBarBadgeSyncPage();
    if (_probe == 'pr116') return const Pr116SearchBarWidthPage();
    if (_probe == 'pr117') return const Pr117IconDefaultColorPage();
    if (_probe == 'pr118') {
      return Pr118ThemeFollowPage(openAlert: _scenario == 'alert');
    }
    if (_probe == 'sheetdismiss') return const SheetMenusDismissTestPage();
    if (_probe == 'pr111') {
      return const Pr111RuntimeThemeTestPage();
    }
    if (_probe == 'datepicker') {
      return const DatePickerDemoPage(
        section: bool.hasEnvironment('SCENARIO') ? _scenario : null,
        autoCycle: _auto,
      );
    }
    if (_probe == 'alert') {
      return AlertDemoPage(autoScenario: _scenario);
    }
    if (_probe == 'tabbar') {
      return const TabBarDemoPage(autoCycle: _auto);
    }
    if (_probe == 'stepper') {
      return const StepperDemoPage(autoCycle: true);
    }
    if (_probe == 'sheet') {
      const bg = String.fromEnvironment('BG');
      const avatars = String.fromEnvironment('AVATARS');
      const middle = String.fromEnvironment('MIDDLE');
      const rows = String.fromEnvironment('ROWS');
      const single = bool.fromEnvironment('SINGLE');
      const small = String.fromEnvironment('SMALL');
      const start = String.fromEnvironment('START');
      return NativeSheetDemoPage(
        autoLaunch: true,
        singlePage: single,
        people: rows.isEmpty
            ? const NativeSheetDemoPage().people
            : [
                for (final row in rows.split(';'))
                  if (row.split('|') case [final a, final b, final c])
                    (a, b, c),
              ],
        smallDetent: small.isEmpty
            ? const NativeSheetDemoPage().smallDetent
            : CNSheetDetent.height(double.parse(small)),
        startSmall: start == 'small',
        middleDetent: middle.isEmpty
            ? CNSheetDetent.medium
            : CNSheetDetent.height(double.parse(middle)),
        backgroundFile: bg.isEmpty ? null : bg,
        avatarFiles: avatars.isEmpty ? const [] : avatars.split(','),
      );
    }
    if (_probe == 'popupbutton') {
      return PopUpButtonDemoPage(
        autoCycle: _auto,
        initialScrollOffset: double.parse(
          const String.fromEnvironment('SCROLL', defaultValue: '0'),
        ),
      );
    }
    if (_probe == 'gauge') {
      return GaugeDemoPage(
        autoCycle: _auto,
        initialScrollOffset: double.parse(
          const String.fromEnvironment('SCROLL', defaultValue: '0'),
        ),
      );
    }
    if (_probe == 'pagecontrol') {
      return const PageControlDemoPage(autoCycle: true);
    }
    if (_probe == 'controls') {
      return const _Controls();
    }
    if (_probe == 'colorwell') {
      return ColorWellDemoPage(
        autoCycle: _scenario != 'sheet' && _scenario != 'still',
        openPicker: _scenario == 'sheet',
      );
    }
    return Pr67IconSupersampleTestPage(
      initialIcon: _icon,
      initialSize: double.tryParse(_size),
    );
  }
}

/// Plays the tab bar and icon screens one after another, each stepping
/// through its own cases, so one release build and one screen recording on a
/// device cover them all.
class _Tour extends StatefulWidget {
  const _Tour();

  @override
  State<_Tour> createState() => _TourState();
}

class _TourState extends State<_Tour> {
  static final List<(Duration, Widget Function())> _stops =
      <(Duration, Widget Function())>[
        (
          const Duration(seconds: 13),
          () => const Pr97And98TabBarMountTestPage(autoCycle: true),
        ),
        (
          const Duration(seconds: 13),
          () => const Issue105TabBarDotBadgeTestPage(autoCycle: true),
        ),
        (
          const Duration(seconds: 11),
          () => const Pr82TabBarFontFirstBuildTestPage(autoCycle: true),
        ),
        (
          const Duration(seconds: 13),
          () => const Issue103TabBarItemsChangeTestPage(autoCycle: true),
        ),
        (
          const Duration(seconds: 21),
          () => const Pr100TabBarFontRuntimeTestPage(autoCycle: true),
        ),
        (
          const Duration(seconds: 6),
          () => const Pr96And99IconTapPlaceholderTestPage(),
        ),
      ];

  int _stop = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    _timer = Timer(_stops[_stop].$1, () {
      if (!mounted || _stop == _stops.length - 1) return;
      setState(() => _stop++);
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(key: ValueKey<int>(_stop), child: _stops[_stop].$2());
  }
}

/// CNStepper, CNColorWell and CNPageControl together, as they might sit in a
/// settings screen, changing on a timer.
class _Controls extends StatefulWidget {
  const _Controls();

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  static const List<Color> _colors = <Color>[
    CupertinoColors.systemIndigo,
    CupertinoColors.systemPink,
    CupertinoColors.systemTeal,
    CupertinoColors.systemOrange,
  ];

  double _size = 14;
  int _color = 0;
  int _page = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // SCENARIO=still leaves the values to taps.
    if (_scenario == 'still') return;
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      setState(() {
        _size = _size >= 20 ? 12 : _size + 1;
        _color = (_color + 1) % _colors.length;
        _page = (_page + 1) % 4;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _colors[_color];
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Controls')),
      child: SafeArea(
        child: CupertinoListSection.insetGrouped(
          header: const Text('Appearance'),
          footer: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: CNPageControl(
              numberOfPages: 4,
              currentPage: _page,
              currentPageIndicatorColor: color,
              semanticLabel: 'Theme',
              onChanged: (p) => setState(() => _page = p),
            ),
          ),
          children: [
            CupertinoListTile(
              title: const Text('Text Size'),
              additionalInfo: Text('${_size.toInt()} pt'),
              trailing: CNStepper(
                value: _size,
                min: 10,
                max: 24,
                semanticLabel: 'Text size',
                onChanged: (v) => setState(() => _size = v),
              ),
            ),
            CupertinoListTile(
              title: const Text('Accent Color'),
              trailing: CNColorWell(
                color: color,
                title: 'Accent Color',
                semanticLabel: 'Accent color',
                onChanged: (_) {},
              ),
            ),
            CupertinoListTile(
              title: Text(
                'The quick brown fox',
                style: TextStyle(fontSize: _size, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
