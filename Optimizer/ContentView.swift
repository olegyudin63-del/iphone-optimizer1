import SwiftUI

struct ContentView: View {
    @State private var freeSpace: Int64 = 0
    @State private var totalSpace: Int64 = 0
    @State private var cacheSize: Int64 = 0
    @State private var isCleaning = false
    @State private var statusMessage: String?

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Память устройства")) {
                    HStack {
                        Text("Свободно")
                        Spacer()
                        Text(formatted(freeSpace))
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Всего")
                        Spacer()
                        Text(formatted(totalSpace))
                            .foregroundColor(.secondary)
                    }
                }

                Section(header: Text("Кэш приложения")) {
                    HStack {
                        Text("Занято")
                        Spacer()
                        Text(formatted(cacheSize))
                            .foregroundColor(.secondary)
                    }
                    Button(action: { cleanCache() }) {
                        HStack {
                            if isCleaning {
                                ProgressView()
                            } else {
                                Text("Очистить кэш")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    .disabled(isCleaning)
                }

                Section(header: Text("Настройки iOS")) {
                    settingsLink("Хранилище iPhone", "App-Prefs:General=IPhoneStorage")
                    settingsLink("Обновления фона", "App-Prefs:General=BackgroundAppRefresh")
                    settingsLink("Уведомления", "App-Prefs:Notifications")
                    settingsLink("Режим энергосбережения", "App-Prefs:General=Battery")
                }

                Section(header: Text("О приложении")) {
                    Text("Оптимизатор iOS. Чистит кэш приложения и показывает статистику памяти.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Оптимизатор")
            .onAppear { refreshStats() }
            .alert(item: $alertItem) { item in
                Alert(title: Text(item.title), message: Text(item.message), dismissButton: .default(Text("OK")))
            }
        }
    }

    private func settingsLink(_ title: String, _ url: String) -> some View {
        Button(action: {
            if let u = URL(string: url) {
                UIApplication.shared.open(u)
            }
        }) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func refreshStats() {
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        if let url = urls.first {
            cacheSize = directorySize(url)
        }
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()) {
            totalSpace = (attrs[.systemSize] as? Int64) ?? 0
            freeSpace = (attrs[.systemFreeSize] as? Int64) ?? 0
        }
    }

    private func directorySize(_ url: URL) -> Int64 {
        var total: Int64 = 0
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles]) else {
            return 0
        }
        for case let fileURL as URL in enumerator {
            if let size = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    private func cleanCache() {
        isCleaning = true
        statusMessage = nil
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        guard let url = urls.first else {
            isCleaning = false
            return
        }
        let fm = FileManager.default
        var removed = 0
        if let contents = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil) {
            for item in contents {
                do {
                    try fm.removeItem(at: item)
                    removed += 1
                } catch {
                    continue
                }
            }
        }
        refreshStats()
        isCleaning = false
        statusMessage = "Очищено элементов: \(removed)"
        alertItem = AlertItem(title: "Готово", message: "Очищено элементов: \(removed)")
    }

    @State private var alertItem: AlertItem?

    private func formatted(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

struct AlertItem: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}
