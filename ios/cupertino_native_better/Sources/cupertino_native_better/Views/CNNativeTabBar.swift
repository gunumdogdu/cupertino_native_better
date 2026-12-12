import Combine
import Flutter
import SwiftUI
import UIKit

/// Configurable native iOS 26 tab bar with minimize-on-scroll + bottom
/// accessory, driven by data sent from Dart over `cn_native_tab_bar`.
///
/// State lives in an observable `CNMinTabStore` so Dart can mutate tabs, list
/// items, badges, selection, tint, theme, behavior, and search AFTER enable().
final class CNNativeTabBarManager: NSObject {

    static let shared = CNNativeTabBarManager()

    private var channel: FlutterMethodChannel?
    private weak var hostController: UIViewController?
    private var store: CNMinTabStore?
    // Held strong while presented as root so the previous (Flutter) root VC
    // stays alive to be restored on dismiss.
    private var previousRoot: UIViewController?
    private var presentedAsRoot = false
    // The Flutter VC while it lives in the tabs (root mode).
    private var flutterContent: CNFlutterTabContent?
    // The view UIKit fills behind iPhone Duo's vertical tab bar, and whether
    // this manager made it transparent (#244).
    private weak var verticalBarPocket: UIView?
    private var pocketCleared = false
    private var pocketObservers: [AnyCancellable] = []
    private var reduceTransparencyObserver: NSObjectProtocol?

