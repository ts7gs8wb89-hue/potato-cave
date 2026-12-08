import SwiftUI

struct ContentView: View {
    @State private var bulba = BulbaSharedStore.load()

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Spacer()
                BulbaCharacter()
                    .frame(height: 180)

                Text("Пещера Бульбы")
                    .font(.largeTitle.bold())
                Text(bulba.status)
                    .font(.headline)
                    .foregroundStyle(.secondary)

                VStack(spacing: 14) {
                    NeedMeter(title: "🍎 Сытость", value: bulba.hunger)
                    NeedMeter(title: "💚 Настроение", value: bulba.mood)
                    NeedMeter(title: "🔎 Любопытство", value: bulba.curiosity)
                }
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))

                HStack(spacing: 10) {
                    ActionButton(title: "Погладить", symbol: "heart.fill") {
                        bulba.mood = min(100, bulba.mood + 10)
                        bulba.lastMessage = "Бульба довольно жмурится. Мр-р-р!"
                        persist()
                    }
                    ActionButton(title: "Покормить", symbol: "carrot.fill") {
                        bulba.hunger = min(100, bulba.hunger + 22)
                        bulba.mood = min(100, bulba.mood + 5)
                        bulba.lastMessage = "Ням-ням! Спасибо за ягодку 🍓"
                        persist()
                    }
                }
                Text(bulba.lastMessage)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Добавь виджет Potato Cave на экран «Домой», чтобы Бульба всегда был рядом.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Обновить") {
                        bulba = BulbaSharedStore.load()
                    }
                }
            }
        }
        .onAppear { bulba = BulbaSharedStore.load() }
    }

    private func persist() {
        BulbaSharedStore.save(bulba)
    }
}

private struct NeedMeter: View {
    let title: String
    let value: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text("\(value)%").monospacedDigit()
            }
            ProgressView(value: Double(value), total: 100)
                .tint(value < 25 ? .orange : .green)
        }
    }
}

private struct ActionButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 0.24, green: 0.39, blue: 0.28))
    }
}

private struct BulbaCharacter: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(.yellow.opacity(0.13))
                .frame(width: 170, height: 170)
            Text("🌱")
                .font(.system(size: 38))
                .offset(y: -58)
            Text("🥔")
                .font(.system(size: 112))
                .shadow(color: .brown.opacity(0.18), radius: 8, y: 7)
            Text("•ᴗ•")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .offset(y: 13)
        }
        .accessibilityLabel("Бульба, картофельный питомец")
    }
}
