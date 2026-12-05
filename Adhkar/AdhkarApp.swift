import SwiftUI
import UIKit
import CoreText

@main
struct AdhkarApp: App {
    @StateObject private var store = ProgressStore()
    @AppStorage("darkMode") private var darkMode = true

    init() {
        if let url = Bundle.main.url(forResource: "AmiriQuran", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        Theme.styleNavigationBar()
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .arabicScreen(dark: darkMode)
        }
    }
}

extension View {
    /// Right-to-left Arabic layout with the chosen appearance. Sheets need it too.
    func arabicScreen(dark: Bool) -> some View {
        environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "ar@numbers=latn"))
            .preferredColorScheme(dark ? .dark : .light)
    }
}

enum Theme {
    static let royal = Color(red: 0.11, green: 0.23, blue: 0.62)
    static let navy = Color(red: 0.03, green: 0.07, blue: 0.22)
    static let gold = Color(red: 1.00, green: 0.80, blue: 0.24)

    static let card = dynamic(light: (0.99, 0.97, 0.91), dark: (0.08, 0.12, 0.24))
    static let uiPage = uiDynamic(light: (0.98, 0.95, 0.87), dark: (0.04, 0.06, 0.12))
    static let uiInk = uiDynamic(light: (0.08, 0.10, 0.18), dark: (0.95, 0.93, 0.86))
    static let uiAccent = uiDynamic(light: (0.11, 0.23, 0.62), dark: (1.00, 0.80, 0.24))
    static let uiBanner = uiDynamic(light: (0.94, 0.86, 0.62), dark: (0.11, 0.18, 0.42))
    static let uiHighlight = uiDynamic(light: (1.00, 0.88, 0.50), dark: (0.30, 0.25, 0.08))

    static let page = Color(uiPage)
    static let ink = Color(uiInk)
    static let accent = Color(uiAccent)

    static var background: LinearGradient {
        LinearGradient(colors: [royal, navy], startPoint: .top, endPoint: .bottom)
    }

    static func arabic(_ size: CGFloat) -> Font { .custom("AmiriQuran-Regular", size: size) }

    private static func dynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(uiDynamic(light: light, dark: dark))
    }

    private static func uiDynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> UIColor {
        UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        }
    }

    static func styleNavigationBar() {
        let bar = UINavigationBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = UIColor(royal)
        bar.shadowColor = .clear
        bar.titleTextAttributes = [.foregroundColor: UIColor.white]
        bar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = bar
        UINavigationBar.appearance().scrollEdgeAppearance = bar
        UINavigationBar.appearance().compactAppearance = bar
        UINavigationBar.appearance().tintColor = UIColor(gold)
    }
}

/// Numbers are always written 0-9.
func digits(_ n: Int) -> String { String(n) }

/// Adhkar counters live only while the app is open.
final class ProgressStore: ObservableObject {
    @Published private(set) var counts: [String: Int] = [:]
    @Published private(set) var session = 0

    private func key(_ category: DhikrCategory, _ dhikr: Dhikr) -> String { category.id + "." + dhikr.id }

    func count(_ category: DhikrCategory, _ dhikr: Dhikr) -> Int { counts[key(category, dhikr)] ?? 0 }

    func isDone(_ category: DhikrCategory, _ dhikr: Dhikr) -> Bool { count(category, dhikr) >= dhikr.repeats }

    func completed(_ category: DhikrCategory) -> Int { category.adhkar.filter { isDone(category, $0) }.count }

    func increment(_ category: DhikrCategory, _ dhikr: Dhikr) {
        guard !isDone(category, dhikr) else { return }
        counts[key(category, dhikr)] = count(category, dhikr) + 1
    }

    func reset(_ category: DhikrCategory) {
        for d in category.adhkar { counts[key(category, d)] = nil }
    }

    /// Called when the app is closed: everything starts again from the first dhikr.
    func resetAll() {
        counts = [:]
        session += 1
    }
}
