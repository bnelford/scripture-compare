/// Bible translations served by bible-api.com. Keep in sync with TRANSLATIONS in the web
/// app's src/App.jsx.
enum Translation: String, CaseIterable, Identifiable, Sendable {
    case kjv, web, asv, bsb, bbe, darby, dra
    case oebUS = "oeb-us"

    var id: String { rawValue }

    var abbreviation: String { self == .darby ? "Darby" : rawValue.uppercased() }

    var name: String {
        switch self {
        case .kjv: "King James Version"
        case .web: "World English Bible"
        case .asv: "American Standard Version"
        case .bsb: "Berean Standard Bible"
        case .bbe: "Bible in Basic English"
        case .darby: "Darby Bible"
        case .dra: "Douay-Rheims"
        case .oebUS: "Open English Bible"
        }
    }

    /// The name for choosing a translation, noting gaps (OEB has no Isaiah, for example).
    var menuName: String { self == .oebUS ? "\(name) (partial)" : name }
}
