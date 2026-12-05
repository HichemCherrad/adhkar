import SwiftUI
import UIKit

/// Page boundaries of the 604-page Madinah mushaf (Tanzil metadata).
enum Mushaf {
    static let starts: [AyahRef] = {
        guard let url = Bundle.main.url(forResource: "pages", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([[Int]].self, from: data) else {
            fatalError("pages.json is missing or damaged")
        }
        return list.map { AyahRef(surah: $0[0], ayah: $0[1]) }
    }()

    static var count: Int { starts.count }

    static func page(of ref: AyahRef) -> Int {
        let i = starts.lastIndex { ($0.surah, $0.ayah) <= (ref.surah, ref.ayah) }
        return (i ?? 0) + 1
    }

    static func ayahs(on page: Int) -> [AyahRef] {
        var ref = starts[page - 1]
        let end = page < count ? starts[page] : AyahRef(surah: 115, ayah: 1)
        var list: [AyahRef] = []
        while (ref.surah, ref.ayah) < (end.surah, end.ayah) {
            list.append(ref)
            if ref.ayah < Quran.surah(ref.surah).ayahs.count {
                ref = AyahRef(surah: ref.surah, ayah: ref.ayah + 1)
            } else {
                ref = AyahRef(surah: ref.surah + 1, ayah: 1)
            }
        }
        return list
    }

    static func juz(of page: Int) -> Int {
        let first = starts[page - 1]
        let i = Quran.juzStarts.lastIndex { ($0.surah, $0.ayah) <= (first.surah, first.ayah) }
        return (i ?? 0) + 1
    }

    /// One page as continuous, justified text with the ayah numbers between ayahs.
    static func text(page: Int, size: CGFloat, highlight: String?) -> NSAttributedString {
        let font = UIFont(name: "AmiriQuran-Regular", size: size) ?? .systemFont(ofSize: size)
        func style(_ alignment: NSTextAlignment) -> NSParagraphStyle {
            let p = NSMutableParagraphStyle()
            p.alignment = alignment
            p.baseWritingDirection = .rightToLeft
            p.lineHeightMultiple = 0.86
            return p
        }
        let body: [NSAttributedString.Key: Any] =
            [.font: font, .foregroundColor: Theme.uiInk, .paragraphStyle: style(.justified)]
        var heading = body
        heading[.paragraphStyle] = style(.center)
        var banner = heading
        banner[.foregroundColor] = Theme.uiAccent
        banner[.backgroundColor] = Theme.uiBanner

        let out = NSMutableAttributedString()
        for ref in ayahs(on: page) {
            let surah = Quran.surah(ref.surah)
            if ref.ayah == 1 {
                if out.length > 0 && !out.string.hasSuffix("\n") {
                    out.append(NSAttributedString(string: "\n", attributes: body))
                }
                out.append(NSAttributedString(string: "\u{2003}\u{2003}سورة \(surah.name)\u{2003}\u{2003}\n", attributes: banner))
                if let basmala = surah.basmala {
                    out.append(NSAttributedString(string: basmala + "\n", attributes: heading))
                }
            }
            var attributes = body
            if ref.id == highlight { attributes[.backgroundColor] = Theme.uiHighlight }
            // The non-breaking space keeps each number on the same line as its ayah.
            out.append(NSAttributedString(string: surah.text(ref.ayah) + "\u{00A0}", attributes: attributes))
            var number = body
            number[.foregroundColor] = Theme.uiAccent
            out.append(NSAttributedString(string: "﴿" + digits(ref.ayah) + "﴾ ", attributes: number))
        }
        return out
    }
}

/// Shows one page, choosing the largest font that fits the screen.
final class MushafTextView: UITextView {
    var page = 1
    var fit = true
    var highlight: String?
    private var rendered = CGSize.zero

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.size != rendered else { return }
        rendered = bounds.size
        render()
    }

