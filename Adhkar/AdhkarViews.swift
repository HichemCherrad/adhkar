import SwiftUI
import UIKit

struct CategoriesView: View {
    @EnvironmentObject var store: ProgressStore

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Library.categories) { category in
                        NavigationLink { ReaderView(category: category) } label: {
                            MenuCard(title: category.title, subtitle: subtitle(category), icon: category.icon)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
            }
        }
        .navigationTitle("الأذكار")
    }

    private func subtitle(_ category: DhikrCategory) -> String {
        let done = store.completed(category)
        if done == category.adhkar.count { return "اكتملت، تقبّل الله" }
        return "\(arabicNumber(done)) من \(arabicNumber(category.adhkar.count))"
    }
}

struct ReaderView: View {
    let category: DhikrCategory
    @EnvironmentObject var store: ProgressStore
    @AppStorage("fontSize") private var fontSize = 26.0
    @State private var index = 0
    @State private var advancing = false
    @State private var showSettings = false

    private var list: [Dhikr] { category.adhkar }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView(value: Double(store.completed(category)), total: Double(list.count))
                    .accentColor(Theme.gold)
                Text("\(arabicNumber(index + 1)) من \(arabicNumber(list.count))")
                    .font(.footnote).foregroundColor(.white.opacity(0.8))
                TabView(selection: $index) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { i, dhikr in
                        page(dhikr).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                counter(list[index])
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button { showSettings = true } label: { Image(systemName: "ellipsis.circle") }
                .accessibilityLabel("الإعدادات")
        }
        .sheet(isPresented: $showSettings) {
            ReadingSettings(fontSize: $fontSize) {
                store.reset(category)
                index = 0
            }
        }
        .onAppear {
            store.refreshDay()
            index = list.firstIndex { !store.isDone(category, $0) } ?? 0
        }
    }

    private func page(_ dhikr: Dhikr) -> some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 16) {
                    if let note = dhikr.note {
                        Text(note).font(.subheadline.bold()).foregroundColor(Theme.accent)
                    }
                    Text(dhikr.text)
                        .font(Theme.arabic(CGFloat(fontSize)))
                        .lineSpacing(8)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(22)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
                .contentShape(Rectangle())
                .onTapGesture { tap(dhikr) }
            }
        }
        .background(Theme.card)
        .cornerRadius(24)
        .padding(.horizontal, 2)
    }

    private func counter(_ dhikr: Dhikr) -> some View {
        let count = store.count(category, dhikr)
        let done = store.isDone(category, dhikr)
        return VStack(spacing: 6) {
            Button { tap(dhikr) } label: {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.2), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(count) / CGFloat(dhikr.repeats))
                        .stroke(Theme.gold, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    if done {
                        Image(systemName: "checkmark").font(.system(size: 38, weight: .bold))
                    } else {
                        Text(arabicNumber(dhikr.repeats - count))
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                    }
                }
                .foregroundColor(.white)
                .frame(width: 104, height: 104)
                .contentShape(Circle())
                .animation(.easeOut(duration: 0.2), value: count)
            }
            .buttonStyle(.plain)
            Text("التكرار: \(arabicNumber(dhikr.repeats))")
                .font(.footnote).foregroundColor(.white.opacity(0.8))
        }
    }

    private func tap(_ dhikr: Dhikr) {
        guard !advancing, !store.isDone(category, dhikr) else { return }
        store.increment(category, dhikr)
        guard store.isDone(category, dhikr) else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            return
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        advancing = true
        let from = index
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            advancing = false
            guard index == from else { return }
            // Next unfinished dhikr after this one, otherwise any skipped one.
            let next = list.indices.first { $0 > from && !store.isDone(category, list[$0]) }
                ?? list.firstIndex { !store.isDone(category, $0) }
            if let next = next { withAnimation { index = next } }
        }
    }
}
