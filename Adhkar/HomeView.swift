import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: ProgressStore
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("darkMode") private var darkMode = true

    var body: some View {
        let preview = UserDefaults.standard.integer(forKey: "previewPage")
        if preview > 0 {
            return AnyView(NavigationView { MushafView(page: preview) }.navigationViewStyle(.stack))
        }
        if preview < 0 {
            return AnyView(NavigationView { ReaderView(category: Library.categories[0]) }.navigationViewStyle(.stack))
        }
        return AnyView(NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        Text("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ")
                            .font(Theme.arabic(24))
                            .foregroundColor(Theme.gold)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 30)
                        NavigationLink { QuranIndexView() } label: {
                            MenuCard(title: "القرآن الكريم", subtitle: "الفهرس والأجزاء والبحث", icon: "book.fill", height: 130)
                        }
                        NavigationLink { CategoriesView() } label: {
                            MenuCard(title: "الأذكار", subtitle: "الصباح والمساء والسفر والمزيد", icon: "sparkles", height: 130)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(20)
                }
            }
            .navigationTitle("أذكاري")
            .toolbar {
                Button { darkMode.toggle() } label: {
                    Image(systemName: darkMode ? "sun.max.fill" : "moon.fill")
                }
                .accessibilityLabel("الوضع الليلي")
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(Theme.gold)
        .onChange(of: scenePhase) { phase in
            if phase == .background { store.resetAll() }
        })
    }
}

struct MenuCard: View {
    let title: String
    let subtitle: String
    let icon: String
    var height: CGFloat = 78

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: height > 100 ? 40 : 26))
                .foregroundColor(Theme.accent)
                .frame(width: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(Theme.arabic(height > 100 ? 28 : 21)).foregroundColor(Theme.ink)
                Text(subtitle).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.forward").foregroundColor(Theme.accent)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .frame(minHeight: height)
        .background(Theme.card)
        .cornerRadius(22)
    }
}

/// Replaces the system pop-up menu, whose text appeared mirrored.
struct ReadingSettings: View {
    @Binding var fontSize: Double
    var restart: (() -> Void)? = nil
    @AppStorage("darkMode") private var darkMode = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("حجم الخط")) {
                    Slider(value: $fontSize, in: 20...44, step: 2)
                    Text("بِسْمِ اللَّهِ").font(Theme.arabic(CGFloat(fontSize)))
                        .frame(maxWidth: .infinity)
                }
                Section { Toggle("الوضع الليلي", isOn: $darkMode) }
                if let restart = restart {
                    Section {
                        Button("البدء من جديد") { restart(); dismiss() }.foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("الإعدادات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("تم") { dismiss() } }
        }
        .navigationViewStyle(.stack)
        .arabicScreen(dark: darkMode)
    }
}