    func setup(messenger: FlutterBinaryMessenger) {
        let ch = FlutterMethodChannel(name: "cn_native_tab_bar", binaryMessenger: messenger)
        channel = ch
        ch.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result: result)
        }
    }

    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        switch call.method {
        case "enable":
            guard #available(iOS 26.0, *) else {
                result(FlutterError(code: "unsupported", message: "Requires iOS 26+", details: nil))
                return
            }
            guard let args else {
                result(FlutterError(code: "invalid_args", message: "Expected a map", details: nil))
                return
            }
            present(config: CNMinTabConfig(args: args))
            result(nil)

        case "disable":
            dismiss(notify: false)
            result(nil)

        // ── Mutators (apply after enable) ─────────────────────────────────
        case "setSelectedIndex":
            if let i = args?["index"] as? Int { store?.setSelection(i) }
            result(nil)

        case "setItems":
            if let ti = args?["tabIndex"] as? Int,
               let itemsData = args?["items"] as? [[String: Any]] {
                store?.setItems(tabIndex: ti, items: CNMinTabConfig.parseItems(itemsData))
            }
            result(nil)

        case "setBadgeCounts":
            if let badges = args?["badgeCounts"] as? [Any?] {
                store?.setBadges(badges.map { $0 as? Int })
            }
            result(nil)

        case "setStyle":
            if let argb = args?["tint"] as? Int { store?.tint = ImageUtils.colorFromARGB(argb) }
            result(nil)

        case "setBottomAccessory":
            if let acc = args?["bottomAccessory"] as? [String: Any] {
                store?.accessory = CNMinTabConfig.Accessory(
                    text: acc["text"] as? String ?? "",
                    symbol: acc["sfSymbol"] as? String,
                    weight: acc["sfSymbolWeight"] as? String)
            } else {
                store?.accessory = nil  // hide
            }
            result(nil)

        case "setBrightness":
            if let isDark = args?["isDark"] as? Bool {
                hostController?.overrideUserInterfaceStyle = isDark ? .dark : .light
            }
            result(nil)

        case "setHidden":
            store?.setBarHidden(args?["hidden"] as? Bool ?? false,
                                animated: args?["animated"] as? Bool ?? true)
            result(nil)

        case "setMinimizeBehavior":
            if let b = args?["behavior"] as? String { store?.minimizeBehavior = b }
            result(nil)

        case "setSearchText":
            if let t = args?["text"] as? String { store?.query = t }
            result(nil)

        case "activateSearch":
            store?.activateSearch()
            result(nil)

        case "deactivateSearch":
            store?.query = ""
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    @available(iOS 26.0, *)
    private func present(config: CNMinTabConfig) {
        // Clean up any prior presentation (e.g. after a Flutter hot restart, or
        // a rapid disable()/enable()) so we never stack or lose the saved root.
        if hostController != nil || presentedAsRoot {
            teardown(animated: false, notify: false)
        }
        let store = CNMinTabStore(config: config)
        // SwiftUI's TabView doesn't expose an unselected-item color, so drive it
        // via the UITabBar appearance proxy (applied before the bar is created).
        // Only unselectedItemTintColor is set, to preserve the Liquid Glass look.
        applyUnselectedAppearance(config.unselectedTint)
        // In root mode the Flutter VC is detached from the window, so a tab with
        // no native list can host the app's real Flutter content. In modal mode
        // the Flutter VC stays the root, so those tabs show a placeholder.
        let flutterContent = config.asRoot
            ? findFlutterVC(keyWindow()?.rootViewController).map(CNFlutterTabContent.init)
            : nil
        let view = CNMinimizingTabView(
            store: store,
            flutterContent: flutterContent,
            onEvent: { [weak self] name, payload in
                self?.channel?.invokeMethod(name, arguments: payload)
            },
            onClose: { [weak self] in self?.dismiss(notify: true) }
        )
        let host = CNTabHostingController(rootView: view)
        host.overrideUserInterfaceStyle = config.isDark ? .dark : .light

        if config.asRoot {
            // Replace the app's root with the tab bar (primary navigation).
            guard let window = keyWindow() else {
                NSLog("❌ CNNativeTabBarManager: no window for root presentation")
                channel?.invokeMethod("onDismissed", arguments: nil)
                return
            }
            self.store = store
            self.hostController = host
            self.flutterContent = flutterContent
            self.previousRoot = window.rootViewController  // strong: keep it alive
            self.presentedAsRoot = true
            observeVerticalBarPocket(store)
            UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
                window.rootViewController = host
            }
        } else {
            // Present over the app as a fullscreen modal.
            guard let presenter = topPresenter() else {
                NSLog("❌ CNNativeTabBarManager: no presenter found")
                channel?.invokeMethod("onDismissed", arguments: nil)
                return
            }
            self.store = store
            // Over, not instead of, the Flutter view: `.fullScreen` takes the
            // presenter's view out of the window, Flutter then draws no
            // frames, and a route popped in code never finishes its exit
            // animation, so the page's dispose (and its disable()) never
            // runs and the bar stays on screen. The bar is opaque, so the
            // two look the same.
            host.modalPresentationStyle = .overFullScreen
            host.modalPresentationCapturesStatusBarAppearance = true
            // The Flutter page stays in the window under the bar: keep
            // VoiceOver on the bar (#88).
            host.view.accessibilityViewIsModal = true
            self.hostController = host
            presenter.present(host, animated: true)
        }
    }

    private func applyUnselectedAppearance(_ color: UIColor?) {
        if #available(iOS 10.0, *) { UITabBar.appearance().unselectedItemTintColor = color }
    }

    private func dismiss(notify: Bool) { teardown(animated: true, notify: notify) }

    private func teardown(animated: Bool, notify: Bool) {
        if presentedAsRoot, let window = keyWindow(), let previous = previousRoot {
            // The Flutter VC may currently be embedded inside a tab; detach it
            // before restoring it as the window root. Tell it it disappeared
            // first, so the window's appearance calls are balanced.
            flutterContent?.disappear()
            previous.willMove(toParent: nil)
            previous.view.removeFromSuperview()
            previous.removeFromParent()
            if animated {
                UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
                    window.rootViewController = previous
                }
            } else {
                window.rootViewController = previous
            }
        } else {
            hostController?.dismiss(animated: animated)
        }
        applyUnselectedAppearance(nil)  // reset the global appearance proxy
        stopObservingVerticalBarPocket()
        hostController = nil
        store = nil
        flutterContent = nil
        previousRoot = nil
        presentedAsRoot = false
        if notify { channel?.invokeMethod("onDismissed", arguments: nil) }
    }

    // MARK: - Vertical bar column under Reduce Transparency (#244)

    /// With Reduce Transparency on, iPhone Duo's vertical tab bar gets a
    /// private backing view (`VerticalBarPocketView`) the height of the
    /// screen. UIKit creates it the first time the bar is hidden and shown
    /// again, and fills it with the background colour of the content's
    /// scroll view. From the second time on it fills it with a fixed colour
    /// instead: white, or black in dark mode. In a native app with a white
    /// list that looks right by chance. Over Flutter content the scroll view
    /// is Flutter's scroll-to-top helper, whose background is white, and
    /// UIKit doesn't read it again after the first show, so the column was a
    /// white band over any app colour. The same happens with UIKit's own
    /// `setTabBarHidden`.
    ///
    /// While a Flutter tab is showing, the view is kept transparent, so the
    /// column shows the app's own background. That's how it looks at launch,
    /// before UIKit has created the view. UIKit shows and hides the view with
    /// `isHidden` and never changes its alpha, so the alpha set here stays.
    /// Native list tabs keep it as UIKit draws it.
    private func observeVerticalBarPocket(_ store: CNMinTabStore) {
        pocketObservers = [
            // `@Published` sends the new value before it's stored.
            store.$selection.sink { [weak self] index in
                self?.syncVerticalBarPocket(selection: index)
            },
        ]
        reduceTransparencyObserver = NotificationCenter.default.addObserver(
            forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
            object: nil, queue: .main
        ) { [weak self] _ in self?.syncVerticalBarPocket() }
    }

    private func stopObservingVerticalBarPocket() {
        if pocketCleared { verticalBarPocket?.alpha = 1 }
        pocketCleared = false
        verticalBarPocket = nil
        pocketObservers = []
        if let observer = reduceTransparencyObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        reduceTransparencyObserver = nil
    }

    /// Makes the vertical bar's backing view transparent while a Flutter tab
    /// shows with Reduce Transparency on, and gives it back to UIKit
    /// otherwise. UIKit creates and shows the view while SwiftUI lays out
    /// the tab bar, inside the root hosting view's layout pass, so
    /// `CNTabHostingController` calls this right after that pass, before
    /// the frame is drawn.
    func syncVerticalBarPocket(selection: Int? = nil) {
        let clear = presentedAsRoot
            && UIAccessibility.isReduceTransparencyEnabled
            && flutterTabSelected(selection)
        guard clear else {
            if pocketCleared { verticalBarPocket?.alpha = 1 }
            pocketCleared = false
            return
        }
        if verticalBarPocket?.window == nil, let root = hostController?.view, root.window != nil {
            verticalBarPocket = Self.findVerticalBarPocket(
                in: root, skipping: flutterContent?.viewController.view)
        }
        guard let pocket = verticalBarPocket else { return }
        if pocket.alpha != 0 { pocket.alpha = 0 }
        pocketCleared = true
    }

    /// Whether the selected tab (or `index`) shows the Flutter content: not
    /// the search tab, and no native list (see `regularContent`).
    private func flutterTabSelected(_ index: Int?) -> Bool {
        guard flutterContent != nil, let store else { return false }
        let i = index ?? store.selection
        guard store.tabs.indices.contains(i) else { return false }
        let tab = store.tabs[i]
        return !tab.isSearch && (tab.listItems?.isEmpty ?? true)
    }

    /// UIKit's class is private, so it's found by name. Flutter's own views
    /// are skipped.
    private static func findVerticalBarPocket(in view: UIView, skipping skipped: UIView?) -> UIView? {
        for subview in view.subviews where subview !== skipped {
            if NSStringFromClass(type(of: subview)).hasSuffix("VerticalBarPocketView") {
                return subview
            }
            if let found = findVerticalBarPocket(in: subview, skipping: skipped) {
                return found
            }
        }
        return nil
    }

    private func findFlutterVC(_ vc: UIViewController?) -> UIViewController? {
        guard let vc else { return nil }
        if vc is FlutterViewController { return vc }
        for child in vc.children {
            if let found = findFlutterVC(child) { return found }
        }
        return nil
    }

    private func keyWindow() -> UIWindow? {
        let scenes = UIApplication.shared.connectedScenes
        let windowScene = (scenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene)
            ?? (scenes.first as? UIWindowScene)
        return windowScene?.windows.first(where: { $0.isKeyWindow }) ?? windowScene?.windows.first
    }

    private func topPresenter() -> UIViewController? {
        guard var vc = keyWindow()?.rootViewController else { return nil }
        while let presented = vc.presentedViewController { vc = presented }
        return vc
    }
}

