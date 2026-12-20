import Foundation

struct OfficialSnapshot: Codable {
    var schemaVersion: Int
    var generatedAt: String
    var sources: [OfficialSource]
}

struct OfficialSource: Codable {
    var id: String
    var title: String
    var url: String
    var locale: String
    var publisher: String
    var version: String?
    var updated: String?
    var shortcuts: [OfficialShortcut]
}

struct OfficialShortcut: Codable {
    var section: String
    var combo: String
    var keys: [[String]]
    var description: String
    var mentionedKeys: [[String]]?
}

struct OfficialVerificationIssue: CustomStringConvertible {
    let shortcutID: String
    let message: String

    var description: String { "\(shortcutID): \(message)" }
}

struct OfficialSourceSummary {
    let id: String
    let shortcutCount: Int
    let keyCount: Int
    let referencedBy: [String]
}

struct OfficialVerificationReport {
    let shortcutCount: Int
    let verifiedCount: Int
    let issues: [OfficialVerificationIssue]
    let sources: [OfficialSourceSummary]

    var isValid: Bool { issues.isEmpty }
}

enum OfficialData {
    static let snapshotRelativePath = "Data/official_shortcuts.json"

    private static let modifierOrder = ["⌃", "⌥", "⇧", "⌘", "Fn"]

    private static let tokenAliases: [String: String] = [
        "⌘": "⌘", "command": "⌘", "cmd": "⌘",
        "⌥": "⌥", "option": "⌥", "opt": "⌥", "alt": "⌥",
        "⌃": "⌃", "control": "⌃", "ctrl": "⌃",
        "⇧": "⇧", "shift": "⇧",
        "fn": "Fn", "function": "Fn",
        "space": "Space", "空格": "Space", "空格键": "Space",
        "tab": "Tab",
        "esc": "Esc", "escape": "Esc", "⎋": "Esc",
        "return": "↩", "enter": "↩", "↩": "↩",
        "delete": "⌫", "backspace": "⌫", "⌫": "⌫",
        "上箭头": "↑", "上箭头键": "↑", "↑": "↑",
        "下箭头": "↓", "下箭头键": "↓", "↓": "↓",
        "左箭头": "←", "左箭头键": "←", "←": "←",
        "右箭头": "→", "右箭头键": "→", "→": "→",
        "重音符": "`", "逗号": ",", "句点": ".", "斜线": "/",
        "左中括号": "[", "右中括号": "]", "反斜线": "\\",
        "左花括号": "{", "右花括号": "}", "竖线": "|",
        "减号": "-", "加号": "+", "等号": "=", "问号": "?", "冒号": ":", "分号": ";",
        "调低亮度键": "F1", "调高亮度键": "F2",
        "调度中心键": "F3", "调度中心": "F3",
        "键盘调低亮度键": "F5", "键盘调高亮度键": "F6",
        "静音键": "F10", "调低音量键": "F11", "调高音量键": "F12",
        "电源按钮": "power"
    ]

    static func canonicalToken(_ raw: String) -> String? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
        guard !text.isEmpty else { return nil }

        if let open = text.firstIndex(of: "("), let close = text.lastIndex(of: ")"), open < close {
            let inside = String(text[text.index(after: open)..<close]).trimmingCharacters(in: .whitespaces)
            let base = String(text[..<open]).trimmingCharacters(in: .whitespaces)
            if inside.count == 1, let ch = inside.first, !ch.isLetter, !ch.isNumber, ch != " " {
                return String(ch)
            }
            text = base
        }

        let lower = text.lowercased()
        if let alias = tokenAliases[lower] { return alias }
        if let alias = tokenAliases[text] { return alias }

