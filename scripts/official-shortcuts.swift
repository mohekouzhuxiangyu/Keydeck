import Foundation

struct OfficialSourceSpec {
    enum Parser {
        case supportList
        case safariGuide
        case captureProse(derivedClipboard: Bool)
        case renameHelp
        case functionKeysGuide
    }

    let id: String
    let title: String
    let url: String
    let parser: Parser
    let minimumEntries: Int
}

let sourceSpecs: [OfficialSourceSpec] = [
    .init(
        id: "102650",
        title: "Mac 键盘快捷键",
        url: "https://support.apple.com/zh-cn/102650",
        parser: .supportList,
        minimumEntries: 150
    ),
    .init(
        id: "safari",
        title: "Safari 浏览器键盘快捷键和手势",
        url: "https://support.apple.com/zh-cn/guide/safari/cpsh003/mac",
        parser: .safariGuide,
        minimumEntries: 20
    ),
    .init(
        id: "102646",
        title: "在 Mac 上截屏",
        url: "https://support.apple.com/zh-cn/102646",
        parser: .captureProse(derivedClipboard: true),
        minimumEntries: 4
    ),
    .init(
        id: "102618",
        title: "如何在 Mac 上录屏",
        url: "https://support.apple.com/zh-cn/102618",
        parser: .captureProse(derivedClipboard: false),
        minimumEntries: 2
    ),
    .init(
        id: "mchlp1144",
        title: "在 Mac 上给文件、文件夹和磁盘重新命名",
        url: "https://support.apple.com/zh-cn/guide/mac-help/mchlp1144/mac",
        parser: .renameHelp,
        minimumEntries: 1
    ),
    .init(
        id: "apdab672d5e9",
        title: "适用于 MacBook Pro 的妙控键盘",
        url: "https://support.apple.com/zh-cn/guide/macbook-pro/apdab672d5e9/mac",
        parser: .functionKeysGuide,
        minimumEntries: 5
    )
]

enum CLIError: Error, CustomStringConvertible {
    case message(String)

    var description: String {
        switch self {
        case .message(let text): return text
        }
    }
}

let projectRoot: URL = {
    if let env = ProcessInfo.processInfo.environment["KEYDECK_ROOT"], !env.isEmpty {
        return URL(fileURLWithPath: env)
    }
    return URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
}()

let snapshotURL = projectRoot.appendingPathComponent(OfficialData.snapshotRelativePath)

func regex(_ pattern: String, options: NSRegularExpression.Options = [.dotMatchesLineSeparators]) -> NSRegularExpression {
    // Patterns are fixed literals maintained in this script.
    try! NSRegularExpression(pattern: pattern, options: options)
}

func matches(_ regex: NSRegularExpression, in text: String) -> [NSTextCheckingResult] {
    let ns = text as NSString
    return regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
}

func decodeEntities(_ input: String) -> String {
    var text = input
    let named: [(String, String)] = [
        ("&ldquo;", "“"), ("&rdquo;", "”"), ("&lsquo;", "‘"), ("&rsquo;", "’"),
        ("&ndash;", "–"), ("&mdash;", "—"), ("&hellip;", "…"), ("&nbsp;", " "),
        ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'")
    ]
    for (entity, replacement) in named {
        text = text.replacingOccurrences(of: entity, with: replacement)
    }
    let numeric = regex("&#(?:x([0-9A-Fa-f]+)|([0-9]+));")
    let source = text as NSString
    let found = numeric.matches(in: text, range: NSRange(location: 0, length: source.length))
    for match in found.reversed() {
        let hex = match.range(at: 1).location != NSNotFound ? source.substring(with: match.range(at: 1)) : nil
        let dec = match.range(at: 2).location != NSNotFound ? source.substring(with: match.range(at: 2)) : nil
        let value = hex.flatMap { UInt32($0, radix: 16) } ?? dec.flatMap { UInt32($0) }
        guard let value, let scalar = UnicodeScalar(value) else { continue }
        text = (text as NSString).replacingCharacters(in: match.range, with: String(scalar))
    }
    return text
}

