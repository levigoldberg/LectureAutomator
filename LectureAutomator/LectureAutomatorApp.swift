import SwiftUI
import AppKit

@main
struct LectureAutomatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(TranscriptionManager.shared)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.automatic)

        Settings {
            SettingsView()
                .environmentObject(TranscriptionManager.shared)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        statusItemController = StatusItemController()
        TranscriptionManager.shared.requestPermissions()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
