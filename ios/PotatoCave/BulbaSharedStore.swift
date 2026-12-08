import Foundation
import WidgetKit
import SwiftUI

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


/// A lightweight vector character shared by the app and the Home Screen widget.
struct BulbaArtwork: View {
    var mood: Int
    var compact: Bool = false

    private var size: CGFloat { compact ? 112 : 174 }

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.88, green: 0.72, blue: 0.48).opacity(0.16))
                .frame(width: size, height: size)

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.91, green: 0.72, blue: 0.43),
                            Color(red: 0.72, green: 0.46, blue: 0.24)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.72, height: size * 0.62)
                .overlay {
                    Ellipse().stroke(Color(red: 0.55, green: 0.34, blue: 0.19).opacity(0.35), lineWidth: 2)
                }
                .overlay {
                    ZStack {
                        Circle().fill(.brown.opacity(0.18)).frame(width: 7, height: 5).offset(x: -34, y: -15)
                        Circle().fill(.brown.opacity(0.15)).frame(width: 5, height: 4).offset(x: 35, y: 9)
                        Circle().fill(.brown.opacity(0.14)).frame(width: 4, height: 4).offset(x: -18, y: 29)
                        HStack(spacing: size * 0.16) {
                            Circle().fill(Color(red: 0.20, green: 0.13, blue: 0.10))
                                .frame(width: size * 0.055, height: size * 0.075)
                            Circle().fill(Color(red: 0.20, green: 0.13, blue: 0.10))
                                .frame(width: size * 0.055, height: size * 0.075)
                        }
                        .offset(y: -size * 0.015)
                        HStack(spacing: size * 0.39) {
                            Circle().fill(.pink.opacity(0.48)).frame(width: size * 0.11, height: size * 0.065)
                            Circle().fill(.pink.opacity(0.48)).frame(width: size * 0.11, height: size * 0.065)
                        }
                        .offset(y: size * 0.09)
                        Smile(mood: mood)
                            .stroke(Color(red: 0.28, green: 0.16, blue: 0.12), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                            .frame(width: size * 0.16, height: size * 0.09)
                            .offset(y: size * 0.105)
                    }
                }
                .offset(y: size * 0.12)

            HStack(spacing: -size * 0.04) {
                Ellipse()
                    .fill(Color(red: 0.35, green: 0.62, blue: 0.30))
                    .frame(width: size * 0.18, height: size * 0.34)
                    .rotationEffect(.degrees(-34))
                Ellipse()
                    .fill(Color(red: 0.48, green: 0.73, blue: 0.34))
                    .frame(width: size * 0.18, height: size * 0.34)
                    .rotationEffect(.degrees(34))
            }
            .overlay(alignment: .bottom) {
                Capsule().fill(Color(red: 0.28, green: 0.48, blue: 0.23))
                    .frame(width: 3, height: size * 0.17)
                    .offset(y: size * 0.025)
            }
            .offset(y: -size * 0.30)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(mood < 25 ? "Грустный Бульба" : "Счастливый Бульба")
    }
}

private struct Smile: Shape {
    var mood: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if mood < 25 {
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY))
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY))
        }
        return path
    }
}