func cleanText(_ html: String) -> String {
    var text = html
    text = text.replacingOccurrences(of: "<(script|style)[^>]*>.*?</\\1>", with: " ", options: [.regularExpression, .caseInsensitive])
    text = text.replacingOccurrences(of: "</(p|li|tr|td|th|h[1-6]|div)>", with: " ", options: [.regularExpression, .caseInsensitive])
    text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: [.regularExpression])
    text = decodeEntities(text)
    return text.replacingOccurrences(of: "\\s+", with: " ", options: [.regularExpression])
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

func firstCapture(_ regex: NSRegularExpression, in text: String, group: Int = 1) -> String? {
    guard let match = matches(regex, in: text).first, match.numberOfRanges > group else { return nil }
    let range = match.range(at: group)
    guard range.location != NSNotFound else { return nil }
    return (text as NSString).substring(with: range)
}

func extractPageTitle(_ html: String) -> String? {
    firstCapture(regex("<h1[^>]*>(.*?)</h1>"), in: html).map(cleanText).flatMap { $0.isEmpty ? nil : $0 }
}

func extractPublishedDate(_ html: String) -> String? {
    guard let raw = firstCapture(regex("publish_date:\\s*\"(\\d{8})\""), in: html), raw.count == 8 else { return nil }
    let month = raw.prefix(2)
    let day = raw.dropFirst(2).prefix(2)
    let year = raw.suffix(4)
    return "\(year)-\(month)-\(day)"
}

func trimComboPunctuation(_ text: String) -> String {
    text.trimmingCharacters(in: CharacterSet(charactersIn: "：: \t\n"))
}

func parseSupportList(_ html: String) -> [OfficialShortcut] {
    let wantedSections: Set<String> = ["copy", "sleep", "finder", "text", "accessibility"]
    let sectionRegex = regex("<h2 id=\"([^\"]+)\"[^>]*>(.*?)</h2>(.*?)(?=<h2|$)")
    let itemRegex = regex("<li[^>]*class=\"gb-list_item\"[^>]*>(.*?)</li>")
    let boldRegex = regex("<b[^>]*>(.*?)</b>")

    var shortcuts = [OfficialShortcut]()
    for sectionMatch in matches(sectionRegex, in: html) {
        let ns = html as NSString
        let sectionID = ns.substring(with: sectionMatch.range(at: 1))
        guard wantedSections.contains(sectionID) else { continue }
        let sectionTitle = cleanText(ns.substring(with: sectionMatch.range(at: 2)))
        let body = ns.substring(with: sectionMatch.range(at: 3))
        let bodyNS = body as NSString

        for itemMatch in matches(itemRegex, in: body) {
            let itemHTML = bodyNS.substring(with: itemMatch.range(at: 1))
            let itemNS = itemHTML as NSString
            let boldMatches = matches(boldRegex, in: itemHTML)
            guard !boldMatches.isEmpty, let lastBold = boldMatches.last else { continue }

            let combos = boldMatches.map {
                trimComboPunctuation(cleanText(itemNS.substring(with: $0.range(at: 1))))
            }.filter { !$0.isEmpty }
            guard !combos.isEmpty else { continue }

            let description = trimComboPunctuation(cleanText(itemNS.substring(from: lastBold.range.location + lastBold.range.length)))
            let combo = combos.joined(separator: " 或 ")
            var keys = [[String]]()
            for part in combos {
                for variant in OfficialData.parseComboVariants(part) where !keys.contains(variant) {
                    keys.append(variant)
                }
            }
            let mentioned = OfficialData.mentionedKeyVariants(in: description).filter { !keys.contains($0) }
            shortcuts.append(OfficialShortcut(
                section: sectionTitle,
                combo: combo,
                keys: keys,
                description: description.isEmpty ? combo : description,
                mentionedKeys: mentioned.isEmpty ? nil : mentioned
            ))
        }
    }
    return shortcuts
}

func looksLikeKeyboardShortcut(_ text: String) -> Bool {
    let rejected = ["点按", "拖移", "拖动", "轻扫", "连按", "按住", "用力点按"]
    if rejected.contains(where: { text.contains($0) }) { return false }
    let required = regex("(Command|Control|Option|Shift|Fn|Esc|Tab|Return|空格键|箭头键)")
    return required.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)) != nil
}

