//
//  BirthdayInsights.swift
//  Birthday
//
//  Birthday Pro: what a birthday says, just for fun. Zodiac sign (with traits and gift
//  ideas), birthstone, birth flower and, when the birth year is known, the Chinese zodiac
//  animal and the weekday they were born. Everything is worked out on the device.
//

import Foundation

enum ZodiacSign: Int, CaseIterable, Sendable {
    case aries, taurus, gemini, cancer, leo, virgo, libra, scorpio, sagittarius, capricorn, aquarius, pisces

    enum Element: Sendable { case fire, earth, air, water }

    /// Start (month, day) of each sign; a sign runs until the day before the next one starts.
    private var start: (month: Int, day: Int) {
        switch self {
        case .aries: (3, 21)
        case .taurus: (4, 20)
        case .gemini: (5, 21)
        case .cancer: (6, 21)
        case .leo: (7, 23)
        case .virgo: (8, 23)
        case .libra: (9, 23)
        case .scorpio: (10, 23)
        case .sagittarius: (11, 22)
        case .capricorn: (12, 22)
        case .aquarius: (1, 20)
        case .pisces: (2, 19)
        }
    }

    init(month: Int, day: Int) {
        // The sign whose start is the latest one on or before this day (Capricorn wraps the new year).
        let key = month * 100 + day
        let sorted = ZodiacSign.allCases.sorted { $0.start.month * 100 + $0.start.day < $1.start.month * 100 + $1.start.day }
        self = sorted.last { $0.start.month * 100 + $0.start.day <= key } ?? .capricorn
    }

    var symbol: String {
        ["♈︎", "♉︎", "♊︎", "♋︎", "♌︎", "♍︎", "♎︎", "♏︎", "♐︎", "♑︎", "♒︎", "♓︎"][rawValue]
    }

    var name: String {
        switch self {
        case .aries: String(localized: "Aries")
        case .taurus: String(localized: "Taurus")
        case .gemini: String(localized: "Gemini")
        case .cancer: String(localized: "Cancer")
        case .leo: String(localized: "Leo")
        case .virgo: String(localized: "Virgo")
        case .libra: String(localized: "Libra")
        case .scorpio: String(localized: "Scorpio")
        case .sagittarius: String(localized: "Sagittarius")
        case .capricorn: String(localized: "Capricorn")
        case .aquarius: String(localized: "Aquarius")
        case .pisces: String(localized: "Pisces")
        }
    }

    /// "Nov 22 – Dec 21"
    var dateRange: String {
        let next = ZodiacSign(rawValue: (rawValue + 1) % 12)!.start
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .gmt
        guard let from = cal.date(from: DateComponents(year: 2001, month: start.month, day: start.day)),
              let nextStart = cal.date(from: DateComponents(year: 2001, month: next.month, day: next.day)),
              let to = cal.date(byAdding: .day, value: -1, to: nextStart)
        else { return "" }
        let style = Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day()
        return "\(from.formatted(style)) – \(to.formatted(style))"
    }

    var element: Element {
        switch self {
        case .aries, .leo, .sagittarius: .fire
        case .taurus, .virgo, .capricorn: .earth
        case .gemini, .libra, .aquarius: .air
        case .cancer, .scorpio, .pisces: .water
        }
    }

    var elementName: String {
        switch element {
        case .fire: String(localized: "Fire")
        case .earth: String(localized: "Earth")
        case .air: String(localized: "Air")
        case .water: String(localized: "Water")
        }
    }

    var elementEmoji: String {
        switch element {
        case .fire: "🔥"
        case .earth: "🌿"
        case .air: "💨"
        case .water: "💧"
        }
    }

    var planet: String {
        switch self {
        case .aries: String(localized: "Mars")
        case .taurus, .libra: String(localized: "Venus")
        case .gemini, .virgo: String(localized: "Mercury")
        case .cancer: String(localized: "the Moon")
        case .leo: String(localized: "the Sun")
        case .scorpio: String(localized: "Pluto")
        case .sagittarius: String(localized: "Jupiter")
        case .capricorn: String(localized: "Saturn")
        case .aquarius: String(localized: "Uranus")
        case .pisces: String(localized: "Neptune")
        }
    }

