import Foundation

/// Small, bundled prefix dictionary. Offline completion and conservative spelling suggestions.
enum WordSuggestions {
    static let words = [
        "բարև", "բարեւ", "բարի", "բարեկամ", "բարեկամություն",
        "շնորհակալություն", "շնորհակալութիւն", "շնորհավոր", "շնորհաւոր", "շնորհք",
        "հայերեն", "հայերէն", "Հայաստան", "հայկական", "Երևան", "Երեւան",
        "այո", "ոչ", "իհարկե", "խնդրում", "ներողություն", "ներողութիւն",
        "ողջույն", "ողջոյն", "ինչպես", "ինչպէս", "լավ", "լաւ", "շատ",
        "այսօր", "վաղը", "երեկ", "երեկո", "առավոտ", "գիշեր", "հիմա",
        "աշխատանք", "աշխատում", "ժամանակ", "հանդիպում", "հեռախոս", "ընկեր",
        "ընտանիք", "տուն", "սիրում", "սիրելի", "հաջողություն", "հաջողութիւն",
        "կարող", "կարողություն", "պատասխան", "նամակ", "հարց", "գրել", "ուղարկել",
        "մայր", "մայրիկ", "մայրական", "մայրաքաղաք", "մայրենի", "մայրանալ", "մայրություն",
        "հայր", "հայրիկ", "հայրենիք", "հայրական", "մարդ", "մարդիկ", "մարդկային", "աշխարհ", "աշխարհում",
        "բարություն", "բարությամբ", "բարեկամներ", "գեղեցիկ", "գեղեցկություն", "գիտեմ", "գիտես", "գիտենք", "գիտություն",
        "ուզում", "ուզում եմ", "ուզել", "ուզեց", "ուզում", "հասկանում", "հասկանալ", "հասկացա", "հասկանալի",
        "գնալ", "գնում", "գնացի", "գալ", "գալիս", "եկել", "եկանք", "տեսնել", "տեսնում", "տեսանք",
        "ասել", "ասում", "ասացի", "ասաց", "անել", "անում", "արեցի", "արել", "լինել", "լինում", "եղել",
        "կարդալ", "կարդում", "գրում", "գրեցի", "գրված", "սովորել", "սովորում", "դպրոց", "ուսուցիչ", "ուսանող",
        "համալսարան", "գիրք", "գրքեր", "բառ", "բառեր", "բառարան", "լեզու", "լեզուներ", "խոսել", "խոսում",
        "հարցեր", "հարցնել", "պատասխանել", "պատասխանում", "ընկերներ", "ընկերուհի", "ընկերություն",
        "երեխա", "երեխաներ", "եղբայր", "քույր", "տատիկ", "պապիկ", "սեր", "սիրել", "սիրում", "սիրուն",
        "ուրախ", "ուրախություն", "երջանիկ", "երջանկություն", "հաճելի", "հետաքրքիր", "հետաքրքրություն",
        "լավագույն", "լավացել", "վատ", "ճիշտ", "սխալ", "նոր", "հին", "մեծ", "փոքր", "երկար", "կարճ",
        "առաջ", "առաջին", "հետո", "հետեւ", "հետևել", "միշտ", "երբեք", "երբեմն", "արդեն", "դեռ",
        "որտեղ", "երբ", "ինչու", "ինչ", "ով", "որ", "որը", "որոնք", "որովհետև", "եթե", "նույնիսկ",
        "այստեղ", "այնտեղ", "այդպես", "այսպես", "այդ", "այս", "այն", "բոլոր", "ամեն", "միայն",
        "պետք", "պետք է", "կարելի", "կարողանալ", "հնարավոր", "հնարավորություն", "անհրաժեշտ",
        "առավոտյան", "երեկոյան", "օր", "օրեր", "շաբաթ", "ամիս", "տարի", "տարիներ", "րոպե", "ժամ",
        "քաղաք", "գյուղ", "փողոց", "ճանապարհ", "մեքենա", "ավտոբուս", "խանութ", "գումար", "փող",
        "հաց", "ջուր", "սուրճ", "թեյ", "ուտել", "խմել", "պատրաստել", "հանգիստ", "հանգստանալ",
        "աշխատել", "աշխատող", "գործ", "գործընկեր", "համակարգիչ", "ծրագիր", "ծրագրավորում", "հաղորդագրություն",
        "հաղորդագրություններ", "համար", "մասին", "հետ", "առանց", "մինչև", "միջոցով", "կյանք", "առողջություն",
        "բարի օր", "հաջորդ", "նախորդ", "սկսել", "ավարտել", "սպասել", "օգնել", "օգնություն", "ներողություն",
        "հարգանք", "հարգելի", "անուն", "ազգանուն", "հիշել", "մոռանալ", "գտնել", "փնտրել", "բացել", "փակել"
    ]