    private func render() {
        var size: CGFloat = 30
        if fit {
            let width = bounds.width - textContainerInset.left - textContainerInset.right
                - 2 * textContainer.lineFragmentPadding
            let height = bounds.height - textContainerInset.top - textContainerInset.bottom
            var low: CGFloat = 15, high: CGFloat = page <= 2 ? 30 : 34
            while high - low > 0.5 {
                let mid = (low + high) / 2
                let box = Mushaf.text(page: page, size: mid, highlight: nil).boundingRect(
                    with: CGSize(width: width, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                if box.height <= height - 8 { low = mid } else { high = mid }
            }
            size = low
        }
        attributedText = Mushaf.text(page: page, size: size, highlight: highlight)
        contentOffset = .zero
    }
}

final class MushafPageController: UIViewController {
    let page: Int
    private let fit: Bool
    private let highlight: String?

    init(page: Int, fit: Bool, highlight: String?) {
        self.page = page
        self.fit = fit
        self.highlight = highlight
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.uiPage
        let text = MushafTextView()
        text.page = page
        text.fit = fit
        text.highlight = highlight
        text.isEditable = false
        text.isSelectable = false
        text.backgroundColor = .clear
        text.textContainerInset = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
        text.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(text)
        NSLayoutConstraint.activate([
            text.topAnchor.constraint(equalTo: view.topAnchor),
            text.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            text.leftAnchor.constraint(equalTo: view.leftAnchor),
            text.rightAnchor.constraint(equalTo: view.rightAnchor)
        ])
    }
}

/// Pages turn like a printed mushaf: the next page comes in from the left.
struct MushafPager: UIViewControllerRepresentable {
    @Binding var page: Int
    let fit: Bool
    let highlight: String?

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pager = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
        pager.view.semanticContentAttribute = .forceLeftToRight
        pager.dataSource = context.coordinator
        pager.delegate = context.coordinator
        pager.setViewControllers([context.coordinator.controller(page)], direction: .forward, animated: false)
        return pager
    }

    func updateUIViewController(_ pager: UIPageViewController, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: MushafPager
        init(_ parent: MushafPager) { self.parent = parent }

        func controller(_ page: Int) -> MushafPageController {
            MushafPageController(page: page, fit: parent.fit, highlight: parent.highlight)
        }

        func pageViewController(_ pager: UIPageViewController,
                                viewControllerBefore current: UIViewController) -> UIViewController? {
            guard let c = current as? MushafPageController, c.page < Mushaf.count else { return nil }
            return controller(c.page + 1)
        }

        func pageViewController(_ pager: UIPageViewController,
                                viewControllerAfter current: UIViewController) -> UIViewController? {
            guard let c = current as? MushafPageController, c.page > 1 else { return nil }
            return controller(c.page - 1)
        }

        func pageViewController(_ pager: UIPageViewController, didFinishAnimating finished: Bool,
                                previousViewControllers: [UIViewController], transitionCompleted: Bool) {
            if let c = pager.viewControllers?.first as? MushafPageController { parent.page = c.page }
        }
    }
}

struct MushafView: View {
    @State private var page: Int
    private let highlight: String?
    @AppStorage("fitPage") private var fit = true
    @AppStorage("darkMode") private var darkMode = true
    @AppStorage("savedPage") private var savedPage = 0

    init(page: Int, highlight: String? = nil) {
        _page = State(initialValue: page)
        self.highlight = highlight
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("سورة \(Quran.surah(Mushaf.starts[page - 1].surah).name)")
                Spacer()
                Text("الجزء \(digits(Mushaf.juz(of: page)))")
            }
            .font(.footnote)
            .foregroundColor(Theme.accent)
            .padding(.horizontal, 18)
            .padding(.vertical, 6)
            MushafPager(page: $page, fit: fit, highlight: highlight)
                .id(fit)
            Text(digits(page))
                .font(.footnote.bold())
                .foregroundColor(Theme.accent)
                .padding(.vertical, 4)
        }
        .background(Theme.page.ignoresSafeArea())
        .navigationTitle("المصحف")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button { savedPage = savedPage == page ? 0 : page } label: {
                    Image(systemName: savedPage == page ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel("حفظ الصفحة")
                Button { fit.toggle() } label: {
                    Image(systemName: fit ? "plus.magnifyingglass" : "minus.magnifyingglass")
                }
                .accessibilityLabel("تكبير الخط")
                Button { darkMode.toggle() } label: {
                    Image(systemName: darkMode ? "sun.max.fill" : "moon.fill")
                }
                .accessibilityLabel("الوضع الليلي")
            }
        }
    }
}