func parseSafariGuide(_ html: String) -> [OfficialShortcut] {
    let headingRegex = regex("<h2[^>]*>(.*?)</h2>")
    let rowRegex = regex("<tr[^>]*>(.*?)</tr>")
    let cellRegex = regex("<t[dh][^>]*>(.*?)</t[dh]>")
    let headings = matches(headingRegex, in: html)
    let htmlNS = html as NSString

    var shortcuts = [OfficialShortcut]()
    for (index, heading) in headings.enumerated() {
        let sectionTitle = cleanText(htmlNS.substring(with: heading.range(at: 1)))
        let bodyStart = heading.range.location + heading.range.length
        let bodyEnd = index + 1 < headings.count ? headings[index + 1].range.location : htmlNS.length
        guard bodyEnd > bodyStart else { continue }
        let body = htmlNS.substring(with: NSRange(location: bodyStart, length: bodyEnd - bodyStart))
        let bodyNS = body as NSString

        for row in matches(rowRegex, in: body) {
            let rowHTML = bodyNS.substring(with: row.range(at: 1))
            let cells = matches(cellRegex, in: rowHTML).map {
                cleanText((rowHTML as NSString).substring(with: $0.range(at: 1)))
            }
            guard cells.count >= 2 else { continue }
            let operation = cells[0]
            let combo = cells[1]
            guard !operation.isEmpty, looksLikeKeyboardShortcut(combo) else { continue }
            let keys = OfficialData.parseComboVariants(combo)
            guard !keys.isEmpty else { continue }
            let mentioned = OfficialData.mentionedKeyVariants(in: operation).filter { !keys.contains($0) }
            shortcuts.append(OfficialShortcut(
                section: sectionTitle,
                combo: combo,
                keys: keys,
                description: operation,
                mentionedKeys: mentioned.isEmpty ? nil : mentioned
            ))
        }
    }
    return shortcuts
}

func transformChineseKeyEnumeration(_ text: String) -> String {
    let pattern = regex("((?:Shift|Control|Option|Command)(?:、(?:Shift|Control|Option|Command))+)\\s*和\\s*([A-Za-z0-9]+)")
    let ns = text as NSString
    var result = text
    for match in pattern.matches(in: text, range: NSRange(location: 0, length: ns.length)).reversed() {
        let prefix = ns.substring(with: match.range(at: 1)).replacingOccurrences(of: "、", with: "-")
        let key = ns.substring(with: match.range(at: 2))
        result = (result as NSString).replacingCharacters(in: match.range, with: "\(prefix)-\(key)")
    }
    return result
}

func extractEnglishCombos(from text: String) -> [String] {
    let normalized = text
        .replacingOccurrences(of: "–", with: "-")
        .replacingOccurrences(of: "—", with: "-")
    let pattern = regex("(?:Fn|Control|Option|Shift|Command)(?:(?:-)(?:Fn|Control|Option|Shift|Command))*-(?:空格键|Delete|Return|Esc|Tab|F\\d{1,2}|[A-Za-z0-9])")
    let ns = normalized as NSString
    var combos = [String]()
    for match in pattern.matches(in: normalized, range: NSRange(location: 0, length: ns.length)) {
        let combo = ns.substring(with: match.range)
        if !combos.contains(combo) { combos.append(combo) }
    }
    return combos
}

