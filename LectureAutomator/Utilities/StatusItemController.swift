import AppKit
import SwiftUI

final class StatusItemController {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var popover = NSPopover()

    init() {
        configureStatusItem()
    }

    private func configureStatusItem() {
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "LectureAutomator")
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover.contentSize = NSSize(width: 360, height: 320)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: StatusItemView()
            .environmentObject(TranscriptionManager.shared))
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .maxY)
            popover.contentViewController = NSHostingController(rootView: StatusItemView()
                .environmentObject(TranscriptionManager.shared))
        }
    }
}

private struct StatusItemView: View {
    @EnvironmentObject private var manager: TranscriptionManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LectureAutomator")
                .font(.headline)
            Text(manager.isTranscribing ? "Listening in the background…" : "Idle")
                .font(.footnote)
                .foregroundColor(.secondary)
            Divider()
            Button(manager.isTranscribing ? "Stop Recording" : "Start Recording") {
                if manager.isTranscribing {
                    manager.stopTranscribing(saveAfterStop: true)
                } else {
                    manager.startTranscribing()
                }
            }
            .buttonStyle(.borderedProminent)
            Button("Open App") {
                NSApp.activate(ignoringOtherApps: true)
            }
            .buttonStyle(.link)
        }
        .padding(16)
        .frame(width: 320)
    }
}
