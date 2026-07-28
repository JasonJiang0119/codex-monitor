import AppKit
import CodexMonitorCore
import SwiftUI

@main
struct CodexMonitorApp: App {
    @StateObject private var store = MonitorStore()

    var body: some Scene {
        MenuBarExtra {
            DashboardView(store: store)
        } label: {
            Label(store.menuTitle, systemImage: "waveform.path.ecg")
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class MonitorStore: ObservableObject {
    @Published var snapshot = MonitorSnapshot.empty
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showsSettings = false

    @AppStorage("inputPrice") var inputPrice = 1.25
    @AppStorage("cachedInputPrice") var cachedInputPrice = 0.125
    @AppStorage("outputPrice") var outputPrice = 10.0

    private var refreshTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?
    let codexHome = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")

    init() {
        refresh()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                self?.refresh()
            }
        }
    }

    deinit {
        refreshTask?.cancel()
        timerTask?.cancel()
    }

    var pricing: Pricing {
        .init(inputPerMillion: inputPrice, cachedInputPerMillion: cachedInputPrice, outputPerMillion: outputPrice)
    }

    var menuTitle: String {
        guard let rate = snapshot.primaryRate else { return "Codex" }
        return "\(Int(max(0, 100 - rate.usedPercent)))%"
    }

    func refresh() {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        let home = codexHome
        refreshTask = Task {
            let result = await Task.detached(priority: .utility) {
                CodexLogReader.loadSnapshot(codexHome: home)
            }.value
            guard !Task.isCancelled else { return }
            snapshot = result
            isLoading = false
        }
    }

    func openLogs() {
        NSWorkspace.shared.activateFileViewerSelecting([codexHome])
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }
}