func parseCaptureProse(_ html: String, derivedClipboard: Bool) -> [OfficialShortcut] {
    let headingRegex = regex("<h2[^>]*>(.*?)</h2>")
    let blockRegex = regex("<(?:p|li)[^>]*>(.*?)</(?:p|li)>")
    let headings = matches(headingRegex, in: html)
    let htmlNS = html as NSString
    var shortcuts = [OfficialShortcut]()
    var allTexts = [String]()

    func appendSection(_ sectionTitle: String, body: String) {
        let bodyNS = body as NSString
        let texts = matches(blockRegex, in: body).map {
            cleanText(bodyNS.substring(with: $0.range(at: 1)))
        }.filter { !$0.isEmpty }
        allTexts.append(contentsOf: texts)

        var found = [(combo: String, description: String)]()
        for text in texts {
            let transformed = transformChineseKeyEnumeration(text)
            for combo in extractEnglishCombos(from: transformed) where !found.contains(where: { $0.combo == combo }) {
                found.append((combo, text))
            }
        }
        for item in found {
            let keys = OfficialData.parseComboVariants(item.combo)
            guard !keys.isEmpty else { continue }
            shortcuts.append(OfficialShortcut(
                section: sectionTitle,
                combo: item.combo,
                keys: keys,
                description: item.description,
                mentionedKeys: nil
            ))
        }
    }

    for (index, heading) in headings.enumerated() {
        let sectionTitle = cleanText(htmlNS.substring(with: heading.range(at: 1)))
        let bodyStart = heading.range.location + heading.range.length
        let bodyEnd = index + 1 < headings.count ? headings[index + 1].range.location : htmlNS.length
        guard bodyEnd > bodyStart else { continue }
        appendSection(sectionTitle, body: htmlNS.substring(with: NSRange(location: bodyStart, length: bodyEnd - bodyStart)))
    }

    if derivedClipboard, let sentence = allTexts.first(where: { $0.contains("用于截屏的其他按键") }) {
        let variants = ["3", "4", "5"].compactMap { OfficialData.canonicalTokens(["⌃", "⇧", "⌘", $0]) }
        shortcuts.append(OfficialShortcut(
            section: "查找截屏",
            combo: "Control + 截屏组合键（Shift-Command-3/4/5）",
            keys: variants,
            description: sentence,
            mentionedKeys: nil
        ))
    }
    return shortcuts
}

func parseRenameHelp(_ html: String) -> [OfficialShortcut] {
    let text = cleanText(html)
    let sentenceRegex = regex("[^。]*按下 Return 键[^。]*。")
    guard var sentence = firstCapture(sentenceRegex, in: text, group: 0), text.contains("重新命名") else {
        return []
    }
    if let range = sentence.range(of: "在 Mac 上") {
        sentence = String(sentence[range.lowerBound...])
    }
    sentence = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
    let keys = OfficialData.parseComboVariants("Return")
    guard !keys.isEmpty else { return [] }
    return [OfficialShortcut(
        section: "给一个项目重新命名",
        combo: "Return",
        keys: keys,
        description: sentence,
        mentionedKeys: nil
    )]
}

func parseFunctionKeysGuide(_ html: String) -> [OfficialShortcut] {
    let rowRegex = regex("<tr[^>]*>(.*?)</tr>")
    let cellRegex = regex("<t[dh][^>]*>(.*?)</t[dh]>")
    let functionPattern = regex("^(.*?)[（(]((?:F\\d{1,2})(?:、F\\d{1,2})*)[）)]$")
    var shortcuts = [OfficialShortcut]()

    for row in matches(rowRegex, in: html) {
        let rowNS = (html as NSString).substring(with: row.range(at: 1)) as NSString
        let cells = matches(cellRegex, in: rowNS as String).map {
            cleanText(rowNS.substring(with: $0.range(at: 1)))
        }
        guard cells.count >= 2 else { continue }
        let header = cells[0]
        let headerNS = header as NSString
        guard let match = functionPattern.firstMatch(in: header, range: NSRange(location: 0, length: headerNS.length)) else {
            continue
        }
        let name = headerNS.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
        let keyList = headerNS.substring(with: match.range(at: 2))
            .components(separatedBy: "、")
        let keys = keyList.compactMap { OfficialData.canonicalTokens([$0]) }
        guard !name.isEmpty, !keys.isEmpty else { continue }
        shortcuts.append(OfficialShortcut(
            section: "功能键",
            combo: header,
            keys: keys,
            description: cells[1].isEmpty ? header : cells[1],
            mentionedKeys: nil
        ))
    }
    return shortcuts
}

func fetchHTML(_ urlString: String, attempts: Int = 4) async throws -> String {
    guard let url = URL(string: urlString) else {
        throw CLIError.message("Invalid URL: \(urlString)")
    }
    var request = URLRequest(url: url)
    request.timeoutInterval = 40
    request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 KeydeckOfficialDataUpdater", forHTTPHeaderField: "User-Agent")
    request.setValue("zh-CN,zh;q=0.9", forHTTPHeaderField: "Accept-Language")

    var lastError: String = "unknown error"
    for attempt in 1...attempts {
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 200, let html = String(data: data, encoding: .utf8), html.count > 5000 {
                return html
            }
            lastError = "HTTP \(status)"
        } catch {
            lastError = error.localizedDescription
        }
        if attempt < attempts {
            let seconds = UInt64(attempt * 2)
            FileHandle.standardError.write(Data("… retry \(attempt) for \(urlString) (\(lastError))\n".utf8))
            try await Task.sleep(nanoseconds: seconds * 1_000_000_000)
        }
    }
    throw CLIError.message("Failed to fetch \(urlString): \(lastError)")
}