        if lower.hasPrefix("f"), lower.count >= 2, let number = Int(lower.dropFirst()), (1...12).contains(number) {
            return "F\(number)"
        }
        if text.count == 1, let scalar = text.unicodeScalars.first, scalar.isASCII {
            return text.uppercased()
        }
        return nil
    }

    static func canonicalTokens(_ rawTokens: [String]) -> [String]? {
        var modifiers = [String]()
        var keys = [String]()
        for raw in rawTokens {
            guard let token = canonicalToken(raw) else { return nil }
            if modifierOrder.contains(token) {
                if !modifiers.contains(token) { modifiers.append(token) }
            } else if !keys.contains(token) {
                keys.append(token)
            }
        }
        guard !keys.isEmpty else { return nil }
        modifiers.sort {
            (modifierOrder.firstIndex(of: $0) ?? Int.max) < (modifierOrder.firstIndex(of: $1) ?? Int.max)
        }
        keys.sort()
        return modifiers + keys
    }

    private static func rangeExpansion(_ alternative: String) -> [[String]]? {
        let parts = alternative.components(separatedBy: " 到 ")
        guard parts.count == 2 else { return nil }
        let left = parts[0].split(separator: "-").map { String($0).trimmingCharacters(in: .whitespaces) }
        let right = parts[1].split(separator: "-").map { String($0).trimmingCharacters(in: .whitespaces) }
        guard !left.isEmpty, !right.isEmpty,
              let low = Int(left.last ?? ""), let high = Int(right.last ?? ""),
              low <= high, high - low <= 20 else { return nil }
        let prefix = Array(left.dropLast())
        return (low...high).compactMap { value in
            canonicalTokens(prefix + [String(value)])
        }
    }

    static func parseComboVariants(_ raw: String) -> [[String]] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        guard !trimmed.contains("连按"), !trimmed.contains("按住"),
              !trimmed.contains("拖"), !trimmed.contains("点按") else { return [] }

        let normalized = trimmed
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")

        var variants = [[String]]()
        let alternatives = normalized.components(separatedBy: "或")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for alternative in alternatives {
            if let range = rangeExpansion(alternative) {
                for variant in range where !variants.contains(variant) { variants.append(variant) }
                continue
            }
            let tokens = alternative.split(separator: "-", omittingEmptySubsequences: true)
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            guard let variant = canonicalTokens(tokens), !variants.contains(variant) else { continue }
            variants.append(variant)
        }
        return variants
    }

    static func mentionedKeyVariants(in text: String) -> [[String]] {
        let normalized = text
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
        let pattern = "(?:Fn|Control|Option|Shift|Command)(?:(?:-)(?:Fn|Control|Option|Shift|Command))*-(?:空格键|Delete|Return|Esc|Tab|F\\d{1,2}|上箭头键?|下箭头键?|左箭头键?|右箭头键?|[A-Za-z0-9])"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = normalized as NSString
        var variants = [[String]]()
        for match in regex.matches(in: normalized, range: NSRange(location: 0, length: ns.length)) {
            let combo = ns.substring(with: match.range)
            for variant in parseComboVariants(combo) where !variants.contains(variant) {
                variants.append(variant)
            }
        }
        return variants
    }

    static func expandProjectKeys(_ keys: [String]) -> [[String]]? {
        if let rangeIndex = keys.firstIndex(where: { $0.contains("…") }) {
            let components = keys[rangeIndex].components(separatedBy: "…")
            guard components.count == 2, let low = Int(components[0]), let high = Int(components[1]), low <= high else {
                return nil
            }
            var variants = [[String]]()
            for value in low...high {
                var expanded = keys
                expanded[rangeIndex] = String(value)
                guard let variant = canonicalTokens(expanded), !variants.contains(variant) else { continue }
                variants.append(variant)
            }
            return variants
        }
        guard let variant = canonicalTokens(keys) else { return nil }
        return [variant]
    }

    static func loadSnapshot(at url: URL) throws -> OfficialSnapshot {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(OfficialSnapshot.self, from: data)
    }

    static func keySet(for source: OfficialSource) -> Set<[String]> {
        var keys = Set<[String]>()
        for shortcut in source.shortcuts {
            for variant in shortcut.keys { keys.insert(variant) }
            for variant in shortcut.mentionedKeys ?? [] { keys.insert(variant) }
        }
        return keys
    }

    static func verify(categories: [ShortcutCategory], snapshot: OfficialSnapshot) -> OfficialVerificationReport {
        let sourcesByID = Dictionary(uniqueKeysWithValues: snapshot.sources.map { ($0.id, $0) })
        let keySets = Dictionary(uniqueKeysWithValues: snapshot.sources.map { ($0.id, keySet(for: $0)) })
        var referenced = [String: [String]]()

        let allShortcuts = categories.flatMap(\.shortcuts)
        var issues = [OfficialVerificationIssue]()
        var verified = 0

        for shortcut in allShortcuts {
            let sourceID = shortcut.officialSource
            let expectedPrefix = "official source \"\(sourceID)\""

            guard let source = sourcesByID[sourceID] else {
                issues.append(.init(shortcutID: shortcut.id, message: "missing \(expectedPrefix)"))
                continue
            }
            guard !source.shortcuts.isEmpty else {
                issues.append(.init(shortcutID: shortcut.id, message: "\(expectedPrefix) has no shortcuts"))
                continue
            }
            guard let variants = expandProjectKeys(shortcut.keys), !variants.isEmpty else {
                issues.append(.init(shortcutID: shortcut.id, message: "cannot normalize project keys \(shortcut.keys)"))
                continue
            }
            let available = keySets[sourceID] ?? []
            let missing = variants.filter { !available.contains($0) }
            if missing.isEmpty {
                verified += 1
                referenced[sourceID, default: []].append(shortcut.id)
            } else {
                let description = missing.map { $0.joined(separator: " ") }.joined(separator: ", ")
                issues.append(.init(shortcutID: shortcut.id, message: "keys [\(description)] not found in \(expectedPrefix)"))
            }
        }

        let summaries = snapshot.sources.map {
            OfficialSourceSummary(
                id: $0.id,
                shortcutCount: $0.shortcuts.count,
                keyCount: keySets[$0.id]?.count ?? 0,
                referencedBy: referenced[$0.id] ?? []
            )
        }

        return OfficialVerificationReport(
            shortcutCount: allShortcuts.count,
            verifiedCount: verified,
            issues: issues,
            sources: summaries
        )
    }
}