    /// What the sign is about, in a sentence or two.
    var meaning: String {
        switch self {
        case .aries: String(localized: "The first sign of the zodiac: bold, energetic and always ready to go first. Aries loves a challenge and lives in the moment.")
        case .taurus: String(localized: "Steady and loyal, Taurus loves comfort, good food and beautiful things. Patient, dependable and a little stubborn.")
        case .gemini: String(localized: "Curious and quick-witted, Gemini loves conversation, new ideas and variety. Social, playful and endlessly interested.")
        case .cancer: String(localized: "Caring and protective, Cancer puts family and home first. Deeply loyal, intuitive and sentimental.")
        case .leo: String(localized: "Warm, generous and made for the spotlight. Leo leads with heart, loves to celebrate and is fiercely loyal.")
        case .virgo: String(localized: "Thoughtful and practical, Virgo notices every detail and loves to help. Organized, modest and quietly kind.")
        case .libra: String(localized: "Charming and fair-minded, Libra seeks balance, harmony and beauty. A natural diplomat who loves good company.")
        case .scorpio: String(localized: "Intense and passionate, Scorpio feels everything deeply. Loyal, magnetic and fiercely private.")
        case .sagittarius: String(localized: "Adventurous and optimistic, Sagittarius loves travel, freedom and big ideas. Honest, funny and always exploring.")
        case .capricorn: String(localized: "Ambitious and disciplined, Capricorn plays the long game. Responsible, wise and secretly very funny.")
        case .aquarius: String(localized: "Original and independent, Aquarius thinks ahead of the crowd. Friendly, idealistic and one of a kind.")
        case .pisces: String(localized: "Dreamy and compassionate, Pisces is creative, artistic and deeply empathetic. Gentle, imaginative and kind.")
        }
    }

    var traits: [String] {
        switch self {
        case .aries: [String(localized: "Bold"), String(localized: "Energetic"), String(localized: "Confident"), String(localized: "Competitive")]
        case .taurus: [String(localized: "Loyal"), String(localized: "Patient"), String(localized: "Reliable"), String(localized: "Sensual")]
        case .gemini: [String(localized: "Curious"), String(localized: "Witty"), String(localized: "Adaptable"), String(localized: "Social")]
        case .cancer: [String(localized: "Caring"), String(localized: "Intuitive"), String(localized: "Loyal"), String(localized: "Sentimental")]
        case .leo: [String(localized: "Generous"), String(localized: "Warm"), String(localized: "Creative"), String(localized: "Confident")]
        case .virgo: [String(localized: "Thoughtful"), String(localized: "Practical"), String(localized: "Organized"), String(localized: "Helpful")]
        case .libra: [String(localized: "Charming"), String(localized: "Fair"), String(localized: "Social"), String(localized: "Artistic")]
        case .scorpio: [String(localized: "Passionate"), String(localized: "Loyal"), String(localized: "Brave"), String(localized: "Mysterious")]
        case .sagittarius: [String(localized: "Adventurous"), String(localized: "Optimistic"), String(localized: "Honest"), String(localized: "Funny")]
        case .capricorn: [String(localized: "Ambitious"), String(localized: "Disciplined"), String(localized: "Responsible"), String(localized: "Wise")]
        case .aquarius: [String(localized: "Original"), String(localized: "Independent"), String(localized: "Idealistic"), String(localized: "Friendly")]
        case .pisces: [String(localized: "Compassionate"), String(localized: "Creative"), String(localized: "Intuitive"), String(localized: "Gentle")]
        }
    }

