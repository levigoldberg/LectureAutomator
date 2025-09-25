import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var manager: TranscriptionManager

    var body: some View {
        Form {
            Section(header: Text("Storage")) {
                FolderPickerButton()
                if let folder = manager.selectedFolderURL {
                    Text(folder.path)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                } else {
                    Text("Choose a folder where LectureAutomator will store Word documents.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }

            Section(header: Text("Transcription")) {
                Toggle("Auto-save when stopping", isOn: $manager.autoSaveEnabled)
                Toggle("Reset transcript after saving", isOn: $manager.resetAfterSaving)
            }
        }
        .padding()
        .frame(minWidth: 320)
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .environmentObject(TranscriptionManager.shared)
    }
}
