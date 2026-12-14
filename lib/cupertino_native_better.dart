/// Native iOS 26+ Liquid Glass widgets for Flutter.
///
/// This library provides native Cupertino widgets that leverage Apple's
/// Liquid Glass design language introduced in iOS 26. All widgets automatically
/// fall back to standard Cupertino or Material widgets on older platforms.
///
/// ## Getting Started
///
/// Just import and use! No initialization required:
///
/// ```dart
/// import 'package:cupertino_native_better/cupertino_native_better.dart';
///
/// void main() {
///   runApp(MyApp());
/// }
/// ```
///
/// PlatformVersion now auto-initializes on first access.
///
/// ## Available Widgets
///
/// - [CNButton] - Native push button with Liquid Glass effects
/// - [CNIcon] - Platform-rendered SF Symbols and custom icons
/// - [CNTabBar] - Native tab bar with split mode support
/// - [CNSlider] - Native slider with controller support
/// - [CNSwitch] - Native toggle switch
/// - [CNDatePicker] - Native date and time picker (compact, inline, wheels)
/// - [CNStepper] - Native − / + stepper
/// - [CNColorWell] - Native colour well that opens the system colour picker
/// - [CNPageControl] - Native page dots that can drive a PageView
/// - [CNPopupMenuButton] - Native popup menu
/// - [CNContextMenu] - Native context menu on secondary click (macOS) or long press (iOS)
/// - [CNSegmentedControl] - Native segmented control
/// - [CNGlassButtonGroup] - Grouped buttons with unified glass effects
/// - [CNSearchBar] - Expandable search bar with animations
/// - [CNProgressIndicator] - Native progress bar or spinner
/// - [CNPopUpButton] - Native pop-up button that picks one value from a menu
/// - [CNGauge] - Native gauge (level indicator on macOS): capacity, rating, circular
/// - [CNToast] - Toast notifications with glass effects
/// - [CNAlert] - Native alert dialog with actions and text fields
/// - [CNActionSheet] - Native action sheet (a menu or an alert sheet on macOS)
/// - [CNPopover] - Native popover anchored to a widget, with native content
/// - [CNTabRail] - Vertical tab bar (rail or sidebar) for the side of the screen
/// - [CNTabScaffold] - Tab layout that moves the tabs to the side on iPhone Duo
/// - [CNToolbar] - Native toolbar: the window toolbar on macOS, a bottom toolbar on iOS
/// - [CNSidebar] - Native macOS sidebar list (sections, symbols, badges)
/// - [CNFoldable] - iPhone Duo hinge, vertical bar and fold regions
/// - [LiquidGlassContainer] - Apply glass effects to any widget
///
/// ## Platform Support
///
/// | Feature | iOS 26+ | iOS < 26 | macOS 26+ | macOS < 26 | Other |
/// |---------|---------|----------|-----------|------------|-------|
/// | Liquid Glass | Native | Cupertino fallback | Native | Cupertino fallback | Material fallback |
/// | SF Symbols | Native | Native | Native | Native | Flutter Icon |
///
/// ## Key Features
///
/// - **Reliable Version Detection**: Uses `Platform.operatingSystemVersion`
///   parsing instead of platform channels, fixing release build issues.
/// - **Comprehensive Fallbacks**: Every widget gracefully degrades on older OS versions.
/// - **Multiple Icon Types**: SF Symbols, custom IconData, and image assets.
/// - **Dark Mode Support**: Automatic theme synchronization.
/// - **Glass Effect Unioning**: Multiple buttons can share unified glass effects.
library;

// Platform interface
export 'cupertino_native_platform_interface.dart';
export 'cupertino_native_method_channel.dart';

// Components
export 'components/button.dart';
export 'components/icon.dart';
export 'components/slider.dart';
export 'components/switch.dart';
export 'components/date_picker.dart';
export 'components/stepper.dart';
export 'components/color_well.dart';
export 'components/page_control.dart';
export 'components/tab_bar.dart';
export 'components/tab_rail.dart';
export 'components/tab_scaffold.dart';
export 'components/sidebar.dart';
export 'components/foldable.dart';
export 'components/accessibility.dart';
export 'components/native_tab_bar.dart';
export 'components/native_sheet.dart';
export 'components/action_sheet.dart';
export 'components/popover.dart';
export 'components/bottom_sheet.dart' show CNBottomSheet, CNSheetGeometryProbe;
export 'components/popup_menu_button.dart';
export 'components/popup_gesture.dart';
export 'components/context_menu.dart' show CNContextMenu, CNContextMenuState;
export 'components/segmented_control.dart';
export 'components/glass_button_group.dart';
export 'components/liquid_glass_container.dart';
export 'components/search_bar.dart';
export 'components/search_bar_form_field.dart';
export 'components/progress_indicator.dart';
export 'components/pop_up_button.dart';
export 'components/gauge.dart';
export 'components/toast.dart';
export 'components/floating_island.dart';
export 'components/search_scaffold.dart';
export 'components/scroll_edge_effect.dart';
export 'components/toolbar.dart'
    hide debugResolveToolbarItemIds, debugResetCNToolbarWindow;
export 'components/alert.dart';
export 'components/experimental/glass_card.dart';

// Styles
export 'style/button_style.dart';
export 'style/button_data.dart';
export 'style/sf_symbol.dart';
export 'style/symbol_effect.dart';
export 'style/native_list.dart';
export 'style/image_placement.dart';
export 'style/icon_fit.dart';
export 'style/dialog_text_style.dart';
export 'style/control_size.dart';
export 'style/glass_effect.dart';
export 'style/spotlight_mode.dart';
export 'style/tab_bar_search_item.dart';

// Utilities
export 'utils/platform_view_guard.dart';
export 'utils/version_detector.dart';
export 'utils/theme_helper.dart';
export 'utils/transition_observer.dart';

import 'cupertino_native_platform_interface.dart';

/// Top-level facade for simple plugin interactions.
///
/// Use this class for low-level platform interactions. Most users should
/// use the widget components directly instead.
class CupertinoNativeBetter {
  /// Returns the platform version string from the native implementation.
  ///
  /// This is primarily useful for debugging. For version checks, use
  /// [PlatformVersion] instead.
  Future<String?> getPlatformVersion() {
    return CupertinoNativePlatform.instance.getPlatformVersion();
  }
}
