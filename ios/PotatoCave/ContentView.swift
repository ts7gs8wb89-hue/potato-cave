import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var bulba = BulbaSharedStore.load()
    @State private var showResetConfirmation = false
    @StateObject private var cloud = BulbaCloudSync.shared
    @State private var accountEmail = ""
    @State private var accountPassword = ""
    @State private var cloudBusy = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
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

                    cloudPanel

                    Text("Добавь виджет Potato Cave на экран «Домой», чтобы Бульба всегда был рядом.")
                        .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
                }
                .padding()
            }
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
                    if cloud.signedIn { Task { await syncToCloud() } }
                }
            } message: {
                Text("Текущие показатели и находки будут сброшены.")
            }
        }
        .onAppear {
            refresh()
            // Restore the cloud copy on launch so a reinstall/new device recovers Bulba
            // even when the Keychain session survived but the App Group store did not.
            if cloud.signedIn {
                Task { await restoreFromCloud() }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
    }

    private var cloudPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Облачное сохранение", systemImage: "icloud.fill")
                .font(.headline)
            Text(cloud.status).font(.caption).foregroundStyle(.secondary)

            if cloud.signedIn {
                Text("Аккаунт: \(cloud.email.isEmpty ? "подключён" : cloud.email)")
                    .font(.footnote).foregroundStyle(.secondary)
                HStack {
                    Button { Task { await restoreFromCloud() } } label: {
                        Label("Загрузить", systemImage: "arrow.down.cloud")
                    }
                    Button { Task { await syncToCloud() } } label: {
                        Label("Сохранить", systemImage: "arrow.up.cloud")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.24, green: 0.39, blue: 0.28))
                .disabled(cloudBusy)
                Button("Выйти из аккаунта", role: .destructive) { cloud.signOut() }
                    .font(.footnote)
            } else {
                TextField("Электронная почта", text: $accountEmail)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                SecureField("Пароль (от 6 символов)", text: $accountPassword)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Button("Войти") { Task { await authenticate(create: false) } }
                    Button("Создать аккаунт") { Task { await authenticate(create: true) } }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.24, green: 0.39, blue: 0.28))
                .disabled(cloudBusy || accountEmail.isEmpty || accountPassword.count < 6)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
    }

    private func authenticate(create: Bool) async {
        cloudBusy = true
        defer { cloudBusy = false }
        do {
            let email = accountEmail.trimmingCharacters(in: .whitespacesAndNewlines)
            if create {
                try await cloud.signUp(email: email, password: accountPassword)
            } else {
                try await cloud.signIn(email: email, password: accountPassword)
            }
            if let remote = try await cloud.restore() {
                bulba = remote
                BulbaSharedStore.save(bulba)
            } else {
                try await cloud.sync(bulba)
            }
            accountPassword = ""
        } catch {
            cloud.setStatus(error.localizedDescription)
        }
    }

    private func syncToCloud() async {
        cloudBusy = true
        defer { cloudBusy = false }
        do { try await cloud.sync(bulba) }
        catch { cloud.setStatus(error.localizedDescription) }
    }

    private func restoreFromCloud() async {
        cloudBusy = true
        defer { cloudBusy = false }
        do {
            if let remote = try await cloud.restore() {
                bulba = remote
                BulbaSharedStore.save(bulba)
            }
        } catch {
            cloud.setStatus(error.localizedDescription)
        }
    }

    private func care() {
        bulba.recordCare()
        persist()
    }

    private func refresh() { bulba = BulbaSharedStore.load() }

    private func persist() {
        BulbaSharedStore.save(bulba)
        if cloud.signedIn {
            Task { try? await cloud.sync(bulba) }
        }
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
                .font(.subheadline.bold()).frame(maxWidth: .infinity)
                .padding(.vertical, 13)
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 0.24, green: 0.39, blue: 0.28))
    }
}