func parseSource(_ spec: OfficialSourceSpec, html: String) throws -> OfficialSource {
    let shortcuts: [OfficialShortcut]
    switch spec.parser {
    case .supportList:
        shortcuts = parseSupportList(html)
    case .safariGuide:
        shortcuts = parseSafariGuide(html)
    case .captureProse(let derivedClipboard):
        shortcuts = parseCaptureProse(html, derivedClipboard: derivedClipboard)
    case .renameHelp:
        shortcuts = parseRenameHelp(html)
    case .functionKeysGuide:
        shortcuts = parseFunctionKeysGuide(html)
    }

    guard shortcuts.count >= spec.minimumEntries else {
        throw CLIError.message("Parser for \(spec.id) produced \(shortcuts.count) entries (expected at least \(spec.minimumEntries)); the official page layout may have changed.")
    }
    return OfficialSource(
        id: spec.id,
        title: extractPageTitle(html) ?? spec.title,
        url: spec.url,
        locale: "zh-CN",
        publisher: "Apple",
        version: nil,
        updated: extractPublishedDate(html),
        shortcuts: shortcuts
    )
}

func todayString() -> String {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "UTC")
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: Date())
}

func prettyJSON(_ snapshot: OfficialSnapshot) throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    return try encoder.encode(snapshot) + Data("\n".utf8)
}

func printVerification(_ report: OfficialVerificationReport) {
    print("Catalog consistency: \(report.verifiedCount)/\(report.shortcutCount) shortcuts matched official Apple sources")
    for source in report.sources {
        let uniqueRefs = Array(Set(source.referencedBy)).sorted()
        let refText = uniqueRefs.isEmpty ? "0 curated" : "\(uniqueRefs.count) curated (\(uniqueRefs.joined(separator: ", ")))"
        print("  - \(source.id): \(source.shortcutCount) official entries, \(source.keyCount) key combos, \(refText)")
    }
    if report.issues.isEmpty {
        print("✓ All catalog shortcuts are backed by the official snapshot")
    } else {
        print("✗ \(report.issues.count) catalog issue(s):")
        for issue in report.issues {
            print("  - \(issue)")
        }
    }
}

func runVerify() throws {
    guard FileManager.default.fileExists(atPath: snapshotURL.path) else {
        throw CLIError.message("Snapshot not found at \(snapshotURL.path). Run `update` first.")
    }
    let snapshot = try OfficialData.loadSnapshot(at: snapshotURL)
    print("Official snapshot: \(snapshot.sources.count) sources, \(snapshot.sources.reduce(0) { $0 + $1.shortcuts.count }) entries, generated \(snapshot.generatedAt)")
    for source in snapshot.sources {
        let updated = source.updated.map { "updated \($0)" } ?? "update date unknown"
        print("  - [\(source.id)] \(source.title) — \(source.url) (\(updated))")
    }
    let report = OfficialData.verify(categories: ShortcutCatalog.categories, snapshot: snapshot)
    printVerification(report)
    if !report.isValid { throw CLIError.message("Official snapshot verification failed") }
}

struct SnapshotDiff {
    var added = [String]()
    var removed = [String]()
    var changed = [String]()
    var metadata = [String]()
    var isEmpty: Bool { added.isEmpty && removed.isEmpty && changed.isEmpty && metadata.isEmpty }
}

