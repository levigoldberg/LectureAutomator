# LectureAutomator

LectureAutomator is a macOS desktop app that continuously transcribes lectures in the background while you multitask. When you stop recording, the transcript is written to a Word (`.docx`) document inside a folder that you choose.

## Features

- 🔊 Continuous background speech recognition powered by Apple's Speech framework.
- 📝 Live transcript viewer that you can copy or edit while recording continues.
- 💾 Automatic `.docx` export (using rich text export APIs) when you stop or on demand.
- 📁 Persistent folder selection so transcripts always land where you expect.
- 🧰 Menu bar access to quickly start or stop recording without leaving your current app.

## Requirements

- macOS 12.0 Monterey or later.
- Xcode 14 or later.
- A Mac with an active internet connection (for Apple's speech recognition service).

## Getting Started

1. Open `LectureAutomator.xcodeproj` in Xcode.
2. Select the *LectureAutomator* scheme and run it (`⌘R`).
3. At first launch, grant microphone and speech recognition access when prompted.
4. Use the **Choose Folder** button to pick where transcripts should be stored.
5. Press **Start** to begin recording. You can now switch to other tasks; the menu bar item shows the current status.
6. Hit **Stop** (either from the main window or the menu bar) when the lecture is done. The app will save a timestamped `.docx` file to your chosen folder. You can also manually trigger **Save Transcript** at any time.

## Project Structure

```
LectureAutomator/
├─ LectureAutomator.xcodeproj      # Xcode project for the macOS app
├─ LectureAutomator/
│  ├─ LectureAutomatorApp.swift    # App entry point & settings scene
│  ├─ ContentView.swift            # Main SwiftUI interface
│  ├─ Managers/
│  │  └─ TranscriptionManager.swift# Speech recognition controller
│  ├─ Utilities/
│  │  ├─ DocxExporter.swift        # Writes transcripts to .docx
│  │  └─ StatusItemController.swift# Menu bar integration
│  ├─ Views/
│  │  ├─ FolderPickerButton.swift  # Folder selection helper view
│  │  └─ SettingsView.swift        # App settings window
│  ├─ Assets.xcassets/             # Asset catalog & placeholder app icon
│  └─ Resources/
│     └─ Info.plist                # Application Info.plist
└─ README.md
```

## Exported Documents

Exported files are named with the pattern `Lecture_YYYY-MM-DD_at_HHmmss.docx` and contain the full transcript formatted as a Word document using the system font for easy sharing or editing.

## Privacy

LectureAutomator only records audio locally and sends it to Apple's speech service for transcription. Choose a private folder for transcripts if they contain sensitive information.
