import SwiftUI

struct QuranIndexView: View {
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 1
    @State private var tab = 0
    @State private var query = ""
    @State private var results: [AyahRef] = []

    private var surahs: [Surah] {
        let q = Quran.normalize(query.trimmingCharacters(in: .whitespaces))
        return q.isEmpty ? Quran.surahs : Quran.surahs.filter { Quran.normalize($0.name).contains(q) }
    }

    var body: some View {
        List {
            if query.isEmpty {
                if lastSurah > 0 {
                    link(AyahRef(surah: lastSurah, ayah: lastAyah)) {
                        Label("متابعة القراءة: \(Quran.surah(lastSurah).name)، الآية \(arabicNumber(lastAyah))", systemImage: "bookmark.fill")
                            .foregroundColor(Theme.accent)
                    }
                }
                Picker("الفهرس", selection: $tab) {
                    Text("السور").tag(0)
                    Text("الأجزاء").tag(1)
                }
                .pickerStyle(.segmented)
            }
            if tab == 1 && query.isEmpty {
                ForEach(Array(Quran.juzStarts.enumerated()), id: \.element.id) { i, ref in
                    link(ref) {
                        row(number: i + 1, title: "الجزء \(arabicNumber(i + 1))",
                            detail: "يبدأ من سورة \(Quran.surah(ref.surah).name)، الآية \(arabicNumber(ref.ayah))")
                    }
                }
            } else {
                ForEach(surahs) { s in
                    link(AyahRef(surah: s.id, ayah: 1)) {
                        row(number: s.id, title: "سورة \(s.name)",
                            detail: "\(s.typeName) • عدد الآيات \(arabicNumber(s.ayahs.count))")
                    }
                }
                if !results.isEmpty {
                    Section(header: Text("الآيات")) {
                        ForEach(results) { ref in
                            link(ref) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(Quran.surah(ref.surah).text(ref.ayah))
                                        .font(Theme.arabic(20)).lineLimit(2)
                                    Text("سورة \(Quran.surah(ref.surah).name)، الآية \(arabicNumber(ref.ayah))")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                Section {
                    Link("نص القرآن: مشروع تنزيل tanzil.net", destination: URL(string: "https://tanzil.net")!)
                        .font(.footnote)
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "ابحث عن سورة أو آية")
        .onChange(of: query) { results = Quran.find($0) }
        .navigationTitle("القرآن الكريم")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func link<Content: View>(_ ref: AyahRef, @ViewBuilder label: () -> Content) -> some View {
        NavigationLink(destination: SurahView(surahID: ref.surah, startAyah: ref.ayah), label: label)
    }

    private func row(number: Int, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Text(arabicNumber(number))
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(Theme.navy)
                .frame(width: 38, height: 38)
                .background(Circle().fill(Theme.gold))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.arabic(20))
                Text(detail).font(.caption).foregroundColor(.secondary)
            }
        }
    }
}

struct SurahView: View {
    @State private var surahID: Int
    @State private var target: Int
    @AppStorage("quranFontSize") private var fontSize = 28.0
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 1
    @State private var showSettings = false

    init(surahID: Int, startAyah: Int) {
        _surahID = State(initialValue: surahID)
        _target = State(initialValue: startAyah)
    }

    private var surah: Surah { Quran.surah(surahID) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    header.id(0)
                    ForEach(1...surah.ayahs.count, id: \.self) { n in
                        ayah(n).id(n)
                        Divider()
                    }
                    navigation
                }
                .padding(.horizontal, 18)
            }
            .id(surahID)
            .onAppear { scroll(proxy) }
            .onChange(of: surahID) { _ in scroll(proxy) }
        }
        .background(Theme.page.ignoresSafeArea())
        .navigationTitle("سورة \(surah.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button { showSettings = true } label: { Image(systemName: "textformat.size") }
                .accessibilityLabel("الإعدادات")
        }
        .sheet(isPresented: $showSettings) { ReadingSettings(fontSize: $fontSize) }
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        let ayah = target
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            proxy.scrollTo(ayah == 1 ? 0 : ayah, anchor: .top)
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Text("سورة \(surah.name)")
                .font(Theme.arabic(26))
                .foregroundColor(Theme.gold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Theme.background)
                .cornerRadius(16)
            if let basmala = surah.basmala {
                Text(basmala).font(Theme.arabic(CGFloat(fontSize))).foregroundColor(Theme.ink)
            }
        }
        .padding(.top, 14)
    }

    private func ayah(_ n: Int) -> some View {
        let marked = lastSurah == surahID && lastAyah == n
        return VStack(spacing: 4) {
            Text(surah.text(n) + " ﴿" + arabicNumber(n) + "﴾")
                .font(Theme.arabic(CGFloat(fontSize)))
                .lineSpacing(8)
                .multilineTextAlignment(.center)
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
            Button {
                lastSurah = surahID
                lastAyah = n
            } label: {
                Label(marked ? "موضع القراءة" : "حفظ الموضع", systemImage: marked ? "bookmark.fill" : "bookmark")
                    .font(.caption)
                    .foregroundColor(marked ? Theme.accent : .secondary)
            }
        }
        .padding(.vertical, 10)
    }

    private var navigation: some View {
        HStack {
            if surahID > 1 { Button("السورة السابقة") { target = 1; surahID -= 1 } }
            Spacer()
            if surahID < 114 { Button("السورة التالية") { target = 1; surahID += 1 } }
        }
        .foregroundColor(Theme.accent)
        .padding(.vertical, 24)
    }
}
