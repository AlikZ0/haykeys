import Foundation

/// Offline lexicon, contextual predictions and conservative spelling suggestions.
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

    private static let common: [String] = {
        var phraseWords = Array(nextWords.keys)
        for values in nextWords.values { phraseWords.append(contentsOf: values) }
        for key in commonSequences.keys { phraseWords.append(contentsOf: key.split(separator: " ").map { String($0) }) }
        for values in commonSequences.values { phraseWords.append(contentsOf: values) }
        let everyday = "ես դու նա մենք դուք նրանք եմ ես է ենք եք են իմ քո նրա մեր ձեր իրենց ինձ քեզ մեզ ձեզ իրեն նրանց բոլորին ամեն ինչպիսին ոնց հիմա այսօր վաղը հանդիպենք կգամ կգնամ կասեմ կգրեմ կզանգեմ գիտես գիտեք գիտեն ուզում աշխատավայր գրասենյակ խանութում շուկայում դաս դասեր դասախոս դասընթաց դասընկեր ընտանիքում տանը դրսում քաղաքում քաղաքից քաղաքներ քաղաքներում գյուղում գյուղից գրանցում գրանցվել մուտք ելք հաշիվ վճարում քարտ քարտով կանխիկ առաքում պատվեր պատվիրել ստանալ ստացա ստացիր ուղարկեցի ուղարկիր ուղարկեք նայիր տեսա տեսար տեսեք տեսնեմ ասա ասեք ասեմ խնդրի հարցը խնդիրը խնդիրներ լուծում լուծել լուծենք լուծվեց ավարտեցի ավարտենք սկսեցի սկսենք ավարտված պատրաստ է պատրաստվում սպասում սպասիր սպասեք սպասենք ուշանում ուշացա ուշացար հասա հասար հասնել հանդիպել հանդիպեցինք հանդիպումից զանգ զանգել զանգիր զանգեք հեռախոսահամար տեղեկություն տեղեկություններ նորություն նորություններ հասցե հասցեն անունը օրը ժամին ժամը ամսաթիվ ամսվա ամսական շաբաթվա շաբաթավերջ երկուշաբթի երեքշաբթի չորեքշաբթի հինգշաբթի ուրբաթ շաբաթ կիրակի հունվար փետրվար մարտ ապրիլ մայիս հունիս հուլիս օգոստոս սեպտեմբեր հոկտեմբեր նոյեմբեր դեկտեմբեր ուրախացա ուրախանում տխուր տխրեցի հաջողություն հաջողություններ շնորհակալ շնորհակալ եմ ներիր ներեք կներես կներեք ներողություն բարություն բարեկամ ընկերոջ ընկերոջը ընկերներով եղբորս քրոջս մայրիկիս հայրիկիս երեխային երեխաներին փոքրիկ մեծանալ գեղեցիկ սիրելի սիրելիս հարազատ հարազատներ մեքենայով ոտքով քայլել ճանապարհին տրանսպորտ կայարան օդանավակայան տոմս տոմսեր ինքնաթիռ գնացք մետրո կայք կայքում հղում հղումը նկար նկարներ նկարել լուսանկար լուսանկարներ տեսանյութ երաժշտություն երգ երգեր ֆիլմ ֆիլմեր խաղ խաղեր խաղալ կարդացի կարդա կարդացիր գրելիս գրություն թարգմանել թարգմանություն բացատրություն բացատրել հասկացել հասկացար հասկացանք համոզված համաձայն անհամաձայն կարծիք կարծիքով մտածել մտածում մտածեցի հիշում հիշեցի հիշեցրու մոռացել մոռացա ստուգել ստուգում ստուգեցի ուղղել ուղղում սխալներ ճիշտը բառերիս բառերի բառերով խոսքեր խոսքերով արտահայտություն արտահայտություններ խոսակցություն զրույց զրույցներ լեզվով հայերենով հայերենից Հայաստանի Հայաստանում երևանում երևանից առողջ առողջություն հիվանդ հիվանդանոց բժիշկ բժշկի դեղ դեղատուն սնունդ նախաճաշ ճաշ ընթրիք համեղ խոհանոց խոհարարություն կերակուր միրգ մրգեր բանջարեղեն կաթ պանիր միս ձուկ աղ շաքար խմիչք սոված ծարավ կուշտ հանգստյան արձակուրդ ճանապարհորդություն զբոսնել զբոսանք տոն տոներ ծնունդ ծննդյան նվեր նվերներ նվիրել հրավիրել հրավեր հյուր հյուրեր հյուրանոց հանդիպման պայման պայմաններ պայմանավորվել համաձայնել առաջարկ առաջարկել հնարավորություն տարբերակ տարբերակներ ընտրել ընտրություն փոփոխություն փոխել փոխեցի փոփոխել ավելացնել ավելացրեցի ջնջել ջնջեցի պահպանել պահել բացել փակել միացնել անջատել կարգավորում կարգավորումներ ստեղնաշար բառարան բառապաշար ուղղագրություն ավտոմատ ծրագրային համակարգ համակարգեր ծրագիրը ծրագրերը մշակել մշակվում զարգացնել զարգացում թարմացնել թարմացում տարբերակը տարբերությամբ արագ արագություն դանդաղ դանդաղում որակ լավացնել բարելավել օգտագործել օգտագործում օգտագործող օգտագործողները աշխատանքային աշխատանքից աշխատանքի աշխատակից աշխատակիցներ ղեկավար կազմակերպություն ընկերություններ գումարը արժեք գին գները հաշվարկ հաշվարկել արդյունք արդյունքներ տվյալ տվյալներ փորձ փորձել փորձեցի փորձարկում ստուգում գնահատել գնահատական օրինակ օրինակներ պատճառ պատճառը խնդիրները պատասխանները հարցերը օգնեք օգնիր խնդրում եմ հնարավոր անհնար երևի կարծես հաստատ հաստատել բնականաբար իրական իրականում հենց նույնիսկ գրեթե նույնպես միայն արդեն դեռևս վերջապես այսինքն սակայն բայց որպեսզի քանի որ որովհետև մինչ մինչդեռ հետո առաջ կրկին նորից միասին առանձին որոշել որոշում որոշակի տարբեր ընդհանուր հատուկ առօրյա հասարակ հասարակություն ժողովուրդ երկիր երկրներ միջազգային տեղական ժամանակակից պատմություն մշակույթ գիտություն կրթություն տնտեսություն քաղաքականություն օրենք իրավունք ազատ ազատություն պատասխանատվություն անվտանգ անվտանգություն".split(separator: " ").map(String.init)
        phraseWords.append(contentsOf: conversationExamples.split(whereSeparator: { $0.isWhitespace }).map(String.init))
        var all = words
        all.append(contentsOf: phraseWords)
        all.append(contentsOf: everyday)
        let normalized = all.filter(isArmenianWord).map { $0.lowercased() }
        return Array(Set(normalized)).sorted()
    }()
    private static let commonSet = Set(common)
    private static let alphabet = Array("աբգդեզէըթժիլխծկհձղճմյնշոչպջռսվտրցւփքօֆև")
    // The second source is a frequency-ranked wordlist generated at build time.
    // Keep only the most useful ranks to bound memory in the keyboard extension.
    private static let frequency: [String: Int] = {
        guard let url = Bundle.main.url(forResource: "ArmenianFrequency", withExtension: "txt"),
              let data = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var result: [String: Int] = [:]
        for (index, line) in data.split(whereSeparator: \.isNewline).prefix(150000).enumerated() {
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

    private static func lowerBound(_ prefix: String) -> Int {
        var lo = 0, hi = lexicon.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if lexicon[mid] < prefix { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }
    private static func hasCompletion(_ prefix: String) -> Bool {
        let index = lowerBound(prefix)
        return index < lexicon.count && lexicon[index].hasPrefix(prefix)
    }
    private static func completions(_ prefix: String) -> [String] {
        let lo = lowerBound(prefix)
        let curated = common.filter { $0.hasPrefix(prefix) }
        let extra = lexicon.dropFirst(lo).prefix { $0.hasPrefix(prefix) }
        var ranked = (shortPrefixes[prefix] ?? [])
        if prefix.count <= 3 { ranked += extra.prefix(80) }
        else {
            for word in extra {
                if ranked.count == 12, let last = ranked.last, !preferred(word, last) { continue }
                let index = ranked.firstIndex { preferred(word, $0) } ?? ranked.count
                ranked.insert(word, at: index)
                if ranked.count > 12 { ranked.removeLast() }
            }
        }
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
        guard !known.contains(lower), !learned.contains(lower), !hasCompletion(lower) else { return nil }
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
        "շնորհավոր": ["ծնունդդ", "տոնդ", "նոր"], "բարև": ["բոլորին", "ինչպես", "ոնց"],
        "գնալու": ["եմ", "ես", "ենք"], "գալու": ["եմ", "ես", "ենք"], "հաճելի": ["օր", "երեկո"],
        "ոչ": ["մի", "ինչ"], "ամեն": ["ինչ", "օր", "անգամ"], "նոր": ["տարի", "օր", "աշխատանք"],
        "հաջող": ["օր", "աշխատանք"], "հանդիպման": ["վայր", "ժամանակ"], "խնդրում": ["եմ", "ենք"],
        "հասկանում": ["եմ", "ես", "եք"], "չեմ": ["գիտեմ", "ուզում", "կարող"], "մի": ["քիչ", "րոպե", "օր"],
        "այս": ["օր", "պահին", "մասին"], "այդ": ["պես", "մասին", "հարցը"], "գրեթե": ["բոլոր", "ամեն"],
        "շնորհիվ": ["քեզ", "ձեզ"], "կարծում": ["եմ", "ես", "ենք"], "համաձայն": ["եմ", "ենք"],
        "բոլորին": ["բարի", "շնորհակալություն", "հաջողություն"], "եմ": ["գնալ", "ասել", "տեսնել"], "բարեւ": ["բոլորին", "ինչպես", "ոնց"], "կապի": ["մեջ"], "ուշ": ["գիշեր", "երեկոյան"], "հետո": ["կխոսենք", "կտեսնենք"], "արի": ["գնանք", "խոսենք"]
    ]
    // Ordered continuations, keyed by one or two preceding words. The corpus
    // file contains both bigrams and trigrams, sorted by observed frequency.
    private static let corpusNext: [String: [String: Int]] = {
        guard let url = Bundle.main.url(forResource: "ArmenianContext", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var table: [String: [String: Int]] = [:]
        for line in text.split(whereSeparator: \.isNewline).prefix(400000) {
            let fields = line.split(separator: "\t")
            guard (3...5).contains(fields.count), let raw = fields.last, let count = Int(raw), count > 0 else { continue }
            let tokens = fields.dropLast().map(String.init)
            guard tokens.allSatisfy(isArmenianWord), let last = tokens.last else { continue }
            let key = tokens.dropLast().joined(separator: " ")
            if table[key, default: [:]].count < 16 || table[key]?[last] != nil {
                table[key, default: [:]][last] = count
            }
        }
        return table
    }()
    // Longest matching context wins. Within a context, combine independent
    // evidence rather than allowing insertion order to discard corpus counts.
    static func rankContext(curated: [String], corpus: [String: Int], personal: [String: Int]) -> [String] {
        let words = Set(curated).union(corpus.keys).union(personal.keys)
        let positions = Dictionary(curated.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: min)
        func score(_ word: String) -> Double {
            let prior = positions[word].map { 6.0 / (1.0 + Double($0) * 0.35) } ?? 0
            let observed = 2.0 * log1p(Double(max(0, corpus[word] ?? 0)))
            let local = 5.0 * log1p(Double(max(0, personal[word] ?? 0)))
            return prior + observed + local
        }
        return words.sorted { a, b in
            let x = score(a), y = score(b)
            return x == y ? preferred(a, b) : x > y
        }
    }
    private static func contextCandidates(_ context: [String], learned: PersonalVocabulary) -> [String] {
        guard !context.isEmpty else { return [] }
        var result: [String] = []
        for length in stride(from: min(3, context.count), through: 1, by: -1) {
            let key = context.suffix(length).joined(separator: " ")
            let curated = (length == 1 ? nextWords[key] : commonSequences[key]) ?? []
            result += rankContext(curated: curated + (conversationNext[key] ?? []), corpus: corpusNext[key] ?? [:], personal: learned.contextCounts(after: key))
        }
        return result
    }
    // Authored conversational examples, not corpus frequency observations.
    private static let conversationExamples = """
    բարև ոնց ես
    բարև ոնց եք
    բարև ինչ կա
    բարև ինչպես ես
    բարև ինչպես եք
    բարև ինչ նորություն կա
    բարև ուր ես
    բարև տանը ես
    բարև գործի ես
    ոնց ես քեզ զգում
    ոնց ես այսօր
    ոնց է գործերդ
    ինչ ես անում հիմա
    ինչ ես անելու վաղը
    ինչ ես ուզում ասել
    ինչ ես ուզում ուտել
    ինչ ես ուզում խմել
    ինչ ես մտածում դրա մասին
    ինչ ես կարծում այդ մասին
    ինչ կա նոր
    ինչ կա հետաքրքիր
    ինչ նորություն ունես
    ինչ լավ է
    ինչ հաճելի անակնկալ
    ինչու չես գալիս
    ինչու չես պատասխանում
    ինչու ես ուշանում
    ուր ես գնում
    ուր ես հիմա
    որտեղ ես աշխատում
    որտեղ ես ապրում
    որտեղ ենք հանդիպելու
    երբ ես գալու
    երբ ենք հանդիպելու
    երբ կարող ես գալ
    երբ ազատ կլինես
    որ ժամին կգաս
    որ ժամին հանդիպենք
    ժամը քանիսին հանդիպենք
    ժամը քանիսն է
    մի րոպե սպասիր
    մի քիչ ուշանում եմ
    մի քիչ հետո կգամ
    մի քիչ հետո կզանգեմ
    մի քիչ հետո կգրեմ
    մի քիչ ժամանակ տուր
    հինգ րոպեից կգամ
    տասը րոպեից կգամ
    կես ժամից կհասնեմ
    հիմա գալիս եմ
    հիմա ճանապարհին եմ
    հիմա տանն եմ
    հիմա գործի եմ
    հիմա զբաղված եմ
    հիմա ազատ եմ
    այսօր ազատ չեմ
    այսօր շատ գործ ունեմ
    այսօր տանը կմնամ
    վաղը առավոտյան կգամ
    վաղը նորից կխոսենք
    վաղը միասին գնանք
    վաղը ինչ ես անում
    երեկ լավ օր էր
    երեկ շատ հոգնած էի
    ես արդեն հասել եմ
    ես արդեն ճանապարհին եմ
    ես դեռ չեմ հասել
    ես մի քիչ զբաղված եմ
    ես հիմա չեմ կարող
    ես քեզ հետ եմ
    ես քեզ շատ եմ սիրում
    ես քեզ շատ եմ կարոտել
    ես շատ ուրախ եմ
    ես շատ հոգնած եմ
    ես լավ եմ շնորհակալություն
    ես էլ լավ եմ
    ես էլ եմ գալիս
    ես էլ եմ ուզում
    ես էլ եմ կարծում
    ես չեմ հասկանում
    ես չեմ հիշում
    ես չեմ հասցնի
    ես չեմ կարող գալ
    ես չգիտեմ ինչ անել
    ես ուզում եմ հանդիպել
    ես ուզում եմ հարցնել
    ես ուզում եմ պատմել
    ես ուզում եմ հանգստանալ
    ես ուզում եմ տուն գնալ
    ես ուզում եմ քեզ տեսնել
    դու ինչ ես անում
    դու ինչ ես մտածում
    դու երբ ես գալու
    դու որտեղ ես հիմա
    դու արդեն հասել ես
    դու շատ լավ ես
    մենք արդեն պատրաստ ենք
    մենք միասին կգնանք
    մենք վաղը կհանդիպենք
    մենք պետք է խոսենք
    մենք պետք է որոշենք
    դուք ինչ եք կարծում
    դուք երբ եք գալու
    կարող ես զանգել ինձ
    կարող ես մի քիչ սպասել
    կարող ես ինձ օգնել
    կարող ես ուղարկել հղումը
    կարող ես ուղարկել նկարը
    կարող ես ասել որտեղ
    կարող եմ քեզ օգնել
    կարող եմ զանգել քեզ
    կարող եմ ավելի ուշ գալ
    կարող եք կրկնել հարցը
    կարող եք մի օրինակ բերել
    կարող եք բացատրել խնդիրը
    պետք է շուտ գնամ
    պետք է զանգեմ քեզ
    պետք է ստուգել նորից
    պետք է նորից փորձել
    պետք է մի բան ասեմ
    խնդրում եմ մի մոռացիր
    խնդրում եմ ինձ գրիր
    խնդրում եմ մի քիչ սպասիր
    խնդրում եմ ինձ հասկացիր
    շատ շնորհակալ եմ քեզ
    շատ շնորհակալ եմ օգնության համար
    շնորհակալ եմ ամեն ինչի համար
    շնորհակալություն արագ պատասխանի համար
    ներողություն ուշ պատասխանի համար
    ներողություն որ ուշացա
    կներես որ չզանգեցի
    կներես հիմա զբաղված եմ
    ոչ մի խնդիր չկա
    ամեն ինչ կարգին է
    ամեն ինչ լավ կլինի
    ամեն ինչ պատրաստ է
    հույս ունեմ որ լավ ես
    հույս ունեմ շուտով կհանդիպենք
    բարի լույս սիրելիս
    բարի լույս բոլորին
    բարի օր ձեզ
    բարի երեկո բոլորին
    բարի գիշեր սիրելիս
    բարի գիշեր անուշ երազներ
    շնորհավոր ծնունդդ սիրելիս
    շնորհավոր նոր տարի
    հաջողություն քեզ այսօր
    հաճելի հանգստյան օրեր
    լավ հանգստյան օրեր
    հաճելի օր մաղթում եմ
    շատ ուրախ եմ ծանոթանալու համար
    հաճելի է ծանոթանալ
    կհանդիպենք ավելի ուշ
    կխոսենք ավելի ուշ
    հետո քեզ կգրեմ
    հետո քեզ կզանգեմ
    արի միասին գնանք
    արի մի քիչ քայլենք
    արի մի տեղ նստենք
    արի սուրճ խմենք
    արի վաղը հանդիպենք
    ինչպես կարող եմ օգնել
    ինչպես կարող ենք լուծել
    ինչպես է աշխատում ծրագիրը
    ինչպես է անցել օրդ
    ինչպես անցավ հանդիպումը
    որտեղ է գտնվում գրասենյակը
    որտեղից կարող եմ գնել
    որքան արժե տոմսը
    ինչ արժե այս ապրանքը
    կարող եմ քարտով վճարել
    ցանկանում եմ պատվիրել
    խնդրում եմ հաշիվը
    մեկ բաժակ սուրճ
    մեկ բաժակ ջուր
    մի բաժակ թեյ
    համեղ ճաշ էր
    ես քաղցած եմ
    ես ծարավ եմ
    շատ համեղ էր
    գնանք մի բան ուտենք
    ես տուն եմ գնում
    ես գործի եմ գնում
    ես դասի եմ գնում
    աշխատանքից հետո կհանդիպենք
    դասից հետո կգրեմ
    օրվա վերջում կուղարկեմ
    շաբաթվա ընթացքում կավարտեմ
    ես ավարտել եմ աշխատանքը
    ես սկսել եմ աշխատել
    աշխատանքը դեռ չի ավարտվել
    պետք է լուծենք խնդիրը
    եկեք քննարկենք այս հարցը
    ես համաձայն եմ քեզ հետ
    ես համաձայն չեմ դրա հետ
    իմ կարծիքով ճիշտ է
    իմ կարծիքով պետք է փոխել
    կարևոր է հասկանալ պատճառը
    այս տարբերակը ավելի լավ է
    այս պահին խնդիր չկա
    այս պահին հասանելի չէ
    նոր տարբերակը պատրաստ է
    ստուգիր խնդրում եմ
    ուղարկիր ինձ նորից
    ուղարկիր ինձ հասցեն
    ես ստացել եմ հաղորդագրությունը
    ես կպատասխանեմ ավելի ուշ
    չեմ տեսել հաղորդագրությունդ
    հաղորդագրությունը չի ուղարկվում
    հղումը չի բացվում
    ինտերնետը չի աշխատում
    հեռախոսը լիցքավորվում է
    կարող ես նորից փորձել
    փորձիր անջատել և միացնել
    պետք է թարմացնել ծրագիրը
    ստեղնաշարը լավ է աշխատում
    բառերի հուշումները չեն երևում
    ուղղագրությունը պետք է ստուգել
    կարող ես փոխել կարգավորումները
    այս խնդիրը լուծված է
    ես գտել եմ սխալը
    ես ստուգել եմ արդյունքը
    այսօր եղանակը լավ է
    դրսում շատ ցուրտ է
    դրսում անձրև է գալիս
    դրսում շատ շոգ է
    վաղը ձյուն է գալու
    ես սիրում եմ ամառը
    ես սիրում եմ երաժշտություն լսել
    ինչ ֆիլմ դիտենք այսօր
    ինչ երգ ես լսում
    ես նոր գիրք եմ կարդում
    ինձ դուր է գալիս
    ինձ շատ դուր եկավ
    դա շատ հետաքրքիր է
    դա այնքան էլ հեշտ չէ
    դա ինձ համար կարևոր է
    դա լավ գաղափար է
    դա ճիշտ որոշում է
    չգիտեմ թե ինչ կլինի
    կարծում եմ ամեն ինչ լավ կլինի
    հուսով եմ կհասցնենք ժամանակին
    ես վստահ եմ որ կստացվի
    ես ուրախ եմ քեզ համար
    ես հպարտ եմ քեզնով
    մաղթում եմ առողջություն և հաջողություն
    հոգ տար քո մասին
    լավ եղիր միշտ
    քեզ լավ օր եմ մաղթում
    այս շաբաթ շատ զբաղված եմ
    հաջորդ շաբաթ ազատ կլինեմ
    այսօր երեկոյան ազատ ժամանակ ունես
    վաղ առավոտյան դուրս կգամ
    ես արդեն ճանապարհին եմ
    քեզ մոտ երբ հասնեմ
    մոտավորապես ժամը վեցին կհասնեմ
    հինգ րոպեից դուրս կգամ
    տասը րոպե սպասիր խնդրում եմ
    մի ժամից կվերադառնամ
    վաղը կեսօրին կհանդիպենք
    հանդիպենք նույն վայրում
    որտեղ ավելի հարմար կլինի
    ասա երբ քեզ հարմար է
    կարող ենք ավելի ուշ հանդիպել
    ես դեռ պատրաստ չեմ
    հասնելուն պես կգրեմ
    երբ տուն հասնես զանգիր
    ինչպես ես տուն հասել
    ճանապարհին խցանում կա
    ավտոբուսը ուշանում է
    մեքենան կանգնեցրու այստեղ
    մոտակա կանգառը որտեղ է
    ճանապարհը բաց է
    ինչ արժե տաքսին
    տոմսը առցանց գնեցի
    ուղեբեռը որտեղ վերցնեմ
    թռիչքը հետաձգվել է
    եղանակը շատ ցուրտ է
    դրսում անձրև է գալիս
    այսօր արևոտ եղանակ է
    վերցրու անձրևանոցդ
    վերարկուդ մի մոռացիր
    շոգ է ներսում
    պատուհանը մի քիչ բացիր
    դուռը փակիր խնդրում եմ
    լույսը միացրու խնդրում եմ
    ինտերնետը չի աշխատում
    կապը նորից կտրվեց
    լիցքավորիչը քեզ մոտ է
    հեռախոսիս մարտկոցը նստել է
    համակարգիչը պետք է վերագործարկել
    նոր տարբերակը տեղադրեցի
    ֆայլը կարող ես ուղարկել
    փաստաթուղթը բացել չեմ կարողանում
    կցված նամակը ստացել ես
    գաղտնաբառը չեմ հիշում
    մուտքանունը ճիշտ գրիր
    համարը սխալ ես հավաքել
    նկարը շատ գեղեցիկ է
    կարող ես լուսանկարը ուղարկել
    տեսանյութը դեռ չի բեռնվել
    հղումը չի բացվում
    բացիր նոր պատուհան
    այս կոճակը չի արձագանքում
    փոփոխությունները պահպանել եմ
    կոդը պետք է վերանայել
    սխալը արդեն ուղղել եմ
    վաղը նորից կփորձեմ
    մենք ավարտել ենք փորձարկումը
    մնացածը հետո կքննարկենք
    խնդիրը դեռ չի լուծվել
    պատճառը պետք է պարզել
    կարող ես ավելի մանրամասն բացատրել
    սպասում եմ քո պատասխանին
    այս հարցը շատ կարևոր է
    ինձ մի խորհուրդ տուր
    հարց ունեմ քեզ տալու
    ուզում եմ քեզ մի բան պատմել
    ես համաձայն եմ քեզ հետ
    դա լրիվ ուրիշ հարց է
    ես այդպես չեմ կարծում
    դու ճիշտ ես ասում
    հասկացա ինչ նկատի ունես
    կարևոր չէ թե ով է ասել
    առայժմ ոչինչ մի փոխիր
    պետք չէ շտապել
    հնարավորության դեպքում տեղեկացրու ինձ
    կներես որ ուշ պատասխանեցի
    ներողություն անհանգստացնելու համար
    շնորհակալ եմ աջակցության համար
    շնորհակալ եմ համբերության համար
    շատ շնորհակալ եմ ամեն ինչի համար
    ես շատ ուրախացա քո լուրով
    շնորհավորում եմ ձեռքբերմանդ կապակցությամբ
    մաղթում եմ բարի ճանապարհ
    թող ամեն ինչ լավ լինի
    հուսով եմ շուտով կապաքինվես
    ինչպես ես քեզ զգում այսօր
    ջերմություն ունես հիմա
    բժշկի մոտ գնացել ես
    դեղերը ժամանակին ընդունիր
    հանգստանալը քեզ օգտակար կլինի
    առողջ եղիր միշտ
    մեկ գավաթ տաք թեյ
    մի բաժակ սառը ջուր
    սուրճը առանց շաքարի խնդրում եմ
    այսօր ինչ պատրաստենք ընթրիքի համար
    կարող ենք միասին ճաշել
    ես դեռ չեմ նախաճաշել
    սեղանը արդեն պատրաստ է
    այս կերակուրը շատ համեղ է
    բանջարեղենը լավ լվա
    խանութից հաց բեր խնդրում եմ
    կաթը վերջացել է տանը
    որքան արժե այս ապրանքը
    ապրանքը դեռ առկա է
    կարող եմ քարտով վճարել
    մանրադրամ ունես քեզ մոտ
    կտրոնը կարող եք տալ
    պատվերը երբ կառաքվի
    առաքման հասցեն փոխել եմ
    գումարը փոխանցել եմ արդեն
    հաշիվը դեռ չեմ ստացել
    գինը մի քիչ թանկ է
    ավելի մատչելի տարբերակ կա
    այս չափսը ինձ հարմար է
    կոշիկները շատ հարմարավետ են
    ինչ գույն ես նախընտրում
    ես կապույտը ավելի շատ եմ սիրում
    վաղը աշխատանքի չես գնալու
    այսօր շատ գործ ունեմ
    աշխատանքային օրը ավարտվեց
    ընդմիջմանը միասին կգնանք
    հանդիպումը տեղափոխել են երկուշաբթի
    ժողովը ժամը քանիսին է
    նոր գործընկերը արդեն եկել է
    պայմանագիրը պետք է ստորագրել
    աշխատավարձը երբ կփոխանցեն
    հաշվետվությունը պատրաստ կլինի վաղը
    ուսումնական տարին սկսվել է
    դասերը երբ են ավարտվում
    քննության համար պատրաստվում եմ
    տնային առաջադրանքը չեմ ավարտել
    գրադարանը այսօր բաց է
    այս գիրքը շատ հետաքրքիր է
    կարող ես գիրքը վերադարձնել
    նոր բառեր եմ սովորում
    այս բառի իմաստը չգիտեմ
    ինչպես է ճիշտ արտասանվում
    թարգմանությունը ուղարկիր ինձ
    երեխաները դպրոց են գնացել
    մայրիկդ ինչպես է զգում
    ծնողներս այսօր հյուր են գալու
    քույրս շուտով կվերադառնա
    ընկերներիս հետ հանդիպում ունեմ
    երեկ շատ լավ ժամանակ անցկացրինք
    հաջորդ անգամ միասին կգնանք
    շաբաթ օրը ինչ ծրագրեր ունես
    կիրակի օրը ուզում եմ հանգստանալ
    արի միասին զբոսնենք այգում
    սպորտով զբաղվելը շատ օգտակար է
    մարզասրահ գնալու ժամանակ չունեմ
    երեկ ֆուտբոլի խաղը դիտեցի
    համերգի տոմսեր դեռ կան
    երաժշտությունը մի քիչ բարձր է
    կարող ես ձայնը իջեցնել
    այս երգը նորից միացրու
    ես քեզ շատ եմ կարոտել
    հաճելի է քեզ հետ խոսելը
    քո ժպիտը շատ գեղեցիկ է
    հանդիպելու համար շատ ուրախ եմ
    լավ է որ դու այստեղ ես
    ես միշտ քո կողքին եմ
    երբ քեզ օգնություն պետք լինի
    ես կփորձեմ օգնել քեզ
    քեզ հաջողություն եմ մաղթում
    գիշերը հանգիստ քնիր
    վաղը նոր օր է
    """
    private static let conversationNext: [String: [String]] = {
        var table: [String: [String]] = [:]
        for line in conversationExamples.split(whereSeparator: \.isNewline) {
            let words = line.split(separator: " ").map(String.init)
            for i in words.indices where i > 0 {
                for length in 1...min(3, i) {
                    let key = words[(i-length)..<i].joined(separator: " ")
                    if !(table[key] ?? []).contains(words[i]) { table[key, default: []].append(words[i]) }
                }
            }
        }
        return table
    }()
    static var conversationExampleCount: Int { conversationExamples.split(whereSeparator: \.isNewline).count }
    private static let commonSequences: [String: [String]] = [
        "ես ուզում": ["եմ"], "դու ուզում": ["ես"], "մենք ուզում": ["ենք"],
        "ես կարող": ["եմ"], "դու կարող": ["ես"], "մենք կարող": ["ենք"],
        "ուզում եմ": ["գնալ", "ասել", "տեսնել", "իմանալ", "խոսել", "ուտել"],
        "կարող եմ": ["օգնել", "գալ", "ասել", "անել"], "կարող ես": ["գալ", "ասել", "ուղարկել"],
        "շատ շնորհակալ": ["եմ", "ենք"], "շնորհակալ եմ": ["քեզ", "ձեզ", "օգնության"],
        "բարև բոլորին": ["ինչպես", "բարի"], "ինչպես ես": ["զգում", "կարծում"],
        "ինչպես եք": ["զգում", "մտածում"], "բարի լույս": ["բոլորին", "սիրելիս"],
        "բարի օր": ["ձեզ", "բոլորին"], "բարի երեկո": ["բոլորին", "ձեզ"],
        "ես չգիտեմ": ["ինչ", "թե", "որտեղ"], "ես կարծում": ["եմ"], "կարծում եմ": ["որ"],
        "ես գիտեմ": ["որ", "ինչ", "թե"], "ես այսօր": ["աշխատում", "գնում", "տանն"],
        "ես վաղը": ["կգամ", "կգնամ", "կաշխատեմ"], "մի քիչ": ["սպասիր", "հետո", "ավելի"],
        "շատ լավ": ["է", "եմ", "գիտեմ"], "շատ ուրախ": ["եմ", "ենք"],
        "խնդրում եմ": ["ասա", "օգնիր", "սպասիր"], "չեմ կարող": ["գալ", "ասել", "անել"],
        "չեմ ուզում": ["գնալ", "խոսել", "սպասել"], "մենք պետք": ["է"],
        "պետք է": ["գնալ", "անել", "սպասել", "աշխատել"], "ուզում ես": ["գալ", "գնալ", "խոսել"],
        "որտեղ ես": ["հիմա", "աշխատում", "ապրում"], "ինչ ես": ["անում", "մտածում", "ուզում"],
        "երբ ես": ["գալիս", "գնում", "ազատ"], "ինչ կա": ["նոր", "այստեղ"],
        "հաջող օր": ["ձեզ", "բոլորին"], "շնորհավոր ծնունդդ": ["սիրելիս", "ընկեր"],
        "լավ կլինի": ["եթե", "որ"], "մինչև վաղը": ["կհանդիպենք", "հաջող"],
        "հետո կխոսենք": ["լավ", "վաղը"], "ես քեզ": ["սիրում", "հասկանում", "կասեմ"],
        "քեզ հետ": ["խոսել", "գնալ", "հանդիպել"], "ինչ որ": ["մեկը", "բան"],
        "ոչ մի": ["բան", "խնդիր", "տեղ"], "ամեն ինչ": ["լավ", "կարգին"],
        "այս պահին": ["եմ", "չեմ", "կարող"], "հենց հիմա": ["կգամ", "կասեմ", "եմ"],
        "մենք այսօր": ["գնում", "աշխատում", "հանդիպում"], "դու էլ": ["կարող", "արի", "գիտես"],
        "ես էլ": ["եմ", "ուզում", "գիտեմ"], "շատ ժամանակ": ["չկա", "ունեմ"],
        "կարող եք": ["ասել", "օգնել", "ուղարկել"], "բարի գիշեր": ["սիրելիս", "բոլորին"]
    ]
    // Stop at punctuation/newline or other script. Handle multiple spaces.
    static func recentWords(in context: String?, prefix: String, limit: Int = 3) -> [String] {
        guard let context, context.hasSuffix(prefix), limit > 0 else { return [] }
        var tail = context.dropLast(prefix.count)
        var result: [String] = []
        while result.count < limit {
            guard tail.last == " " || tail.last == "\t" else { break }
            while tail.last == " " || tail.last == "\t" { tail = tail.dropLast() }
            let word = currentPrefix(in: String(tail.suffix(64)))
            guard isArmenianWord(word) else { break }
            result.insert(word.lowercased(), at: 0)
            tail = tail.dropLast(word.count)
        }
        return result
    }
    static func previousWord(in context: String?, prefix: String) -> String {
        recentWords(in: context, prefix: prefix, limit: 1).last ?? ""
    }
    static func displayCandidates(prefix: String, completion: Bool, spelling: Bool, correction: String?, learned: PersonalVocabulary = PersonalVocabulary(), previous: String = "", recent: [String] = []) -> [String] {
        var base = candidates(prefix: prefix, completion: completion, spelling: spelling)
        if completion && (prefix.isEmpty || isArmenianWord(prefix)) {
            let lower = prefix.lowercased()
            let context = recent.isEmpty ? (previous.isEmpty ? [] : [previous.lowercased()]) : recent.map { $0.lowercased() }
            let last = context.last ?? ""
            let personal = !context.isEmpty && prefix.isEmpty ? [] : learned.ranked(prefix: lower, previous: last, recent: context)
            let contextual = contextCandidates(context, learned: learned)
            let general = prefix.isEmpty ? (context.isEmpty ? ["ես", "դու", "բարև", "այո", "լավ", "հիմա", "շատ"] : ["և", "որ", "է", "եմ", "հետ", "հիմա", "շատ"]) : base
            let popular = personal.filter { learned.isPopular($0) }
            // Contextual continuation always wins over a globally popular word.
            // Never predict the word immediately repeated in empty-prefix mode;
            // explicit typing of the same word is still permitted.
            let variants: [String]
            if context.isEmpty { variants = popular + personal + general }
            else if prefix.isEmpty { variants = contextual + general }
            else { variants = contextual + popular + personal + general }
            let filtered = variants.filter { word in
                let w = word.lowercased()
                guard w.hasPrefix(lower) || (!prefix.isEmpty && base.contains(word)) else { return false }
                if prefix.isEmpty && !last.isEmpty {
                    if w == last { return false }
                    if context.suffix(3).contains(w) { return false }
                }
                return true
            }
            let original = prefix.isEmpty ? [] : [prefix]
            var seen = Set<String>()
            base = (original + filtered.map { word in
                guard !prefix.isEmpty else { return word }
                if prefix == prefix.uppercased() { return word.uppercased() }
                if let first = prefix.first, String(first) == String(first).uppercased() { return String(word.prefix(1)).uppercased() + String(word.dropFirst()) }
                return word
            }).filter { seen.insert($0.lowercased()).inserted }.prefix(3).map { $0 }
        }
        guard let correction, correction != prefix else { return base }
        var seen = Set<String>()
        return ([prefix, correction] + base).filter { seen.insert($0.lowercased()).inserted }.prefix(3).map { $0 }
    }

}

/// Bounded on-device counts; no full sentences, no network, no timestamps or app identifiers.
struct PersonalVocabulary: Codable {
    static let storageKey = "haykeys.personalVocabulary.v1"
    private(set) var words: [String: Int] = [:]
    private(set) var pairs: [String: Int] = [:]
    private(set) var triples: [String: Int]? = nil
    private(set) var quadruples: [String: Int]? = nil
    static let popularThreshold = 10
    private static let wordLimit = 5000
    private static let pairLimit = 12000
    private static let tripleLimit = 16000
    private static let quadrupleLimit = 12000
    func contains(_ word: String) -> Bool { words[word.lowercased(), default: 0] > 0 }
    mutating func record(_ word: String, after previous: String = "", recent: [String] = []) {
        let w = word.lowercased(), p = (recent.last ?? previous).lowercased()
        guard WordSuggestions.isArmenianWord(w), w.count <= 32 else { return }
        Self.increment(w, in: &words, limit: Self.wordLimit)
        if WordSuggestions.isArmenianWord(p), p.count <= 32 {
            Self.increment(p + " " + w, in: &pairs, limit: Self.pairLimit)
        }
        if recent.count >= 2 {
            let context = recent.suffix(2).map { $0.lowercased() }
            if context.allSatisfy({ WordSuggestions.isArmenianWord($0) && $0.count <= 32 }) {
                if triples == nil { triples = [:] }
                Self.increment(context.joined(separator: " ") + " " + w, in: &triples!, limit: Self.tripleLimit)
            }
        }
        if recent.count >= 3 {
            let context = recent.suffix(3).map { $0.lowercased() }
            if context.allSatisfy({ WordSuggestions.isArmenianWord($0) && $0.count <= 32 }) {
                if quadruples == nil { quadruples = [:] }
                Self.increment(context.joined(separator: " ") + " " + w, in: &quadruples!, limit: Self.quadrupleLimit)
            }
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
    func contextCounts(after context: String) -> [String: Int] {
        guard !context.isEmpty else { return [:] }
        let length = context.split(separator: " ").count
        let table = length == 3 ? (quadruples ?? [:]) : (length == 2 ? (triples ?? [:]) : pairs)
        let prefix = context + " "
        var result: [String: Int] = [:]
        for (key, count) in table where key.hasPrefix(prefix) {
            result[String(key.dropFirst(prefix.count))] = count
        }
        return result
    }
    func contextual(after context: String) -> [String] {
        let counts = contextCounts(after: context)
        return counts.keys.sorted { counts[$0]! == counts[$1]! ? $0 < $1 : counts[$0]! > counts[$1]! }.prefix(12).map { $0 }
    }
    func ranked(prefix: String, previous: String, recent: [String] = []) -> [String] {
        let prefix = prefix.lowercased(), previous = previous.lowercased()
        let candidates = words.keys.filter { $0.hasPrefix(prefix) && (prefix.isEmpty || $0 != prefix) }
        func score(_ word: String) -> Int {
            let count = words[word, default: 0]
            let pairCount = pairs[previous + " " + word, default: 0]
            let tripleCount = recent.count >= 2 ? (triples?[recent.suffix(2).joined(separator: " ") + " " + word] ?? 0) : 0
            let quadCount = recent.count >= 3 ? (quadruples?[recent.suffix(3).joined(separator: " ") + " " + word] ?? 0) : 0
            return min(count, 100) + 12 * min(pairCount, 1000) + 32 * min(tripleCount, 1000) + 64 * min(quadCount, 1000) + (count >= Self.popularThreshold ? 20 : 0)
        }
        return candidates.sorted { score($0) == score($1) ? $0 < $1 : score($0) > score($1) }.prefix(8).map { $0 }
    }
    static func load(from defaults: UserDefaults = .standard) -> Self {
        guard let data = defaults.data(forKey: storageKey), let value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return value
    }
    func save(to defaults: UserDefaults = .standard) { if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.storageKey) } }
}
