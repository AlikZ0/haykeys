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
    private static let lexicon: [String] = {
        guard let url = Bundle.main.url(forResource: "ArmenianWords", withExtension: "txt"),
              let data = try? String(contentsOf: url, encoding: .utf8) else { return common }
        return Array(Set(common + data.split(whereSeparator: \.isNewline).map { String($0).lowercased() }.filter(isArmenianWord))).sorted()
    }()
    private static let known = Set(lexicon)
    static var vocabularyCount: Int { lexicon.count }
    static func warmUp() { _ = known.count }

    private static func completions(_ prefix: String) -> [String] {
        var lo = 0, hi = lexicon.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if lexicon[mid] < prefix { lo = mid + 1 } else { hi = mid }
        }
        let preferred = common.filter { $0.hasPrefix(prefix) }
        let extra = lexicon.dropFirst(lo).prefix { $0.hasPrefix(prefix) }.prefix(80)
        var seen = Set<String>()
        return (preferred + Array(extra)).filter { seen.insert($0).inserted }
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
        return result.sorted { a, b in
            if commonSet.contains(a) != commonSet.contains(b) { return commonSet.contains(a) }
            return a < b
        }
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
    static func automaticCorrection(for prefix: String) -> String? {
        guard isArmenianWord(prefix), (4...32).contains(prefix.count) else { return nil }
        let lower = prefix.lowercased()
        guard !known.contains(lower), completions(lower).isEmpty else { return nil }
        let matches = edits(lower)
        guard matches.count == 1, let match = matches.first else { return nil }
        // A transposition is especially likely to be a typing error. For other edits,
        // only auto-replace a common word; rare alternatives remain manual.
        let a = Array(lower), b = Array(match)
        let d = a.count == b.count ? a.indices.filter { a[$0] != b[$0] } : []
        let transposition = d.count == 2 && d[1] == d[0] + 1 && a[d[0]] == b[d[1]] && a[d[1]] == b[d[0]]
        guard transposition || commonSet.contains(match) else { return nil }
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
            result = completions(normalized).sorted { a, b in
                if commonSet.contains(a) != commonSet.contains(b) { return commonSet.contains(a) }
                return a.count == b.count ? a < b : a.count < b.count
            }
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
}
