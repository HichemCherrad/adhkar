import SwiftUI

@main
struct AdhkarApp: App {
    @StateObject private var store = ProgressStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar"))
        }
    }
}

enum Theme {
    static let green = Color(red: 0.05, green: 0.30, blue: 0.26)
    static let deep = Color(red: 0.03, green: 0.16, blue: 0.16)
    static let gold = Color(red: 0.86, green: 0.70, blue: 0.38)
    static let cream = Color(red: 0.98, green: 0.96, blue: 0.91)
    static let ink = Color(red: 0.10, green: 0.14, blue: 0.13)

    static var background: LinearGradient {
        LinearGradient(colors: [green, deep], startPoint: .top, endPoint: .bottom)
    }

    /// Uses Amiri if you add it to the project, otherwise a built-in iOS Arabic font.
    static func arabic(_ size: CGFloat) -> Font {
        let name = UIFont(name: "Amiri-Regular", size: size) != nil ? "Amiri-Regular" : "GeezaPro"
        return .custom(name, size: size)
    }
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

    func count(_ period: Period, _ dhikr: Dhikr) -> Int {
        counts[period.rawValue + dhikr.id] ?? 0
    }

    func isDone(_ period: Period, _ dhikr: Dhikr) -> Bool {
        count(period, dhikr) >= dhikr.repeats
    }

    func completed(_ period: Period) -> Int {
        period.adhkar.filter { isDone(period, $0) }.count
    }

    func increment(_ period: Period, _ dhikr: Dhikr) {
        guard !isDone(period, dhikr) else { return }
        counts[period.rawValue + dhikr.id] = count(period, dhikr) + 1
        save()
    }

    func reset(_ period: Period) {
        for d in period.adhkar { counts[period.rawValue + d.id] = nil }
        save()
    }

    private func save() {
        UserDefaults.standard.set(day, forKey: "day")
        UserDefaults.standard.set(counts, forKey: "counts")
    }
}