// MARK: - Observable store (plain data; mutated by channel methods)

final class CNMinTabStore: ObservableObject {
    @Published var tabs: [CNMinTabConfig.Tab]
    @Published var tint: UIColor?
    @Published var minimizeBehavior: String
    @Published var selection: Int
    @Published var query: String = ""
    @Published var accessory: CNMinTabConfig.Accessory?
    /// `setHidden`: the bar steps aside for a full-screen Flutter page.
    @Published var barHidden = false
    let nativeSearchFilter: Bool
    /// Sidebar on wide screens (`.sidebarAdaptable`); fixed at enable time,
    /// since switching the TabView style rebuilds it.
    let sidebar: Bool
    /// False for a root-mode app whose tab bar is the whole app.
    let showCloseButton: Bool

    init(config: CNMinTabConfig) {
        tabs = config.tabs
        tint = config.tint
        minimizeBehavior = config.minimizeBehavior
        // Clamp out-of-range selection to a valid tab.
        selection = min(max(config.selectedIndex, 0), max(config.tabs.count - 1, 0))
        accessory = config.accessory
        nativeSearchFilter = config.nativeSearchFilter
        sidebar = config.sidebar
        showCloseButton = config.showCloseButton
    }

    func setSelection(_ index: Int) {
        guard index >= 0, index < tabs.count else { return }
        selection = index
    }