    static func currentPrefix(in context: String?) -> String {
        guard let context else { return "" }
        let reversed = context.reversed().prefix(48).prefix { character in
            character.unicodeScalars.allSatisfy { CharacterSet.letters.contains($0) }
        }
        return String(reversed.reversed())
    }

    static func matches(in context: String?, limit: Int = 3) -> [String] {
        let prefix = currentPrefix(in: context)
        guard prefix.count >= 2, limit > 0 else { return [] }
        return words.filter { $0.lowercased().hasPrefix(prefix.lowercased()) }
            .prefix(limit).map { word in
                if prefix == prefix.uppercased() { return word.uppercased() }
                if let first = prefix.first,
                   String(first) == String(first).uppercased() {
                    return String(word.prefix(1)).uppercased() + String(word.dropFirst())
                }
                return word
            }
    }

    /// Insert only the missing suffix; do not delete or replace the user's prefix.
    static func suffix(for candidate: String, context: String?) -> String? {
        let prefix = currentPrefix(in: context)
        guard prefix.count >= 2, candidate.lowercased().hasPrefix(prefix.lowercased()) else {
            return nil
        }
        return String(candidate.dropFirst(prefix.count)) + " "
    }
    static func isArmenianWord(_ word: String) -> Bool {
        !word.isEmpty && word.unicodeScalars.allSatisfy { (0x0531...0x0587).contains($0.value) && CharacterSet.letters.contains($0) }
    }

    private static let common = Array(Set(words.filter(isArmenianWord).map { $0.lowercased() })).sorted()
    private static let commonSet = Set(common)
    private static let alphabet = Array("աբգդեզէըթժիլխծկհձղճմյնշոչպջռսվտրցւփքօֆև")
    // The second source is a frequency-ranked wordlist generated at build time.
    // Keep only the most useful ranks to bound memory in the keyboard extension.
    private static let frequency: [String: Int] = {
        guard let url = Bundle.main.url(forResource: "ArmenianFrequency", withExtension: "txt"),
              let data = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var result: [String: Int] = [:]
        for (index, line) in data.split(whereSeparator: \.isNewline).prefix(120000).enumerated() {
            let word = String(line)
            if isArmenianWord(word) { result[word] = index + 1 }
        }
        return result
    }()
    private static let lexicon: [String] = {
        guard let url = Bundle.main.url(forResource: "ArmenianWords", withExtension: "txt"),
              let data = try? String(contentsOf: url, encoding: .utf8) else { return common }
        return Array(Set(common + data.split(whereSeparator: \.isNewline).map { String($0).lowercased() }.filter(isArmenianWord))).sorted()
    }()
    private static let known = Set(lexicon)
    // Precompute frequent short-prefix suggestions off the input path.
    private static let shortPrefixes: [String: [String]] = {
        var table: [String: [String]] = [:]
        for word in frequency.keys.sorted(by: preferred) {
            for length in 1...min(3, word.count) {
                let prefix = String(word.prefix(length))
                if table[prefix, default: []].count < 8 { table[prefix, default: []].append(word) }
            }
        }
        return table
    }()
    static var vocabularyCount: Int { lexicon.count }
    static func warmUp() { _ = known.count; _ = shortPrefixes.count; _ = corpusNext.count }
    private static func preferred(_ a: String, _ b: String) -> Bool {
        let ar = frequency[a] ?? Int.max, br = frequency[b] ?? Int.max
        if ar != br { return ar < br }
        if commonSet.contains(a) != commonSet.contains(b) { return commonSet.contains(a) }
        return a.count == b.count ? a < b : a.count < b.count
    }

