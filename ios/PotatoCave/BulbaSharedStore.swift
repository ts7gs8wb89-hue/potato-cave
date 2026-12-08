import Foundation
import WidgetKit

struct BulbaSnapshot: Codable {
    var hunger: Int
    var mood: Int
    var curiosity: Int
    var lastMessage: String
    var lastUpdated: Date
    var lastInteraction: Date
    var bornAt: Date
    var discoveries: Int

    init(
        hunger: Int = 82,
        mood: Int = 86,
        curiosity: Int = 58,
        lastMessage: String = "Бульба рад тебя видеть!",
        lastUpdated: Date = .now,
        lastInteraction: Date = .now,
        bornAt: Date = .now,
        discoveries: Int = 0
    ) {
        self.hunger = hunger
        self.mood = mood
        self.curiosity = curiosity
        self.lastMessage = lastMessage
        self.lastUpdated = lastUpdated
        self.lastInteraction = lastInteraction
        self.bornAt = bornAt
        self.discoveries = discoveries
    }

    private enum CodingKeys: String, CodingKey {
        case hunger, mood, curiosity, lastMessage, lastUpdated
        case lastInteraction, bornAt, discoveries
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        hunger = try values.decodeIfPresent(Int.self, forKey: .hunger) ?? 82
        mood = try values.decodeIfPresent(Int.self, forKey: .mood) ?? 86
        curiosity = try values.decodeIfPresent(Int.self, forKey: .curiosity) ?? 58
        lastMessage = try values.decodeIfPresent(String.self, forKey: .lastMessage) ?? "Бульба рад тебя видеть!"
        lastUpdated = try values.decodeIfPresent(Date.self, forKey: .lastUpdated) ?? .now
        lastInteraction = try values.decodeIfPresent(Date.self, forKey: .lastInteraction) ?? .now
        bornAt = try values.decodeIfPresent(Date.self, forKey: .bornAt) ?? .now
        discoveries = try values.decodeIfPresent(Int.self, forKey: .discoveries) ?? 0
    }

    var status: String {
        if hunger < 20 { return "Бульба проголодался 🥺" }
        if mood < 25 { return "Бульбе немного грустно" }
        if Calendar.current.component(.hour, from: .now) >= 23 ||
            Calendar.current.component(.hour, from: .now) < 7 {
            return "Бульба сладко спит 💤"
        }
        if hunger > 70 && mood > 70 { return "Бульба счастлив рядом с тобой 💚" }
        return "Бульба исследует пещеру"
    }

    var ageInDays: Int {
        max(1, (Calendar.current.dateComponents([.day], from: bornAt, to: .now).day ?? 0) + 1)
    }

    mutating func advance(to now: Date = .now) {
        let elapsedHours = max(0, now.timeIntervalSince(lastUpdated) / 3600)
        let wholeHours = floor(elapsedHours)
        guard wholeHours >= 1 else { return }
        hunger = max(0, hunger - Int((wholeHours * 2.2).rounded(.down)))
        let moodLoss = wholeHours * (hunger < 25 ? 2.0 : 1.0)
        mood = max(0, mood - Int(moodLoss.rounded(.down)))
        curiosity = min(100, curiosity + Int((wholeHours * 0.7).rounded(.down)))
        // Keep the unprocessed minutes so frequent widget reads don't erase decay fractions.
        lastUpdated = lastUpdated.addingTimeInterval(wholeHours * 3600)
    }

    mutating func recordCare() {
        lastInteraction = .now
    }
}

enum BulbaSharedStore {
    static let appGroup = "group.com.potatocave.shared"
    static let storageKey = "bulba.snapshot.v1"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    static func load() -> BulbaSnapshot {
        guard let data = defaults.data(forKey: storageKey),
              var snapshot = try? JSONDecoder().decode(BulbaSnapshot.self, from: data) else {
            return BulbaSnapshot()
        }
        snapshot.advance()
        persist(snapshot, reloadWidget: false)
        return snapshot
    }

    static func save(_ snapshot: BulbaSnapshot) {
        var updated = snapshot
        updated.lastUpdated = .now
        persist(updated, reloadWidget: true)
    }

    private static func persist(_ snapshot: BulbaSnapshot, reloadWidget: Bool) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: storageKey)
        if reloadWidget {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
