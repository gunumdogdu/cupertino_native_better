import Flutter
import UIKit

public class CupertinoNativePlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "cupertino_native", binaryMessenger: registrar.messenger())
    let instance = CupertinoNativePlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)

    // Initialize transition observer early to setup edge gesture detection
    if #available(iOS 13.0, *) {
      _ = CNTransitionObserver.shared
    }

    // Setup the native tab bar (iOS 26: search + minimize + accessory + native lists)
    CNNativeTabBarManager.shared.setup(messenger: registrar.messenger())
    CNNativeSheetManager.shared.setup(messenger: registrar.messenger())

    // Setup the action sheet presenter (UIAlertController, no platform view)
    CNActionSheetManager.shared.setup(messenger: registrar.messenger())

    // Register platform view factories
    let sliderFactory = CupertinoSliderViewFactory(messenger: registrar.messenger())
    registrar.register(sliderFactory, withId: "CupertinoNativeSlider")

    let switchFactory = CupertinoSwitchViewFactory(messenger: registrar.messenger())
    registrar.register(switchFactory, withId: "CupertinoNativeSwitch")

    let datePickerFactory = CupertinoDatePickerViewFactory(messenger: registrar.messenger())
    registrar.register(datePickerFactory, withId: "CupertinoNativeDatePicker")
    let stepperFactory = CupertinoStepperViewFactory(messenger: registrar.messenger())
    registrar.register(stepperFactory, withId: "CupertinoNativeStepper")

    let colorWellFactory = CupertinoColorWellViewFactory(messenger: registrar.messenger())
    registrar.register(colorWellFactory, withId: "CupertinoNativeColorWell")

    let progressFactory = CupertinoProgressIndicatorViewFactory(messenger: registrar.messenger())
    registrar.register(progressFactory, withId: "CupertinoNativeProgressIndicator")

    let popUpButtonFactory = CupertinoPopUpButtonViewFactory(messenger: registrar.messenger())
    registrar.register(popUpButtonFactory, withId: "CupertinoNativePopUpButton")

    let gaugeFactory = CupertinoGaugeViewFactory(messenger: registrar.messenger())
    registrar.register(gaugeFactory, withId: "CupertinoNativeGauge")

    // Page control (iOS only: macOS has no native one, it is drawn in Flutter)
    let pageControlFactory = CupertinoPageControlViewFactory(messenger: registrar.messenger())
    registrar.register(pageControlFactory, withId: "CupertinoNativePageControl")

    // Segmented control
    let segmentedFactory = CupertinoSegmentedControlViewFactory(messenger: registrar.messenger())
    registrar.register(segmentedFactory, withId: "CupertinoNativeSegmentedControl")

    let iconFactory = CupertinoIconViewFactory(messenger: registrar.messenger())
    registrar.register(iconFactory, withId: "CupertinoNativeIcon")

    let tabBarFactory = CupertinoTabBarViewFactory(messenger: registrar.messenger())
    registrar.register(tabBarFactory, withId: "CupertinoNativeTabBar")

    let popupMenuFactory = CupertinoPopupMenuButtonViewFactory(messenger: registrar.messenger())
    registrar.register(popupMenuFactory, withId: "CupertinoNativePopupMenuButton")

    let buttonFactory = CupertinoButtonViewFactory(messenger: registrar.messenger())
    registrar.register(buttonFactory, withId: "CupertinoNativeButton")
    
    let glassButtonGroupFactory = CupertinoGlassButtonGroupFactory(messenger: registrar.messenger())
    registrar.register(glassButtonGroupFactory, withId: "CupertinoNativeGlassButtonGroup")
    
    let liquidGlassContainerFactory = LiquidGlassContainerFactory(messenger: registrar.messenger())
    registrar.register(liquidGlassContainerFactory, withId: "CupertinoNativeLiquidGlassContainer")

    // Search bar
    let searchBarFactory = CupertinoSearchBarFactory(messenger: registrar.messenger())
    registrar.register(searchBarFactory, withId: "CNSearchBar")

    // Floating island (Dynamic Island style)
    let floatingIslandFactory = FloatingIslandFactory(messenger: registrar.messenger())
    registrar.register(floatingIslandFactory, withId: "CNFloatingIsland")

    // Search scaffold (UITabBarController with UISearchController for iOS 26+ liquid glass)
    // Factory is available on all iOS, runtime check happens inside
    let searchScaffoldFactory = CNSearchScaffoldViewFactory(messenger: registrar.messenger())
    registrar.register(searchScaffoldFactory, withId: "CNSearchScaffold")

    // Setup the alert presenter (UIAlertController, no platform view)
    CNAlertManager.shared.setup(messenger: registrar.messenger())

    // Setup the context menu presenter (UIMenu from a point, no platform view)
    CNContextMenuManager.shared.setup(messenger: registrar.messenger())
    // CNContextMenu(showsPreview: true): a context menu interaction over the
    // child, which lifts its preview (#138)
    registrar.register(CNContextMenuPreviewViewFactory(messenger: registrar.messenger()),
                       withId: "CNContextMenuPreview")

    // Setup the popover presenter (UIKit popover with SwiftUI content)
    CNPopoverManager.shared.setup(messenger: registrar.messenger())

    // Setup the foldable observer (hinge, vertical bar, reserved regions)
    CNFoldableManager.shared.setup(messenger: registrar.messenger())

    // App-wide accessibility settings Flutter doesn't expose (#176)
    CNAccessibilityManager.shared.setup(messenger: registrar.messenger())

    // CNToolbar: a UIToolbar where the widget is laid out (iOS 26+)
    let toolbarFactory = CNToolbarViewFactory(messenger: registrar.messenger())
    registrar.register(toolbarFactory, withId: "CNToolbar")

    // Register the vertical tab rail platform view
    let tabRailFactory = CNTabRailViewFactory(messenger: registrar.messenger())
    registrar.register(tabRailFactory, withId: "CNTabRail")

    // The system scroll edge effect over Flutter content (#150, iOS 26+)
    registrar.register(CNScrollEdgeEffectFactory(messenger: registrar.messenger()), withId: "CNScrollEdgeEffect")

    // The empty view CNSliceBridge places before a native view (#205)
    registrar.register(CNSliceSentinelFactory(), withId: "CNSliceSentinel")
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getPlatformVersion":
      result("iOS " + UIDevice.current.systemVersion)
    case "getMajorOSVersion":
      let version = ProcessInfo.processInfo.operatingSystemVersion
      result(Int(version.majorVersion))
    case "beginTransition":
      // Flutter is starting a navigation transition - disable glass effects temporarily
      if #available(iOS 13.0, *) {
        CNTransitionObserver.shared.beginTransition()
      }
      result(nil)
    case "endTransition":
      // Flutter navigation transition ended - re-enable glass effects
      if #available(iOS 13.0, *) {
        CNTransitionObserver.shared.endTransition()
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
 
