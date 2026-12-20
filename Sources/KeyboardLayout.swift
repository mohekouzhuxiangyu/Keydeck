import CoreGraphics

enum KeyHighlight: Equatable {
    case primary
    case alternate
}

struct KeyboardKeySpec: Identifiable {
    let id: String
    let label: String
    let units: CGFloat
    let systemImage: String?

    init(id: String, label: String, units: CGFloat = 1, systemImage: String? = nil) {
        self.id = id
        self.label = label
        self.units = units
        self.systemImage = systemImage
    }
}

enum KeyboardLayout {
    static let functionRow: [KeyboardKeySpec] = [
        KeyboardKeySpec(id: "esc", label: "esc", units: 1.25),
        KeyboardKeySpec(id: "F1", label: "F1", units: 1.021),
        KeyboardKeySpec(id: "F2", label: "F2", units: 1.021),
        KeyboardKeySpec(id: "F3", label: "F3", units: 1.021),
        KeyboardKeySpec(id: "F4", label: "F4", units: 1.021),
        KeyboardKeySpec(id: "F5", label: "F5", units: 1.021),
        KeyboardKeySpec(id: "F6", label: "F6", units: 1.021),
        KeyboardKeySpec(id: "F7", label: "F7", units: 1.021),
        KeyboardKeySpec(id: "F8", label: "F8", units: 1.021),
        KeyboardKeySpec(id: "F9", label: "F9", units: 1.021),
        KeyboardKeySpec(id: "F10", label: "F10", units: 1.021),
        KeyboardKeySpec(id: "F11", label: "F11", units: 1.021),
        KeyboardKeySpec(id: "F12", label: "F12", units: 1.021),
        KeyboardKeySpec(id: "power", label: "", units: 1.0, systemImage: "power")
    ]

    static let numberRow: [KeyboardKeySpec] = [
        KeyboardKeySpec(id: "`", label: "`"),
        KeyboardKeySpec(id: "1", label: "1"),
        KeyboardKeySpec(id: "2", label: "2"),
        KeyboardKeySpec(id: "3", label: "3"),
        KeyboardKeySpec(id: "4", label: "4"),
        KeyboardKeySpec(id: "5", label: "5"),
        KeyboardKeySpec(id: "6", label: "6"),
        KeyboardKeySpec(id: "7", label: "7"),
        KeyboardKeySpec(id: "8", label: "8"),
        KeyboardKeySpec(id: "9", label: "9"),
        KeyboardKeySpec(id: "0", label: "0"),
        KeyboardKeySpec(id: "-", label: "-"),
        KeyboardKeySpec(id: "=", label: "="),
        KeyboardKeySpec(id: "delete", label: "⌫", units: 1.5)
    ]

    static let qwertyRow: [KeyboardKeySpec] = [
        KeyboardKeySpec(id: "tab", label: "⇥", units: 1.5),
        KeyboardKeySpec(id: "Q", label: "Q"),
        KeyboardKeySpec(id: "W", label: "W"),
        KeyboardKeySpec(id: "E", label: "E"),
        KeyboardKeySpec(id: "R", label: "R"),
        KeyboardKeySpec(id: "T", label: "T"),
        KeyboardKeySpec(id: "Y", label: "Y"),
        KeyboardKeySpec(id: "U", label: "U"),
        KeyboardKeySpec(id: "I", label: "I"),
        KeyboardKeySpec(id: "O", label: "O"),
        KeyboardKeySpec(id: "P", label: "P"),
        KeyboardKeySpec(id: "[", label: "["),
        KeyboardKeySpec(id: "]", label: "]"),
        KeyboardKeySpec(id: "\\", label: "\\")
    ]

    static let homeRow: [KeyboardKeySpec] = [
        KeyboardKeySpec(id: "caps", label: "⇪", units: 1.75),
        KeyboardKeySpec(id: "A", label: "A"),
        KeyboardKeySpec(id: "S", label: "S"),
        KeyboardKeySpec(id: "D", label: "D"),
        KeyboardKeySpec(id: "F", label: "F"),
        KeyboardKeySpec(id: "G", label: "G"),
        KeyboardKeySpec(id: "H", label: "H"),
        KeyboardKeySpec(id: "J", label: "J"),
        KeyboardKeySpec(id: "K", label: "K"),
        KeyboardKeySpec(id: "L", label: "L"),
        KeyboardKeySpec(id: ";", label: ";"),
        KeyboardKeySpec(id: "'", label: "'"),
        KeyboardKeySpec(id: "return", label: "↩", units: 1.75)
    ]

    static let shiftRow: [KeyboardKeySpec] = [
        KeyboardKeySpec(id: "shiftL", label: "⇧", units: 2.25),
        KeyboardKeySpec(id: "Z", label: "Z"),
        KeyboardKeySpec(id: "X", label: "X"),
        KeyboardKeySpec(id: "C", label: "C"),
        KeyboardKeySpec(id: "V", label: "V"),
        KeyboardKeySpec(id: "B", label: "B"),
        KeyboardKeySpec(id: "N", label: "N"),
        KeyboardKeySpec(id: "M", label: "M"),
        KeyboardKeySpec(id: ",", label: ","),
        KeyboardKeySpec(id: ".", label: "."),
        KeyboardKeySpec(id: "/", label: "/"),
        KeyboardKeySpec(id: "shiftR", label: "⇧", units: 2.25)
    ]

    static let bottomRow: [KeyboardKeySpec] = [
        KeyboardKeySpec(id: "fn", label: "fn"),
        KeyboardKeySpec(id: "ctrlL", label: "⌃"),
        KeyboardKeySpec(id: "optL", label: "⌥"),
        KeyboardKeySpec(id: "cmdL", label: "⌘", units: 1.25),
        KeyboardKeySpec(id: "space", label: "space", units: 4.5),
        KeyboardKeySpec(id: "cmdR", label: "⌘", units: 1.25),
        KeyboardKeySpec(id: "optR", label: "⌥"),
        KeyboardKeySpec(id: "←", label: "←", units: 0.9),
        KeyboardKeySpec(id: "↑", label: "↑", units: 0.9),
        KeyboardKeySpec(id: "↓", label: "↓", units: 0.9),
        KeyboardKeySpec(id: "→", label: "→", units: 0.9)
    ]

    static let rows: [[KeyboardKeySpec]] = [
        functionRow, numberRow, qwertyRow, homeRow, shiftRow, bottomRow
    ]

    static var allKeyIDs: Set<String> {
        Set(rows.flatMap { $0.map(\.id) })
    }

    static func highlightedKeys(for keys: [String]) -> [String: KeyHighlight] {
        var result = [String: KeyHighlight]()
        for key in keys {
            switch key {
            case "⌘":
                result["cmdL"] = .primary
                result["cmdR"] = .alternate
            case "⌥":
                result["optL"] = .primary
                result["optR"] = .alternate
            case "⇧":
                result["shiftL"] = .primary
                result["shiftR"] = .alternate
            case "⌃":
                result["ctrlL"] = .primary
            case "Fn", "fn":
                result["fn"] = .primary
            case "Space":
                result["space"] = .primary
            case "Tab":
                result["tab"] = .primary
            case "Esc":
                result["esc"] = .primary
            case "↩":
                result["return"] = .primary
            case "⌫":
                result["delete"] = .primary
            case "1…9":
                for digit in 1...9 {
                    result[String(digit)] = .primary
                }
            default:
                result[key.uppercased()] = .primary
            }
        }
        return result
    }

    static func highlightedKeyIDs(for keys: [String]) -> Set<String> {
        Set(highlightedKeys(for: keys).keys)
    }
}
