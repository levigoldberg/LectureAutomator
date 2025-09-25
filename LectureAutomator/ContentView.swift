import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var manager: TranscriptionManager
    @State private var showPermissionsAlert = false

    private var statusText: String {
        switch manager.authorizationStatus {
        case .authorized: return manager.isTranscribing ? "Transcribing…" : "Ready to transcribe"
        case .denied: return "Microphone & speech permissions denied"
        case .restricted: return "Speech recognition restricted on this device"
        case .notDetermined: return "Awaiting permission"
        @unknown default: return "Unknown authorization state"
        }
    }

    private var statusColor: Color {
        manager.isTranscribing ? .green : .secondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            transcriptSection
            controls
            footer
        }
        .padding(24)
        .frame(minWidth: 640, minHeight: 480)
        .background(Color(nsColor: .textBackgroundColor))
        .alert("Permissions Needed", isPresented: $showPermissionsAlert, actions: {
            Button("Open Settings") {
                manager.openSystemPreferences()
            }
            Button("Dismiss", role: .cancel) {}
        }, message: {
            Text("LectureAutomator requires access to your microphone and speech recognition to capture lectures.")
        })
        .onChange(of: manager.authorizationStatus) { status in
            if status == .denied || status == .restricted {
                showPermissionsAlert = true
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("LectureAutomator")
                .font(.largeTitle)
                .bold()
            Text("Continuous lecture transcription that runs safely in the background. Start listening, then switch to other work while the app captures everything.")
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)
                Text(statusText)
                    .font(.callout)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var transcriptSection: some View {
        GroupBox(label: Label("Live Transcript", systemImage: "waveform").font(.headline)) {
            ScrollView {
                Text(manager.transcript.isEmpty ? "Your transcript will appear here." : manager.transcript)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .textSelection(.enabled)
            }
            .frame(maxHeight: .infinity)
        }
    }

    private var controls: some View {
        HStack(spacing: 16) {
            Button {
                toggleTranscription()
            } label: {
                Label(manager.isTranscribing ? "Stop" : "Start", systemImage: manager.isTranscribing ? "stop.circle" : "play.circle")
                    .font(.title2)
            }
            .buttonStyle(.borderedProminent)

            Button {
                manager.saveTranscriptManually()
            } label: {
                Label("Save Transcript", systemImage: "doc.badge.arrow.down")
            }
            .disabled(manager.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || manager.selectedFolderURL == nil)

            Spacer()

            FolderPickerButton()
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let folder = manager.selectedFolderURL {
                Label(folder.path, systemImage: "folder")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            } else {
                Label("Choose a folder to store .docx transcripts", systemImage: "folder")
                    .font(.callout)
                    .foregroundColor(.secondary)
            }

            if let lastSavedURL = manager.lastSavedURL {
                Label("Saved: \(lastSavedURL.lastPathComponent)", systemImage: "checkmark.circle")
                    .font(.callout)
                    .foregroundColor(.green)
            }

            if let errorMessage = manager.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundColor(.red)
            }
        }
    }

    private func toggleTranscription() {
        switch manager.authorizationStatus {
        case .authorized:
            if manager.isTranscribing {
                manager.stopTranscribing(saveAfterStop: true)
            } else {
                manager.startTranscribing()
            }
        case .denied, .restricted:
            showPermissionsAlert = true
        case .notDetermined:
            manager.requestPermissions()
        @unknown default:
            break
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(TranscriptionManager.shared)
    }
}