    func setItems(tabIndex: Int, items: [CNMinTabConfig.ListItem]) {
        guard tabIndex >= 0, tabIndex < tabs.count else { return }
        tabs[tabIndex].listItems = items
    }

    func setBadges(_ badges: [Int?]) {
        var updated = tabs
        for (i, badge) in badges.enumerated() where i < updated.count {
            updated[i].badge = badge
        }
        tabs = updated
    }

    func activateSearch() {
        if let idx = tabs.firstIndex(where: { $0.isSearch }) { selection = idx }
    }

    func setBarHidden(_ hidden: Bool, animated: Bool) {
        guard barHidden != hidden else { return }
        var transaction = Transaction(animation: animated ? .default : nil)
        transaction.disablesAnimations = !animated
        withTransaction(transaction) { barHidden = hidden }
    }
}

// MARK: - Config (parsing helpers; plain data)

struct CNMinTabConfig {
    struct Tab {
        let title: String
        let symbol: String?
        let activeSymbol: String?
        let isSearch: Bool
        let isProminent: Bool
        var badge: Int?
        var listItems: [ListItem]?
        /// `CNSymbol.weight` of the symbol and of the selected symbol.
        var weight: String? = nil
        var activeWeight: String? = nil
    }
    struct ListItem {
        let title: String
        let subtitle: String?
        let symbol: String?
        let chevron: Bool
        var weight: String? = nil
    }
    struct Accessory {
        let text: String
        let symbol: String?
        var weight: String? = nil
    }

    let tabs: [Tab]
    let minimizeBehavior: String
    let accessory: Accessory?
    let tint: UIColor?
    let unselectedTint: UIColor?
    let isDark: Bool
    let selectedIndex: Int
    let asRoot: Bool
    let nativeSearchFilter: Bool
    let sidebar: Bool
    let showCloseButton: Bool

