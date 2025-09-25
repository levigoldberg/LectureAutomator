import Foundation
import Speech
import AVFoundation
import Combine
import AppKit

final class TranscriptionManager: NSObject, ObservableObject {
    static let shared = TranscriptionManager()

    @Published var transcript: String = ""
    @Published var isTranscribing = false
    @Published var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    @Published var lastSavedURL: URL?
    @Published var errorMessage: String?
    @Published var autoSaveEnabled: Bool = true
    @Published var resetAfterSaving: Bool = false

    private let speechRecognizer = SFSpeechRecognizer()
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var cancellables = Set<AnyCancellable>()

    private var accumulatedText = ""
    private var currentPartial = ""
    private let transcriptionQueue = DispatchQueue(label: "com.lectureautomator.transcription")

    var selectedFolderURL: URL? {
        didSet {
            persistSelectedFolder()
        }
    }

    private override init() {
        if let savedPath = UserDefaults.standard.url(forKey: UserDefaults.Keys.selectedFolder) {
            selectedFolderURL = savedPath
        }
        autoSaveEnabled = UserDefaults.standard.object(forKey: UserDefaults.Keys.autoSave) as? Bool ?? true
        resetAfterSaving = UserDefaults.standard.bool(forKey: UserDefaults.Keys.resetAfterSaving)
        super.init()
        observeSettings()
    }

    // MARK: Permissions

    func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.authorizationStatus = status
                if status == .authorized {
                    self?.requestMicrophonePermission()
                } else if status == .denied {
                    self?.errorMessage = "Enable Speech Recognition in System Settings."
                }
            }
        }
    }

    private func requestMicrophonePermission() {
        #if os(macOS)
        // macOS prompts automatically on first microphone use.
        #else
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                if !granted {
                    self?.errorMessage = "Microphone access is required."
                }
            }
        }
        #endif
    }

    func openSystemPreferences() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_SpeechRecognition") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    // MARK: Transcription control

    func startTranscribing() {
        guard !isTranscribing else { return }
        guard speechRecognizer != nil else {
            errorMessage = "Speech recognition is not available for your locale."
            return
        }
        guard authorizationStatus == .authorized else {
            errorMessage = "Awaiting speech recognition permissions."
            requestPermissions()
            return
        }

        errorMessage = nil
        lastSavedURL = nil

        resetTranscript()

        transcriptionQueue.async { [weak self] in
            self?.startRecognitionSession()
        }
    }

    private func startRecognitionSession() {
        recognitionTask?.cancel()
        recognitionTask = nil

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        recognitionRequest = request

        configureAudioSession()

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()

        do {
            try audioEngine.start()
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.errorMessage = "Failed to start audio engine: \(error.localizedDescription)"
            }
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.isTranscribing = true
        }

        recognitionTask = speechRecognizer?.recognitionTask(with: request, resultHandler: { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                self.handleRecognition(result)
            }

            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = "Recognition error: \(error.localizedDescription)"
                    self.stopTranscribing(saveAfterStop: false)
                }
            } else if result?.isFinal == true {
                DispatchQueue.main.async {
                    self.stopTranscribing(saveAfterStop: true)
                }
            }
        })
    }

    private func configureAudioSession() {
        #if os(macOS)
        audioEngine.reset()
        #else
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.errorMessage = "Audio session error: \(error.localizedDescription)"
            }
        }
        #endif
    }

    func stopTranscribing(saveAfterStop: Bool) {
        guard isTranscribing else { return }

        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil

        DispatchQueue.main.async {
            self.isTranscribing = false
            if saveAfterStop && self.autoSaveEnabled {
                self.saveTranscript()
            }
        }
    }

    func saveTranscriptManually() {
        saveTranscript()
    }

    private func saveTranscript() {
        guard let folderURL = selectedFolderURL else {
            errorMessage = "Choose a folder before saving."
            return
        }

        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Transcript is empty."
            return
        }

        do {
            let fileURL = try DocxExporter.export(transcript: trimmed, to: folderURL)
            DispatchQueue.main.async {
                self.lastSavedURL = fileURL
                self.errorMessage = nil
                if self.resetAfterSaving {
                    self.resetTranscript()
                }
            }
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = "Failed to save: \(error.localizedDescription)"
            }
        }
    }

    private func resetTranscript() {
        if Thread.isMainThread {
            transcript = ""
        } else {
            DispatchQueue.main.sync {
                transcript = ""
            }
        }
        accumulatedText = ""
        currentPartial = ""
    }

    private func handleRecognition(_ result: SFSpeechRecognitionResult) {
        let transcription = result.bestTranscription.formattedString

        if result.isFinal {
            if accumulatedText.isEmpty {
                accumulatedText = transcription
            } else {
                accumulatedText += "\n" + transcription
            }
            currentPartial = ""
        } else {
            currentPartial = transcription
        }

        DispatchQueue.main.async {
            let preview: String
            if self.currentPartial.isEmpty {
                preview = self.accumulatedText
            } else if self.accumulatedText.isEmpty {
                preview = self.currentPartial
            } else {
                preview = self.accumulatedText + "\n" + self.currentPartial
            }
            self.transcript = preview
        }
    }

    func updateSelectedFolder(_ url: URL) {
        selectedFolderURL = url
    }

    private func persistSelectedFolder() {
        if let url = selectedFolderURL {
            UserDefaults.standard.set(url, forKey: UserDefaults.Keys.selectedFolder)
        } else {
            UserDefaults.standard.removeObject(forKey: UserDefaults.Keys.selectedFolder)
        }
    }

    private func observeSettings() {
        $autoSaveEnabled
            .dropFirst()
            .sink { value in
                UserDefaults.standard.set(value, forKey: UserDefaults.Keys.autoSave)
            }
            .store(in: &cancellables)

        $resetAfterSaving
            .dropFirst()
            .sink { value in
                UserDefaults.standard.set(value, forKey: UserDefaults.Keys.resetAfterSaving)
            }
            .store(in: &cancellables)
    }
}

private extension UserDefaults {
    struct Keys {
        static let selectedFolder = "com.lectureautomator.selectedFolder"
        static let autoSave = "com.lectureautomator.autoSave"
        static let resetAfterSaving = "com.lectureautomator.resetAfterSaving"
    }
}
