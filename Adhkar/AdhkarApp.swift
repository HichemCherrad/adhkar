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
            .environment(\.locale, Locale(identifier: "ar"))
            .preferredColorScheme(dark ? .dark : .light)
    }
}

enum Theme {
    static let royal = Color(red: 0.11, green: 0.23, blue: 0.62)
    static let navy = Color(red: 0.03, green: 0.07, blue: 0.22)
    static let gold = Color(red: 1.00, green: 0.80, blue: 0.24)

    static let card = dynamic(light: (0.99, 0.97, 0.91), dark: (0.08, 0.12, 0.24))
    static let page = dynamic(light: (0.98, 0.95, 0.87), dark: (0.04, 0.06, 0.12))
    static let ink = dynamic(light: (0.08, 0.10, 0.18), dark: (0.95, 0.93, 0.86))
    static let accent = dynamic(light: (0.11, 0.23, 0.62), dark: (1.00, 0.80, 0.24))

    static var background: LinearGradient {
        LinearGradient(colors: [royal, navy], startPoint: .top, endPoint: .bottom)
    }

    static func arabic(_ size: CGFloat) -> Font { .custom("AmiriQuran-Regular", size: size) }

    private static func dynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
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

func arabicNumber(_ n: Int) -> String {
    String(String(n).map { c in
        c.wholeNumberValue.map { Character(UnicodeScalar(0x0660 + $0)!) } ?? c
    })
}

final class ProgressStore: ObservableObject {
    @Published private(set) var counts: [String: Int] = [:]
    private var day = ""

    init() { refreshDay() }

    /// Progress starts fresh every new day.
    func refreshDay() {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let today = "\(c.year!)-\(c.month!)-\(c.day!)"
        guard today != day else { return }
        day = today
        let defaults = UserDefaults.standard
        if defaults.string(forKey: "day") == today {
            counts = defaults.dictionary(forKey: "counts") as? [String: Int] ?? [:]
        } else {
            counts = [:]
            save()
        }
    }

    private func key(_ category: DhikrCategory, _ dhikr: Dhikr) -> String { category.id + "." + dhikr.id }

    func count(_ category: DhikrCategory, _ dhikr: Dhikr) -> Int { counts[key(category, dhikr)] ?? 0 }

    func isDone(_ category: DhikrCategory, _ dhikr: Dhikr) -> Bool { count(category, dhikr) >= dhikr.repeats }

    func completed(_ category: DhikrCategory) -> Int { category.adhkar.filter { isDone(category, $0) }.count }

    func increment(_ category: DhikrCategory, _ dhikr: Dhikr) {
        guard !isDone(category, dhikr) else { return }
        counts[key(category, dhikr)] = count(category, dhikr) + 1
        save()
    }

    func reset(_ category: DhikrCategory) {
        for d in category.adhkar { counts[key(category, d)] = nil }
        save()
    }

    private func save() {
        UserDefaults.standard.set(day, forKey: "day")
        UserDefaults.standard.set(counts, forKey: "counts")
    }
}
