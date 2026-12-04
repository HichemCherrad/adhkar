import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: ProgressStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 18) {
                        Text("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ")
                            .font(Theme.arabic(24))
                            .foregroundStyle(Theme.gold)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 30)
                        ForEach(Period.allCases) { period in
                            NavigationLink { ReaderView(period: period) } label: { card(period) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("أذكاري")
        }
        .navigationViewStyle(.stack)
        .tint(Theme.gold)
        .onChange(of: scenePhase) { _ in store.refreshDay() }
    }

    private func card(_ period: Period) -> some View {
        let done = store.completed(period)
        let total = period.adhkar.count
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                Image(systemName: period.icon)
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 50)
                VStack(alignment: .leading, spacing: 4) {
                    Text(period.title).font(Theme.arabic(26)).foregroundStyle(Theme.ink)
                    Text(done == total ? "اكتملت، تقبّل الله" : "\(done) من \(total)")
                        .font(.subheadline).foregroundStyle(.gray)
                }
                Spacer()
                Image(systemName: "chevron.forward").foregroundStyle(Theme.green)
            }
            ProgressView(value: Double(done), total: Double(total)).tint(Theme.green)
        }
        .padding(20)
        .background(Theme.cream, in: RoundedRectangle(cornerRadius: 22))
    }
}

struct ReaderView: View {
    let period: Period
    @EnvironmentObject var store: ProgressStore
    @AppStorage("fontSize") private var fontSize = 26.0
    @State private var index = 0
    @State private var advancing = false

    private var list: [Dhikr] { period.adhkar }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView(value: Double(store.completed(period)), total: Double(list.count))
                    .tint(Theme.gold)
                Text("\(index + 1) من \(list.count)")
                    .font(.footnote).foregroundStyle(Theme.cream.opacity(0.8))

                TabView(selection: $index) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { i, dhikr in
                        page(dhikr).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                counter(list[index])
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
        }
        .navigationTitle(period.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                Button("تكبير الخط") { fontSize = min(fontSize + 2, 40) }
                Button("تصغير الخط") { fontSize = max(fontSize - 2, 20) }
                Button("البدء من جديد", role: .destructive) {
                    store.reset(period)
                    index = 0
                }
            } label: { Image(systemName: "ellipsis.circle") }
        }
        .onAppear {
            store.refreshDay()
            index = list.firstIndex { !store.isDone(period, $0) } ?? 0
        }
    }

    private func page(_ dhikr: Dhikr) -> some View {
        GeometryReader { geo in
            ScrollView {
                Text(dhikr.text)
                    .font(Theme.arabic(fontSize))
                    .lineSpacing(14)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.ink)
                    .padding(22)
                    .frame(maxWidth: .infinity, minHeight: geo.size.height)
                    .contentShape(Rectangle())
                    .onTapGesture { tap(dhikr) }
            }
        }
        .background(Theme.cream)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 2)
    }

    private func counter(_ dhikr: Dhikr) -> some View {
        let count = store.count(period, dhikr)
        let done = store.isDone(period, dhikr)
        return VStack(spacing: 8) {
            Button { tap(dhikr) } label: {
                ZStack {
                    Circle().stroke(Theme.cream.opacity(0.2), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(count) / CGFloat(dhikr.repeats))
                        .stroke(Theme.gold, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    if done {
                        Image(systemName: "checkmark").font(.system(size: 40, weight: .bold))
                    } else {
                        Text("\(dhikr.repeats - count)")
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                    }
                }
                .foregroundStyle(Theme.cream)
                .frame(width: 112, height: 112)
                .contentShape(Circle())
                .animation(.easeOut(duration: 0.2), value: count)
            }
            .buttonStyle(.plain)
            Text("التكرار: \(dhikr.repeats)")
                .font(.footnote).foregroundStyle(Theme.cream.opacity(0.8))
        }
    }

    private func tap(_ dhikr: Dhikr) {
        guard !advancing, !store.isDone(period, dhikr) else { return }
        store.increment(period, dhikr)
        guard store.isDone(period, dhikr) else {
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
            let next = list.indices.first { $0 > from && !store.isDone(period, list[$0]) }
                ?? list.firstIndex { !store.isDone(period, $0) }
            if let next { withAnimation { index = next } }
        }
    }
}