    private static func completions(_ prefix: String) -> [String] {
        var lo = 0, hi = lexicon.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if lexicon[mid] < prefix { lo = mid + 1 } else { hi = mid }
        }
        let curated = common.filter { $0.hasPrefix(prefix) }
        let extra = lexicon.dropFirst(lo).prefix { $0.hasPrefix(prefix) }
        let ranked = prefix.count <= 3 ? (shortPrefixes[prefix] ?? []) + Array(extra.prefix(80)) : Array(extra).sorted(by: preferred).prefix(12).map { $0 }
        var seen = Set<String>()
        return (curated + ranked).filter { seen.insert($0).inserted }.sorted(by: preferred)
    }

    private static func edits(_ word: String) -> [String] {
        let chars = Array(word)
        var result = Set<String>()
        func add(_ value: [Character]) {
            let candidate = String(value)
            if candidate != word && known.contains(candidate) { result.insert(candidate) }
        }
        for i in 0..<chars.count {
            var deleted = chars; deleted.remove(at: i); add(deleted)
            if i + 1 < chars.count { var swapped = chars; swapped.swapAt(i, i + 1); add(swapped) }
            for letter in alphabet { var replaced = chars; replaced[i] = letter; add(replaced) }
        }
        for i in 0...chars.count {
            for letter in alphabet { var inserted = chars; inserted.insert(letter, at: i); add(inserted) }
        }
        return result.sorted(by: preferred)
    }

    // One insertion, deletion, replacement or adjacent transposition.
    static func oneEdit(_ a: String, _ b: String) -> Bool {
        let x = Array(a), y = Array(b)
        guard abs(x.count - y.count) <= 1, x != y else { return false }
        if x.count == y.count {
            let differences = x.indices.filter { x[$0] != y[$0] }
            if differences.count == 1 { return true }
            guard differences.count == 2 else { return false }
            let i = differences[0], j = differences[1]
            return j == i + 1 && x[i] == y[j] && x[j] == y[i]
        }
        let shorter = x.count < y.count ? x : y
        let longer = x.count < y.count ? y : x
        var i = 0, j = 0, skipped = false
        while i < shorter.count && j < longer.count {
            if shorter[i] == longer[j] { i += 1; j += 1 }
            else if skipped { return false }
            else { skipped = true; j += 1 }
        }
        return true
    }

    // Auto-correct unambiguous transpositions and common one-edit mistakes.
    // Preserve valid words and prefixes, and leave ambiguous corrections manual.
    static func automaticCorrection(for prefix: String, learned: PersonalVocabulary = PersonalVocabulary()) -> String? {
        guard isArmenianWord(prefix), (4...32).contains(prefix.count) else { return nil }
        let lower = prefix.lowercased()
        guard !known.contains(lower), !learned.contains(lower), completions(lower).isEmpty else { return nil }
        let matches = edits(lower)
        guard let match = matches.first else { return nil }
        if matches.count > 1 {
            // A strong corpus-frequency gap may resolve an otherwise ambiguous typo.
            // Never select a rare word or an unknown-ranked alternative automatically.
            guard let firstRank = frequency[match], firstRank <= 1500,
                  let second = matches.dropFirst().first,
                  let secondRank = frequency[second], secondRank >= firstRank * 8 else { return nil }
        }
        // A transposition is especially likely to be a typing error. For other edits,
        // only auto-replace a common word; rare alternatives remain manual.
        let a = Array(lower), b = Array(match)
        let d = a.count == b.count ? a.indices.filter { a[$0] != b[$0] } : []
        let transposition = d.count == 2 && d[1] == d[0] + 1 && a[d[0]] == b[d[1]] && a[d[1]] == b[d[0]]
        guard transposition || commonSet.contains(match) || (frequency[match] ?? Int.max) <= 1500 else { return nil }
        if prefix == prefix.uppercased() { return match.uppercased() }
        if let first = prefix.first, String(first) == String(first).uppercased() {
            return String(match.prefix(1)).uppercased() + String(match.dropFirst())
        }
        return match
    }

    static func candidates(prefix: String, completion: Bool, spelling: Bool) -> [String] {
        guard isArmenianWord(prefix), prefix.count >= 1, prefix.count <= 32 else { return [] }
        let normalized = prefix.lowercased()
        var result: [String] = []
        if completion {
            result = completions(normalized)
        }
        // Never flag an unknown word as wrong: the local vocabulary is incomplete.
        if spelling && prefix.count >= 3 && !known.contains(normalized) && result.isEmpty {
            result = edits(normalized)
        }
        guard !result.isEmpty || completion else { return [] }
        if completion { result.insert(normalized, at: 0) }
        var seen = Set<String>()
        return result.filter { seen.insert($0).inserted }.prefix(3).map { word in
            if prefix == prefix.uppercased() { return word.uppercased() }
            if let first = prefix.first, String(first) == String(first).uppercased() {
                return String(word.prefix(1)).uppercased() + String(word.dropFirst())
            }
            return word
        }
    }
    // Curated everyday continuations, plus locally learned adjacent word pairs.
    private static let nextWords: [String: [String]] = [
        "բարի": ["լույս", "օր", "երեկո", "գիշեր"], "շնորհակալություն": ["շատ", "ամեն", "օգնության"],
        "ինչպես": ["ես", "եք", "կարող"], "ինչ": ["ես", "կա", "անենք"], "ես": ["եմ", "ուզում", "գիտեմ", "կարծում", "կարող"],
        "դու": ["ես", "գիտես", "կարող", "ուզում"], "մենք": ["ենք", "կարող", "պետք"], "ուզում": ["եմ", "ես", "ենք"],
        "պետք": ["է", "են"], "կարող": ["եմ", "ես", "եք", "ենք", "է"], "շատ": ["լավ", "ուրախ", "հաճելի"],
        "լավ": ["է", "եմ", "օր"], "հիմա": ["եմ", "կգամ", "կասեմ"], "վաղը": ["կգամ", "կհանդիպենք", "առավոտյան"],
        "շնորհավոր": ["ծնունդդ", "տոնդ", "նոր"], "բարև": ["ոնց", "ինչպես", "բոլորին"],
        "գնալու": ["եմ", "ես", "ենք"], "գալու": ["եմ", "ես", "ենք"], "հաճելի": ["օր", "երեկո"],
        "ոչ": ["մի", "ինչ"], "ամեն": ["ինչ", "օր", "անգամ"], "նոր": ["տարի", "օր", "աշխատանք"],
        "հաջող": ["օր", "աշխատանք"], "հանդիպման": ["վայր", "ժամանակ"], "խնդրում": ["եմ", "ենք"],
        "հասկանում": ["եմ", "ես", "եք"], "չեմ": ["գիտեմ", "ուզում", "կարող"], "մի": ["քիչ", "րոպե", "օր"],
        "այս": ["օր", "պահին", "մասին"], "այդ": ["պես", "մասին", "հարցը"], "գրեթե": ["բոլոր", "ամեն"],
        "շնորհիվ": ["քեզ", "ձեզ"], "կարծում": ["եմ", "ես", "ենք"], "համաձայն": ["եմ", "ենք"],
        "կապի": ["մեջ"], "ուշ": ["գիշեր", "երեկոյան"], "հետո": ["կխոսենք", "կտեսնենք"], "արի": ["գնանք", "խոսենք"]
    ]
    private static let corpusNext: [String: [String]] = {
        guard let url = Bundle.main.url(forResource: "ArmenianContext", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var table: [String: [String]] = [:]
        for line in text.split(whereSeparator: \.isNewline).prefix(75000) {
            let fields = line.split(separator: "\t")
            guard fields.count == 3 else { continue }
            let first = String(fields[0]), second = String(fields[1])
            guard isArmenianWord(first), isArmenianWord(second), table[first, default: []].count < 32 else { continue }
            table[first, default: []].append(second)
        }
        return table
    }()
    static func previousWord(in context: String?, prefix: String) -> String {
        guard let context, context.hasSuffix(prefix) else { return "" }
        let head = context.dropLast(prefix.count)
        guard head.last == " " else { return "" }
        let trimmed = head.dropLast()
        let word = currentPrefix(in: String(trimmed))
        return isArmenianWord(word) ? word.lowercased() : ""
    }
    static func displayCandidates(prefix: String, completion: Bool, spelling: Bool, correction: String?, learned: PersonalVocabulary = PersonalVocabulary(), previous: String = "") -> [String] {
        var base = candidates(prefix: prefix, completion: completion, spelling: spelling)
        if completion && (prefix.isEmpty || isArmenianWord(prefix)) {
            let lower = prefix.lowercased()
            let personal = learned.ranked(prefix: lower, previous: previous)
            let contextual = ((nextWords[previous.lowercased()] ?? []) + (corpusNext[previous.lowercased()] ?? [])).filter { $0.hasPrefix(lower) }
            let general = prefix.isEmpty ? ["ես", "դու", "բարև"] : base
            let original = prefix.isEmpty ? [] : [prefix]
            let variants = personal.filter { learned.isPreferred($0, after: previous) } + contextual + personal.filter { !learned.isPreferred($0, after: previous) } + general
            var seen = Set<String>()
            base = (original + variants.map { word in
                guard !prefix.isEmpty else { return word }
                if prefix == prefix.uppercased() { return word.uppercased() }
                if let first = prefix.first, String(first) == String(first).uppercased() { return String(word.prefix(1)).uppercased() + String(word.dropFirst()) }
                return word
            }).filter { seen.insert($0.lowercased()).inserted }.prefix(3).map { $0 }
        }
        guard let correction, correction != prefix else { return base }
        var seen = Set<String>()
        return ([prefix, correction] + base).filter { seen.insert($0).inserted }.prefix(3).map { $0 }
    }

}