    /// Gift ideas that suit the sign's personality.
    var giftIdeas: [String] {
        switch self {
        case .aries: [String(localized: "Workout gear or a race entry"), String(localized: "An adventure experience, like go-karting or climbing"), String(localized: "A bold red accessory"), String(localized: "A competitive board game")]
        case .taurus: [String(localized: "A dinner at a great restaurant"), String(localized: "A cozy blanket or soft robe"), String(localized: "Gourmet chocolates or wine"), String(localized: "A plant for their home")]
        case .gemini: [String(localized: "A book or an audiobook subscription"), String(localized: "Concert or comedy show tickets"), String(localized: "A fun gadget"), String(localized: "A journal and nice pens")]
        case .cancer: [String(localized: "A framed family photo or photo book"), String(localized: "Something for the kitchen"), String(localized: "A scented candle for home"), String(localized: "A handwritten letter")]
        case .leo: [String(localized: "A statement piece of jewelry"), String(localized: "A party in their honor"), String(localized: "Something gold or designer"), String(localized: "A personalized gift with their name")]
        case .virgo: [String(localized: "A quality planner or organizer"), String(localized: "Skincare or wellness products"), String(localized: "A useful, well-made tool"), String(localized: "A cooking class")]
        case .libra: [String(localized: "Art or a museum membership"), String(localized: "A beautiful perfume"), String(localized: "A stylish home decor piece"), String(localized: "Dinner for two")]
        case .scorpio: [String(localized: "A mystery novel or true crime book"), String(localized: "A spa day"), String(localized: "Something in black or deep red"), String(localized: "An escape room experience")]
        case .sagittarius: [String(localized: "A trip or a weekend getaway"), String(localized: "Travel gear or a nice backpack"), String(localized: "A world map to scratch off"), String(localized: "A class to learn something new")]
        case .capricorn: [String(localized: "A quality watch or wallet"), String(localized: "A classic leather item"), String(localized: "A business or biography book"), String(localized: "A desk upgrade")]
        case .aquarius: [String(localized: "The newest tech gadget"), String(localized: "A donation to a cause they love"), String(localized: "Something quirky and unique"), String(localized: "A science or space experience")]
        case .pisces: [String(localized: "Art supplies or a painting class"), String(localized: "A music gift or vinyl record"), String(localized: "Bath salts and a cozy night in"), String(localized: "A day at the beach or aquarium")]
        }
    }
}

struct Birthstone: Sendable {
    let name: String
    let emoji: String
    let meaning: String

    init(month: Int) {
        switch month {
        case 1: (name, emoji, meaning) = (String(localized: "Garnet"), "❤️", String(localized: "Deep red. Stands for friendship, trust and protection."))
        case 2: (name, emoji, meaning) = (String(localized: "Amethyst"), "💜", String(localized: "Purple. Stands for peace, clarity and courage."))
        case 3: (name, emoji, meaning) = (String(localized: "Aquamarine"), "🩵", String(localized: "Sea blue. Stands for calm, courage and good health."))
        case 4: (name, emoji, meaning) = (String(localized: "Diamond"), "💎", String(localized: "Clear and brilliant. Stands for strength and everlasting love."))
        case 5: (name, emoji, meaning) = (String(localized: "Emerald"), "💚", String(localized: "Green. Stands for growth, love and renewal."))
        case 6: (name, emoji, meaning) = (String(localized: "Pearl"), "🤍", String(localized: "Creamy white. Stands for purity, wisdom and loyalty."))
        case 7: (name, emoji, meaning) = (String(localized: "Ruby"), "❤️‍🔥", String(localized: "Red. Stands for passion, energy and love."))
        case 8: (name, emoji, meaning) = (String(localized: "Peridot"), "💚", String(localized: "Lime green. Stands for strength, good luck and happiness."))
        case 9: (name, emoji, meaning) = (String(localized: "Sapphire"), "💙", String(localized: "Deep blue. Stands for wisdom, truth and loyalty."))
        case 10: (name, emoji, meaning) = (String(localized: "Opal"), "🌈", String(localized: "Every color at once. Stands for hope, creativity and inspiration."))
        case 11: (name, emoji, meaning) = (String(localized: "Topaz"), "🧡", String(localized: "Golden orange. Stands for warmth, friendship and good fortune."))
        default: (name, emoji, meaning) = (String(localized: "Turquoise"), "🩵", String(localized: "Sky blue. Stands for good luck, success and protection."))
        }
    }
}

struct BirthFlower: Sendable {
    let name: String
    let meaning: String

