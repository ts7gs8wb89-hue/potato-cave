import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var bulba = BulbaSharedStore.load()
    @State private var showResetConfirmation = false\n    @StateObject private var cloud = BulbaCloudSync.shared\n    @State private var accountEmail = ""\n    @State private var accountPassword = ""\n    @State private var cloudBusy = false

    var body: some View {
        NavigationStack {
            ScrollView {\n            VStack(spacing: 18) {
                Spacer(minLength: 6)
                BulbaArtwork(mood: bulba.mood).frame(height: 190)
                VStack(spacing: 5) {
                    Text("Пещера Бульбы").font(.largeTitle.bold())
                    Text("День \(bulba.ageInDays) · находок: \(bulba.discoveries)")
                        .font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    Text(bulba.status).font(.headline).foregroundStyle(.secondary)
                }
                VStack(spacing: 14) {
                    NeedMeter(title: "🍎 Сытость", value: bulba.hunger)
                    NeedMeter(title: "💚 Настроение", value: bulba.mood)
                    NeedMeter(title: "🔎 Любопытство", value: bulba.curiosity)
                }
                .padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
                HStack(spacing: 10) {
                    ActionButton(title: "Погладить", symbol: "heart.fill") {
                        bulba.mood = min(100, bulba.mood + 10)
                        bulba.lastMessage = "Бульба довольно жмурится. Мр-р-р!"
                        care()
                    }
                    ActionButton(title: "Покормить", symbol: "carrot.fill") {
                        bulba.hunger = min(100, bulba.hunger + 22)
                        bulba.mood = min(100, bulba.mood + 5)
                        bulba.lastMessage = "Ням-ням! Спасибо за ягодку 🍓"
                        care()
                    }
                }
                ActionButton(title: "Исследовать пещеру", symbol: "sparkles") {
                    let finds = [
                        "Бульба нашёл сверкающий кристалл 💎",
                        "Бульба познакомился с улиткой 🐌",
                        "В пещере вырос необычный гриб 🍄",
                        "Бульба заметил волшебную искру ✨",
                        "К Бульбе прилетела бабочка 🦋"
                    ]
                    bulba.curiosity = min(100, bulba.curiosity + 16)
                    bulba.mood = min(100, bulba.mood + 8)
                    bulba.discoveries += 1
                    bulba.lastMessage = finds.randomElement() ?? "Бульба изучает пещеру."
                    care()
                }
                Text(bulba.lastMessage)
                    .font(.subheadline).multilineTextAlignment(.center)
                    .foregroundStyle(.secondary).frame(minHeight: 38)
                Spacer(minLength: 6)
                Text("Добавь виджет Potato Cave на экран «Домой», чтобы Бульба всегда был рядом.")
                    .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { bulba = BulbaSharedStore.load() } label: {
                        Image(systemName: "arrow.clockwise")
                    }.accessibilityLabel("Обновить состояние")
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button { showResetConfirmation = true } label: {
                        Image(systemName: "arrow.counterclockwise")
                    }.accessibilityLabel("Начать заново")
                }
            }
            .confirmationDialog("Начать жизнь Бульбы заново?", isPresented: $showResetConfirmation, titleVisibility: .visible) {
                Button("Начать заново", role: .destructive) {
                    bulba = BulbaSnapshot()
                    BulbaSharedStore.save(bulba)
                }
            } message: {
                Text("Текущие показатели и находки будут сброшены.")
            }
        }
        .onAppear { refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
    }

    private var cloudPanel: some View {\n        VStack(alignment: .leading, spacing: 12) {\n            Label("Облачное сохранение", systemImage: "icloud.fill")\n                .font(.headline)\n            Text(cloud.status).font(.caption).foregroundStyle(.secondary)\n\n            if cloud.signedIn {\n                Text("Аккаунт: \\(cloud.email.isEmpty ? "подключён" : cloud.email)")\n                    .font(.footnote).foregroundStyle(.secondary)\n                HStack {\n                    Button { Task { await restoreFromCloud() } } label: { Label("Загрузить", systemImage: "arrow.down.cloud") }\n                    Button { Task { await syncToCloud() } } label: { Label("Сохранить", systemImage: "arrow.up.cloud") }\n                }.buttonStyle(.borderedProminent).tint(Color(red: 0.24, green: 0.39, blue: 0.28))\n                Button("Выйти из аккаунта", role: .destructive) { cloud.signOut() }\n                    .font(.footnote)\n            } else {\n                TextField("Электронная почта", text: $accountEmail)\n                    .textInputAutocapitalization(.never).keyboardType(.emailAddress).autocorrectionDisabled()\n                    .textFieldStyle(.roundedBorder)\n                SecureField("Пароль (от 6 символов)", text: $accountPassword)\n                    .textFieldStyle(.roundedBorder)\n                HStack {\n                    Button("Войти") { Task { await authenticate(create: false) } }\n                    Button("Создать аккаунт") { Task { await authenticate(create: true) } }\n                }\n                .buttonStyle(.borderedProminent).tint(Color(red: 0.24, green: 0.39, blue: 0.28))\n                .disabled(cloudBusy || accountEmail.isEmpty || accountPassword.count < 6)\n            }\n        }\n        .padding()\n        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))\n    }\n\n    private func authenticate(create: Bool) async {\n        cloudBusy = true\n        defer { cloudBusy = false }\n        do {\n            if create { try await cloud.signUp(email: accountEmail.trimmingCharacters(in: .whitespacesAndNewlines), password: accountPassword) }\n            else { try await cloud.signIn(email: accountEmail.trimmingCharacters(in: .whitespacesAndNewlines), password: accountPassword) }\n            if let remote = try await cloud.restore() {\n                bulba = remote\n                BulbaSharedStore.save(bulba)\n            } else {\n                try await cloud.sync(bulba)\n            }\n            accountPassword = ""\n        } catch {\n            cloud.setStatus(error.localizedDescription)\n        }\n    }\n\n    private func syncToCloud() async {\n        cloudBusy = true\n        defer { cloudBusy = false }\n        do { try await cloud.sync(bulba) }\n        catch { cloud.setStatus(error.localizedDescription) }\n    }\n\n    private func restoreFromCloud() async {\n        cloudBusy = true\n        defer { cloudBusy = false }\n        do {\n            if let remote = try await cloud.restore() {\n                bulba = remote\n                BulbaSharedStore.save(bulba)\n            }\n        } catch { cloud.setStatus(error.localizedDescription) }\n    }\n\n    private func care() {
        bulba.recordCare()
        persist()
    }
    private func refresh() { bulba = BulbaSharedStore.load() }
    private func persist() { BulbaSharedStore.save(bulba) }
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
                .font(.subheadline.bold()).frame(maxWidth: .infinity)
                .padding(.vertical, 13)
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 0.24, green: 0.39, blue: 0.28))
    }
}