/// Bounded on-device counts; no full sentences, no network, no timestamps or app identifiers.
struct PersonalVocabulary: Codable {
    static let storageKey = "haykeys.personalVocabulary.v1"
    private(set) var words: [String: Int] = [:]
    private(set) var pairs: [String: Int] = [:]
    static let popularThreshold = 10
    private static let wordLimit = 3000
    private static let pairLimit = 6000
    func contains(_ word: String) -> Bool { words[word.lowercased(), default: 0] > 0 }
    mutating func record(_ word: String, after previous: String = "") {
        let w = word.lowercased(), p = previous.lowercased()
        guard WordSuggestions.isArmenianWord(w), w.count <= 32 else { return }
        Self.increment(w, in: &words, limit: Self.wordLimit)
        if WordSuggestions.isArmenianWord(p), p.count <= 32 {
            Self.increment(p + " " + w, in: &pairs, limit: Self.pairLimit)
        }
    }
    private static func increment(_ key: String, in table: inout [String: Int], limit: Int) {
        if table[key] == nil && table.count >= limit,
           let victim = table.min(by: { $0.value == $1.value ? $0.key < $1.key : $0.value < $1.value })?.key { table.removeValue(forKey: victim) }
        table[key] = min(10000, table[key, default: 0] + 1)
    }
    func isPopular(_ word: String) -> Bool { words[word.lowercased(), default: 0] >= Self.popularThreshold }
    func isPreferred(_ word: String, after previous: String) -> Bool {
        isPopular(word) || pairs[previous.lowercased() + " " + word.lowercased(), default: 0] >= 2
    }
    func ranked(prefix: String, previous: String) -> [String] {
        let prefix = prefix.lowercased(), previous = previous.lowercased()
        let candidates = words.keys.filter { $0.hasPrefix(prefix) && (prefix.isEmpty || $0 != prefix) }
        func score(_ word: String) -> Int {
            let count = words[word, default: 0]
            let pairCount = pairs[previous + " " + word, default: 0]
            return count + 8 * pairCount + (count >= Self.popularThreshold ? 20 : 0)
        }
        return candidates.sorted { score($0) == score($1) ? $0 < $1 : score($0) > score($1) }.prefix(8).map { $0 }
    }
    static func load(from defaults: UserDefaults = .standard) -> Self {
        guard let data = defaults.data(forKey: storageKey), let value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return value
    }
    func save(to defaults: UserDefaults = .standard) { if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.storageKey) } }
}