    init(month: Int) {
        switch month {
        case 1: (name, meaning) = (String(localized: "Carnation"), String(localized: "Love and admiration"))
        case 2: (name, meaning) = (String(localized: "Violet"), String(localized: "Loyalty and modesty"))
        case 3: (name, meaning) = (String(localized: "Daffodil"), String(localized: "New beginnings"))
        case 4: (name, meaning) = (String(localized: "Daisy"), String(localized: "Innocence and joy"))
        case 5: (name, meaning) = (String(localized: "Lily of the valley"), String(localized: "Happiness and sweetness"))
        case 6: (name, meaning) = (String(localized: "Rose"), String(localized: "Love and beauty"))
        case 7: (name, meaning) = (String(localized: "Larkspur"), String(localized: "An open heart"))
        case 8: (name, meaning) = (String(localized: "Gladiolus"), String(localized: "Strength and integrity"))
        case 9: (name, meaning) = (String(localized: "Aster"), String(localized: "Wisdom and faith"))
        case 10: (name, meaning) = (String(localized: "Marigold"), String(localized: "Warmth and creativity"))
        case 11: (name, meaning) = (String(localized: "Chrysanthemum"), String(localized: "Friendship and joy"))
        default: (name, meaning) = (String(localized: "Narcissus"), String(localized: "Hope and good wishes"))
        }
    }
}

enum ChineseZodiac: Int, CaseIterable, Sendable {
    case rat, ox, tiger, rabbit, dragon, snake, horse, goat, monkey, rooster, dog, pig

    /// Uses the Chinese lunar calendar, so someone born in January before the new year
    /// gets the previous year's animal.
    init?(year: Int?, month: Int, day: Int) {
        guard let year else { return nil }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .gmt
        var chinese = Calendar(identifier: .chinese)
        chinese.timeZone = .gmt
        guard let date = gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) else { return nil }
        let cycleYear = chinese.component(.year, from: date)   // 1...60, year 1 is a Rat year
        self.init(rawValue: (cycleYear - 1) % 12)
    }

    var emoji: String {
        ["🐀", "🐂", "🐅", "🐇", "🐉", "🐍", "🐎", "🐐", "🐒", "🐓", "🐕", "🐖"][rawValue]
    }

    var name: String {
        switch self {
        case .rat: String(localized: "Rat")
        case .ox: String(localized: "Ox")
        case .tiger: String(localized: "Tiger")
        case .rabbit: String(localized: "Rabbit")
        case .dragon: String(localized: "Dragon")
        case .snake: String(localized: "Snake")
        case .horse: String(localized: "Horse")
        case .goat: String(localized: "Goat")
        case .monkey: String(localized: "Monkey")
        case .rooster: String(localized: "Rooster")
        case .dog: String(localized: "Dog")
        case .pig: String(localized: "Pig")
        }
    }

    var traits: String {
        switch self {
        case .rat: String(localized: "Clever, resourceful and quick")
        case .ox: String(localized: "Hardworking, dependable and calm")
        case .tiger: String(localized: "Brave, confident and adventurous")
        case .rabbit: String(localized: "Gentle, kind and elegant")
        case .dragon: String(localized: "Strong, ambitious and lucky")
        case .snake: String(localized: "Wise, calm and intuitive")
        case .horse: String(localized: "Free-spirited, energetic and warm")
        case .goat: String(localized: "Creative, gentle and caring")
        case .monkey: String(localized: "Playful, smart and curious")
        case .rooster: String(localized: "Confident, honest and hardworking")
        case .dog: String(localized: "Loyal, honest and protective")
        case .pig: String(localized: "Generous, easygoing and kind")
        }
    }
}

/// Everything we can tell from someone's birthday.
struct BirthdayInsights: Sendable {
    let sign: ZodiacSign
    let stone: Birthstone
    let flower: BirthFlower
    let chineseZodiac: ChineseZodiac?
    /// The day of the week they were born, e.g. "Saturday" (needs the birth year).
    let bornOn: String?

    init(month: Int, day: Int, year: Int?) {
        sign = ZodiacSign(month: month, day: day)
        stone = Birthstone(month: month)
        flower = BirthFlower(month: month)
        chineseZodiac = ChineseZodiac(year: year, month: month, day: day)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .gmt
        if let year, let date = cal.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) {
            bornOn = date.formatted(Date.FormatStyle(timeZone: .gmt).weekday(.wide)).localizedCapitalized
        } else {
            bornOn = nil
        }
    }

    init(_ entry: BirthdayEntry) {
        self.init(month: entry.month, day: entry.day, year: entry.year)
    }

    /// The sign's ideas plus something with their birthstone.
    var giftIdeas: [String] {
        sign.giftIdeas + [String(localized: "Jewelry with their birthstone (\(stone.name))"),
                          String(localized: "A bouquet with their birth flower (\(flower.name))")]
    }
}
