import SwiftUI
import AppKit

struct FolderPickerButton: View {
    @EnvironmentObject private var manager: TranscriptionManager
    @State private var isHovering = false

    var body: some View {
        Button {
            presentFolderPicker()
        } label: {
            Label("Choose Folder", systemImage: "folder.badge.plus")
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isHovering ? Color.accentColor.opacity(0.15) : Color.clear)
                .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }

    private func presentFolderPicker() {
        let panel = NSOpenPanel()
        panel.prompt = "Choose"
        panel.message = "Select where LectureAutomator should save its .docx transcripts."
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.urls.first {
            manager.updateSelectedFolder(url)
        }
    }
}

struct FolderPickerButton_Previews: PreviewProvider {
    static var previews: some View {
        FolderPickerButton()
            .environmentObject(TranscriptionManager.shared)
    }
}