    init(args: [String: Any]) {
        let tabsData = args["tabs"] as? [[String: Any]] ?? []
        tabs = tabsData.map { d in
            let items = (d["nativeList"] as? [String: Any]).flatMap { $0["items"] as? [[String: Any]] }
            return Tab(
                title: d["title"] as? String ?? "",
                symbol: d["sfSymbol"] as? String,
                activeSymbol: d["activeSfSymbol"] as? String,
                isSearch: d["isSearch"] as? Bool ?? false,
                isProminent: d["isProminent"] as? Bool ?? false,
                badge: d["badgeCount"] as? Int,
                listItems: items.map { CNMinTabConfig.parseItems($0) },
                weight: d["sfSymbolWeight"] as? String,
                activeWeight: d["activeSfSymbolWeight"] as? String
            )
        }
        minimizeBehavior = args["minimizeBehavior"] as? String ?? "onScrollDown"
        if let acc = args["bottomAccessory"] as? [String: Any] {
            accessory = Accessory(
                text: acc["text"] as? String ?? "", symbol: acc["sfSymbol"] as? String,
                weight: acc["sfSymbolWeight"] as? String)
        } else {
            accessory = nil
        }
        if let argb = args["tint"] as? Int { tint = ImageUtils.colorFromARGB(argb) } else { tint = nil }
        if let argb = args["unselectedTint"] as? Int { unselectedTint = ImageUtils.colorFromARGB(argb) } else { unselectedTint = nil }
        isDark = args["isDark"] as? Bool ?? false
        selectedIndex = args["selectedIndex"] as? Int ?? 0
        asRoot = args["asRoot"] as? Bool ?? false
        nativeSearchFilter = args["nativeSearchFilter"] as? Bool ?? true
        sidebar = args["sidebar"] as? Bool ?? false
        showCloseButton = args["showCloseButton"] as? Bool ?? true
    }

    static func parseItems(_ data: [[String: Any]]) -> [ListItem] {
        data.map { i in
            ListItem(
                title: i["title"] as? String ?? "",
                subtitle: i["subtitle"] as? String,
                symbol: i["leadingSfSymbol"] as? String,
                chevron: i["showChevron"] as? Bool ?? false,
                weight: i["leadingSfSymbolWeight"] as? String
            )
        }
    }
}

// MARK: - SwiftUI view

/// The tab bar's hosting controller. UIKit shows and hides the vertical
/// bar's backing view while SwiftUI lays out the tab bar, in this view's
/// layout pass; checking right after it clears a view UIKit has just
/// created before it's drawn (#244).
@available(iOS 26.0, *)
final class CNTabHostingController: UIHostingController<CNMinimizingTabView> {
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        CNNativeTabBarManager.shared.syncVerticalBarPocket()
    }
}

@available(iOS 26.0, *)
struct CNMinimizingTabView: View {
    @ObservedObject var store: CNMinTabStore
    /// The app's Flutter VC, embedded in tabs that have no native list
    /// (root mode only; nil in modal mode).
    let flutterContent: CNFlutterTabContent?
    let onEvent: (String, [String: Any]?) -> Void
    let onClose: () -> Void

    private var behavior: TabBarMinimizeBehavior {
        switch store.minimizeBehavior {
        case "never": return .never
        case "onScrollUp": return .onScrollUp
        case "automatic": return .automatic
        default: return .onScrollDown
        }
    }