func diffSnapshots(old: OfficialSnapshot, new: OfficialSnapshot) -> SnapshotDiff {
    var diff = SnapshotDiff()
    let oldSources = Dictionary(uniqueKeysWithValues: old.sources.map { ($0.id, $0) })
    let newSources = Dictionary(uniqueKeysWithValues: new.sources.map { ($0.id, $0) })

    for source in new.sources {
        guard let previous = oldSources[source.id] else {
            diff.metadata.append("new source \(source.id) (\(source.shortcuts.count) entries)")
            continue
        }
        if previous.title != source.title { diff.metadata.append("\(source.id) title: \(previous.title) → \(source.title)") }
        if previous.url != source.url { diff.metadata.append("\(source.id) url: \(previous.url) → \(source.url)") }
        if previous.updated != source.updated { diff.metadata.append("\(source.id) updated: \(previous.updated ?? "nil") → \(source.updated ?? "nil")") }

        let oldEntries = Dictionary(uniqueKeysWithValues: previous.shortcuts.map { ("\($0.section)|\($0.combo)", $0) })
        let newEntries = Dictionary(uniqueKeysWithValues: source.shortcuts.map { ("\($0.section)|\($0.combo)", $0) })
        for key in newEntries.keys.sorted() where oldEntries[key] == nil {
            diff.added.append("\(source.id): \(key)")
        }
        for key in oldEntries.keys.sorted() where newEntries[key] == nil {
            diff.removed.append("\(source.id): \(key)")
        }
        for key in newEntries.keys.sorted() {
            guard let oldEntry = oldEntries[key], let newEntry = newEntries[key] else { continue }
            if oldEntry.keys != newEntry.keys || oldEntry.description != newEntry.description || oldEntry.mentionedKeys != newEntry.mentionedKeys {
                diff.changed.append("\(source.id): \(key)")
            }
        }
    }
    for source in old.sources where newSources[source.id] == nil {
        diff.metadata.append("removed source \(source.id)")
    }
    return diff
}

func printDiff(_ diff: SnapshotDiff) {
    if diff.isEmpty {
        print("Official snapshot unchanged")
        return
    }
    func printList(_ title: String, _ items: [String]) {
        guard !items.isEmpty else { return }
        print("  \(title) (\(items.count)):")
        for item in items.prefix(15) { print("    - \(item)") }
        if items.count > 15 { print("    … and \(items.count - 15) more") }
    }
    print("Official snapshot changes:")
    printList("Metadata", diff.metadata)
    printList("Added", diff.added)
    printList("Removed", diff.removed)
    printList("Changed", diff.changed)
}

func runUpdate() async throws {
    var previous: OfficialSnapshot?
    if FileManager.default.fileExists(atPath: snapshotURL.path) {
        previous = try? OfficialData.loadSnapshot(at: snapshotURL)
    }

    var sources = [OfficialSource]()
    for spec in sourceSpecs {
        print("→ Fetching \(spec.id): \(spec.url)")
        let html = try await fetchHTML(spec.url)
        let source = try parseSource(spec, html: html)
        print("  parsed \(source.shortcuts.count) entries\(source.updated.map { " (updated \($0))" } ?? "")")
        sources.append(source)
    }

    let snapshot = OfficialSnapshot(schemaVersion: 1, generatedAt: todayString(), sources: sources)
    if let previous {
        printDiff(diffSnapshots(old: previous, new: snapshot))
    }
    try FileManager.default.createDirectory(at: snapshotURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try prettyJSON(snapshot).write(to: snapshotURL, options: .atomic)
    print("✓ Wrote \(snapshotURL.path)")

    let report = OfficialData.verify(categories: ShortcutCatalog.categories, snapshot: snapshot)
    printVerification(report)
    if !report.isValid {
        throw CLIError.message("Catalog needs updating after refreshing the official snapshot. Fix the listed shortcuts, then run `verify`.")
    }
}

@main
struct OfficialShortcutsCLI {
    static func main() async {
        let command = CommandLine.arguments.dropFirst().first ?? "verify"
        do {
            switch command {
            case "verify":
                try runVerify()
            case "update":
                try await runUpdate()
            case "-h", "--help", "help":
                print("""
                Usage: official-shortcuts [verify|update]

                  verify  Check every catalog shortcut against Data/official_shortcuts.json (offline).
                  update  Fetch the official Apple pages, rewrite the snapshot, show what changed,
                          then verify the catalog against the refreshed snapshot.
                """)
            default:
                throw CLIError.message("Unknown command \"\(command)\". Use `verify` or `update`.")
            }
        } catch {
            FileHandle.standardError.write(Data("✗ \(error)\n".utf8))
            exit(1)
        }
    }
}
