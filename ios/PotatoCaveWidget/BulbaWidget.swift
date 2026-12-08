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
        let entry = BulbaEntry(date: .now, snapshot: BulbaSharedStore.load())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct BulbaWidgetView: View {
    let entry: BulbaEntry

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Text("POTATO CAVE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                Spacer()
                Image(systemName: "sparkle")
            }
            .foregroundStyle(.secondary)

            Spacer(minLength: 0)
            Text("🌱")
                .font(.system(size: 22))
                .padding(.bottom, -12)
            Text("🥔")
                .font(.system(size: 68))
                .shadow(color: .brown.opacity(0.15), radius: 5, y: 4)
            Text(entry.snapshot.status)
                .font(.system(size: 11, weight: .semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            HStack(spacing: 8) {
                Label("\(entry.snapshot.hunger)%", systemImage: "fork.knife")
                Label("\(entry.snapshot.mood)%", systemImage: "heart.fill")
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.secondary)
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
        .description("Посмотри, как поживает твой картофельный друг.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