    var body: some View {
        // Apply the accessory modifier ALWAYS so the view-tree structure is
        // stable; only the CONTENT toggles. Conditionally adding/removing the
        // modifier (the `if let … else base` form) changes the structure, which
        // rebuilds the TabView and resets its selection to tab 0 — the glitch
        // seen when entering/leaving the tab that hides its accessory.
        //
        // iOS 26.1 draws an empty accessory pill for `EmptyView()`; only
        // `isEnabled: false` hides it (#93). That API first ships in the iOS
        // 26.2 SDK (SwiftUI 7.2.5, Xcode 26.2), though it runs on iOS 26.1.
        // A compiler check can't tell: Xcode 26.1 has Swift 6.2.1 and no such
        // API, Xcode 26.2 and 26.3 report Swift 6.2 (#119).
#if canImport(SwiftUI, _version: 7.2.5)
        if #available(iOS 26.1, *) {
            base.tabViewBottomAccessory(isEnabled: showsAccessory) {
                accessoryContent
            }
        } else {
            base.tabViewBottomAccessory {
                accessoryContent
            }
        }
#else
        base.tabViewBottomAccessory {
            accessoryContent
        }
#endif
    }

    /// The accessory goes with the bar when `setHidden` hides it.
    private var showsAccessory: Bool { store.accessory != nil && !store.barHidden }

    @ViewBuilder
    private var accessoryContent: some View {
        if showsAccessory, let accessory = store.accessory {
            accessoryView(accessory)
        } else {
            EmptyView()
        }
    }

    /// The search tab morphs into a search field; the prominent one (iOS 27)
    /// is drawn apart from the others. `TabRole.prominent` is in the iOS 27
    /// SDK, which ships SwiftUI 8.
    private func role(of tab: CNMinTabConfig.Tab) -> TabRole? {
        if tab.isSearch { return .search }
#if canImport(SwiftUI, _version: 8.0)
        if tab.isProminent, #available(iOS 27.0, *) { return .prominent }
#endif
        return nil
    }

    private var base: some View {
        TabView(selection: $store.selection) {
            ForEach(store.tabs.indices, id: \.self) { index in
                let tab = store.tabs[index]
                let badgeText: Text? = (tab.badge ?? 0) > 0 ? Text("\(tab.badge!)") : nil
                let selected = store.selection == index
                let symbol = selected ? tab.activeSymbol ?? tab.symbol : tab.symbol
                let systemImage = symbol ?? (tab.isSearch ? "magnifyingglass" : "circle")
                let weight = selected ? tab.activeWeight : tab.weight
                let title = tab.title.isEmpty ? (tab.isSearch ? "Search" : "Tab \(index + 1)") : tab.title
                if CNSymbolWeight.symbolWeight(weight) != nil,
                   let image = CNSymbolWeight.apply(
                       weight,
                       to: UIImage(systemName: systemImage + ".fill") ?? UIImage(systemName: systemImage)) {
                    // `CNSymbol.weight`: the tab bar takes the symbol as an
                    // image drawn at that weight. A system image gets the
                    // tab bar's fill variant; this image is given it here.
                    Tab(value: index, role: role(of: tab)) {
                        tabContent(tab, index: index)
                    } label: {
                        Label { Text(title) } icon: { Image(uiImage: image) }
                    }
                    .badge(badgeText)
                } else {
                    Tab(title, systemImage: systemImage, value: index, role: role(of: tab)) {
                        tabContent(tab, index: index)
                    }
                    .badge(badgeText)
                }
            }
        }
        .modifier(CNTabSidebarModifier(enabled: store.sidebar))
        .tint(store.tint.map { Color($0) })
        .tabBarMinimizeBehavior(behavior)
        .onChange(of: store.selection) { _, newValue in
            onEvent("onTabSelected", ["index": newValue])
        }
        .onChange(of: store.query) { _, newValue in
            onEvent("onSearchChanged", ["query": newValue])
        }
    }

    @ViewBuilder
    private func regularContent(tab: CNMinTabConfig.Tab, index: Int) -> some View {
        if let items = tab.listItems, !items.isEmpty {
            NavigationStack {
                listView(
                    rows: items.enumerated().map { (index: $0.offset, item: $0.element) },
                    tabIndex: index
                )
                .navigationTitle(tab.title)
                .toolbar { closeToolbar() }
            }
        } else if let flutterContent {
            // Host the app's real Flutter content full-bleed (root mode).
            CNFlutterContainer(content: flutterContent)
                .ignoresSafeArea()
        } else {
            NavigationStack {
                ContentUnavailableView(tab.title,
                                       systemImage: tab.symbol ?? "square.dashed",
                                       description: Text("Flutter content needs root mode (asRoot: true)"))
                .navigationTitle(tab.title)
                .toolbar { closeToolbar() }
            }
        }
    }

    @ViewBuilder
    private func searchContent(items: [CNMinTabConfig.ListItem],
                               title: String,
                               tabIndex: Int) -> some View {
        NavigationStack {
            Group {
                // Keep original indices so onListItemTap reports the right item.
                // When nativeSearchFilter is off, show items as-is (the app
                // drives results via onSearchChanged + setItems).
                let applyFilter = store.nativeSearchFilter && !store.query.isEmpty
                let filtered = items.enumerated().filter { entry in
                    !applyFilter
                        || entry.element.title.localizedCaseInsensitiveContains(store.query)
                        || (entry.element.subtitle?.localizedCaseInsensitiveContains(store.query) ?? false)
                }.map { (index: $0.offset, item: $0.element) }
                if items.isEmpty {
                    ContentUnavailableView("Search", systemImage: "magnifyingglass",
                                           description: Text("No searchable items configured"))
                } else if filtered.isEmpty {
                    ContentUnavailableView.search(text: store.query)
                } else {
                    listView(rows: filtered, tabIndex: tabIndex)
                }
            }
            .navigationTitle(title)
            .toolbar { closeToolbar() }
        }
        .searchable(text: $store.query)
    }

    private func listView(rows: [(index: Int, item: CNMinTabConfig.ListItem)],
                          tabIndex: Int) -> some View {
        List {
            ForEach(rows.indices, id: \.self) { i in
                let originalIndex = rows[i].index
                let item = rows[i].item
                if item.chevron {
                    NavigationLink {
                        detail(item)
                    } label: {
                        row(item)
                    }
                    .simultaneousGesture(TapGesture().onEnded {
                        onEvent("onListItemTap", ["tabIndex": tabIndex, "itemIndex": originalIndex])
                    })
                } else {
                    Button {
                        onEvent("onListItemTap", ["tabIndex": tabIndex, "itemIndex": originalIndex])
                    } label: {
                        row(item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
    }

    /// A tab's content: its search page, list or the Flutter view.
    private func tabContent(_ tab: CNMinTabConfig.Tab, index: Int) -> some View {
        Group {
            if tab.isSearch {
                searchContent(items: tab.listItems ?? [],
                              title: tab.title.isEmpty ? "Search" : tab.title,
                              tabIndex: index)
            } else {
                regularContent(tab: tab, index: index)
            }
        }
        .toolbarVisibility(store.barHidden ? .hidden : .visible, for: .tabBar)
    }

    @ToolbarContentBuilder
    private func closeToolbar() -> some ToolbarContent {
        if store.showCloseButton {
            ToolbarItem(placement: .topBarTrailing) {
                Button { onClose() } label: { Image(systemName: "xmark") }
                    .accessibilityLabel("Close")
            }
        }
    }

    private func detail(_ item: CNMinTabConfig.ListItem) -> some View {
        VStack(spacing: 12) {
            if let symbol = item.symbol {
                Image(systemName: symbol).font(.system(size: 48)).foregroundStyle(.gray)
            }
            Text(item.title).font(.title2.bold())
            if let subtitle = item.subtitle {
                Text(subtitle).foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ item: CNMinTabConfig.ListItem) -> some View {
        HStack(spacing: 12) {
            if let symbol = item.symbol {
                Image(systemName: symbol)
                    .cnSymbolWeight(item.weight)
                    .foregroundStyle(.gray)
                    .frame(width: 40, height: 40)
                    .background(Color(.systemGray5), in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).foregroundStyle(.primary)
                if let subtitle = item.subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.subtitle.map { "\(item.title), \($0)" } ?? item.title)
    }

    private func accessoryView(_ accessory: CNMinTabConfig.Accessory) -> some View {
        Button {
            onEvent("onAccessoryTap", nil)
        } label: {
            HStack(spacing: 6) {
                if let symbol = accessory.symbol {
                    Image(systemName: symbol)
                        .cnSymbolWeight(accessory.weight)
                        .accessibilityHidden(true)
                }
                Text(accessory.text).fontWeight(.semibold)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Flutter content host (re-parents the app's Flutter VC into a tab)

/// The app's Flutter VC while the tab bar is the window's root, shared by
/// every tab that shows Flutter content, and what it was last told about its
/// appearance.
///
/// SwiftUI gives each of those tabs its own `CNFlutterHostController`, and
/// the one Flutter VC moves into whichever is on screen. Left to UIKit, its
/// appearance calls follow the hosts', and when it moves between two hosts
/// that are in the middle of a tab switch it gets a `viewDidDisappear` after
/// it has already appeared in the new one (at launch, the window's, for the
/// root swap). On that call FlutterViewController drops its render surface,
/// and only its next `viewWillAppear` makes a new one, so the tab froze on
/// its last frame, or stayed blank at launch (#215). The hosts don't forward
/// appearance; Flutter hears it appeared or disappeared only when its view
/// comes on or leaves the screen.
final class CNFlutterTabContent {
    let viewController: UIViewController
    private var appeared = false

    init(_ viewController: UIViewController) {
        self.viewController = viewController
    }

    func appear() {
        guard !appeared else { return }
        appeared = true
        viewController.beginAppearanceTransition(true, animated: false)
        viewController.endAppearanceTransition()
    }

    func disappear() {
        guard appeared else { return }
        appeared = false
        viewController.beginAppearanceTransition(false, animated: false)
        viewController.endAppearanceTransition()
    }
}

@available(iOS 26.0, *)
struct CNFlutterContainer: UIViewControllerRepresentable {
    let content: CNFlutterTabContent

    func makeUIViewController(context: Context) -> CNFlutterHostController {
        CNFlutterHostController(content: content)
    }

    func updateUIViewController(_ uiViewController: CNFlutterHostController, context: Context) {
        // SwiftUI updates hidden tabs too: never take the Flutter VC here.
        uiViewController.layoutChild()
    }
}

/// Hosts the shared Flutter VC as a child, moving it into whichever tab is
/// currently visible. Plain UIViewController (no iOS-26 types).
final class CNFlutterHostController: UIViewController {
    private let content: CNFlutterTabContent
    private var child: UIViewController { content.viewController }

    init(content: CNFlutterTabContent) {
        self.content = content
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // The Flutter VC's appearance is driven by `CNFlutterTabContent`.
    override var shouldAutomaticallyForwardAppearanceMethods: Bool { false }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        attachChildIfNeeded()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Not in viewWillAppear: at launch the window's viewDidDisappear for
        // the root swap reaches the Flutter VC between the two.
        if child.parent === self {
            // Moved in during the root swap, the Flutter view keeps the
            // window's safe area (no tab bar) until it is added again, and
            // Flutter's bottom padding would change on the first tab switch.
            if child.view.safeAreaInsets != view.safeAreaInsets {
                child.view.removeFromSuperview()
                view.addSubview(child.view)
            }
            content.appear()
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // Still here, so no other Flutter tab took it: it left the screen (a
        // native tab was selected, or something covers the bar).
        if child.parent === self { content.disappear() }
    }

    func layoutChild() {
        if child.parent === self { child.view.frame = view.bounds }
    }

    private func attachChildIfNeeded() {
        if child.parent === self {
            child.view.frame = view.bounds
            return
        }
        child.willMove(toParent: nil)
        child.view.removeFromSuperview()
        child.removeFromParent()
        addChild(child)
        child.view.frame = view.bounds
        child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(child.view)
        child.didMove(toParent: self)
    }
}

/// Turns on the adaptable sidebar for `sidebarOnWideScreens`: a sidebar on
/// wide screens such as the open inner display of iPhone Duo, the tab bar
/// (or the system vertical bar) everywhere else.
@available(iOS 18.0, *)
private struct CNTabSidebarModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            placement(content.tabViewStyle(.sidebarAdaptable))
        } else {
            content
        }
    }

    @ViewBuilder
    private func placement(_ view: some View) -> some View {
#if canImport(SwiftUI, _version: 8.0)
        // iOS 27 lets the sidebar be the default on iPhone as well; the iOS
        // 18 API only adapts on iPad.
        if #available(iOS 27.0, *) {
            view.defaultTabBarPlacement(.sidebar)
        } else {
            view.defaultAdaptableTabBarPlacement(.sidebar)
        }
#else
        view.defaultAdaptableTabBarPlacement(.sidebar)
#endif
    }
}
