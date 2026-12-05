import SwiftUI

struct QuranIndexView: View {
    @AppStorage("savedPage") private var savedPage = 0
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
                if savedPage > 0 {
                    NavigationLink(destination: MushafView(page: savedPage)) {
                        Label("متابعة القراءة: الصفحة \(digits(savedPage))", systemImage: "bookmark.fill")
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
                        row(number: i + 1, title: "الجزء \(digits(i + 1))",
                            detail: "يبدأ من سورة \(Quran.surah(ref.surah).name)، الآية \(digits(ref.ayah))")
                    }
                }
            } else {
                ForEach(surahs) { s in
                    link(AyahRef(surah: s.id, ayah: 1)) {
                        row(number: s.id, title: "سورة \(s.name)",
                            detail: "\(s.typeName) • عدد الآيات \(digits(s.ayahs.count))")
                    }
                }
                if !results.isEmpty {
                    Section(header: Text("الآيات")) {
                        ForEach(results) { ref in
                            link(ref, highlight: true) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(Quran.surah(ref.surah).text(ref.ayah))
                                        .font(Theme.arabic(20)).lineLimit(2)
                                    Text("سورة \(Quran.surah(ref.surah).name)، الآية \(digits(ref.ayah))")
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

    private func link<Content: View>(_ ref: AyahRef, highlight: Bool = false,
                                     @ViewBuilder label: () -> Content) -> some View {
        NavigationLink(destination: MushafView(page: Mushaf.page(of: ref), highlight: highlight ? ref.id : nil),
                       label: label)
    }

    private func row(number: Int, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Text(digits(number))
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
