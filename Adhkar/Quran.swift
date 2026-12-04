import Foundation

struct Surah: Decodable, Identifiable {
    let id: Int
    let name: String
    let type: String
    let ayahs: [String]
    let search: [String]

    var typeName: String { type == "meccan" ? "مكية" : "مدنية" }

    /// The source text keeps the basmala at the start of the first ayah
    /// (except Al-Fatiha and At-Tawba). It is shown as a heading, unchanged.
    private var hasBasmalaPrefix: Bool { id != 1 && id != 9 }

    var basmala: String? {
        guard hasBasmalaPrefix else { return nil }
        return ayahs[0].split(separator: " ").prefix(4).joined(separator: " ")
    }

    func text(_ ayah: Int) -> String {
        let full = ayahs[ayah - 1]
        guard ayah == 1, hasBasmalaPrefix else { return full }
        return full.split(separator: " ").dropFirst(4).joined(separator: " ")
    }
}

struct AyahRef: Identifiable {
    let surah: Int
    let ayah: Int
    var id: String { "\(surah):\(ayah)" }
}

enum Quran {
    static let surahs: [Surah] = {
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Surah].self, from: data) else {
            fatalError("quran.json is missing or damaged")
        }
        return list
    }()

    static func surah(_ id: Int) -> Surah { surahs[id - 1] }

    static let juzStarts: [AyahRef] = [
        (1, 1), (2, 142), (2, 253), (3, 93), (4, 24), (4, 148), (5, 82), (6, 111), (7, 88), (8, 41),
        (9, 93), (11, 6), (12, 53), (15, 1), (17, 1), (18, 75), (21, 1), (23, 1), (25, 21), (27, 56),
        (29, 46), (33, 31), (36, 28), (39, 32), (41, 47), (46, 1), (51, 31), (58, 1), (67, 1), (78, 1)
    ].map { AyahRef(surah: $0.0, ayah: $0.1) }

    /// Removes vowel marks and unifies letter shapes so searching is forgiving.
    static func normalize(_ s: String) -> String {
        var out = String.UnicodeScalarView()
        for u in s.unicodeScalars {
            switch u.value {
            case 0x0610...0x061A, 0x064B...0x065F, 0x0670, 0x06D6...0x06ED, 0x0640: continue
            case 0x0622, 0x0623, 0x0625, 0x0671: out.append("ا")
            case 0x0649: out.append("ي")
            case 0x0629: out.append("ه")
            default: out.append(u)
            }
        }
        return String(out)
    }

    static func find(_ query: String, limit: Int = 100) -> [AyahRef] {
        let q = normalize(query)
        guard q.count >= 3 else { return [] }
        var result: [AyahRef] = []
        for s in surahs {
            for (i, text) in s.search.enumerated() where normalize(text).contains(q) {
                result.append(AyahRef(surah: s.id, ayah: i + 1))
                if result.count == limit { return result }
            }
        }
        return result
    }
}
