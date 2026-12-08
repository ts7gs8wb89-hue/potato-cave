import SwiftUI
import WidgetKit

struct BulbaEntry: TimelineEntry {
    let date: Date
    let snapshot: BulbaSnapshot
}

struct BulbaProvider: TimelineProvider {
    func placeholder(in context: Context) -> BulbaEntry {
        BulbaEntry(date: .now, snapshot: BulbaSnapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (BulbaEntry) -> Void) {
        completion(BulbaEntry(date: .now, snapshot: BulbaSharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BulbaEntry>) -> Void) {
        let snapshot = BulbaSharedStore.load()
        let entry = BulbaEntry(date: .now, snapshot: snapshot)
        // iOS may refresh later than requested; the app also reloads timelines after care actions.
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 20, to: .now)
            ?? .now.addingTimeInterval(1200)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct BulbaWidgetView: View {
    let entry: BulbaEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(spacing: family == .systemSmall ? 3 : 7) {
            HStack {
                Text("POTATO CAVE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                Spacer()
                Text("ДЕНЬ \(entry.snapshot.ageInDays)")
                    .font(.system(size: 8, weight: .bold))
            }
            .foregroundStyle(.secondary)

            Spacer(minLength: 0)
            Text("🌱").font(.system(size: family == .systemSmall ? 20 : 25))
                .padding(.bottom, -12)
            Text("🥔")
                .font(.system(size: family == .systemSmall ? 62 : 76))
                .shadow(color: .brown.opacity(0.15), radius: 5, y: 4)
            Text(entry.snapshot.status)
                .font(.system(size: 11, weight: .semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)

            HStack(spacing: 10) {
                Label("\(entry.snapshot.hunger)%", systemImage: "fork.knife")
                Label("\(entry.snapshot.mood)%", systemImage: "heart.fill")
                if family == .systemMedium {
                    Label("\(entry.snapshot.curiosity)%", systemImage: "sparkle")
                }
            }
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(.secondary)

            if family == .systemMedium {
                Text(entry.snapshot.lastMessage)
                    .font(.system(size: 10))
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .containerBackground(Color(red: 0.96, green: 0.94, blue: 0.87), for: .widget)
        .widgetURL(URL(string: "potatocave://home"))
    }
}

struct BulbaWidget: Widget {
    let kind = "BulbaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BulbaProvider()) { entry in
            BulbaWidgetView(entry: entry)
        }
        .configurationDisplayName("Бульба")
        .description("Сытость, настроение и маленькая жизнь твоего картофельного друга.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct PotatoCaveWidgetBundle: WidgetBundle {
    var body: some Widget {
        BulbaWidget()
    }
}
