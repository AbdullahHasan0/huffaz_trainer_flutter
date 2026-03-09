# Huffaz Trainer (Flutter Mobile App)

This folder contains the manual scaffolding for the Huffaz Trainer mobile app, designed to be run in an online IDE like **Project IDX** by Google or **FlutLab**.

## Tarteel AI Features Included
- **Hide & Reveal UI**: Emulates Tarteel's flashcard recitation mode.
- **Two-Pass Harakat Detection**: Ported from Python, strips diacritics to check base letters (Red mistake), then compares Harakat (Orange mistake).
- **Riverpod State**: Clean separation of Domain logic from the UI.

## How to use this folder online

Since we are skipping the local 3GB+ Flutter SDK installation, here is how you build and test this code online:

### Option 1: Project IDX (Recommended)
1. Go to [Project IDX](https://idx.dev/).
2. Click **New Workspace** -> **Import a Repo** (if you put this folder on GitHub) OR choose the **Flutter Template**.
3. If you choose the Flutter Template, let it load the web/Android emulator.
4. Drag and drop all the files from `d:\Quran_Reciter\huffaz_trainer_flutter\` (this folder) to the IDX file explorer, overwriting `lib/main.dart` and `pubspec.yaml`.
5. Also, drag your `quran_simple.json` and `quran_uthmani.json` from the Python prototype into an `assets/data/` folder inside the IDX workspace.

## 🛠 Automated Setup & Compilation (Project IDX)

I have created an automation script to handle everything for you! 

### 1. The Environment
The included `.idx/dev.nix` file tells Project IDX to automatically install:
- **Flutter & Java**
- **CMake & GCC** (needed for whisper.cpp)
- **Git**

### 2. Run the Setup Script
Once you open the project in Project IDX, just run this single command in the terminal to compile `whisper.cpp` and set up the libraries:

```bash
sh setup_whisper.sh
```

**What this script does:**
1. Clones the `whisper.cpp` repository.
2. Compiles it into a shared library (`libwhisper.so`) optimized for Android.
3. Automatically places it in the correct folder (`android/app/src/main/jniLibs/arm64-v8a/`) so Flutter can find it via FFI.

### 3. The Model
The app will automatically download the AI model from HuggingFace on its first launch. You don't need to do anything!

## 🚀 Final Steps
1. Upload this folder to GitHub.
2. Open it in **Project IDX**.
3. Run `sh setup_whisper.sh` in the terminal.
4. Hit the **Run** button to launch the app!
It will build the app and show the Android emulator right in your browser!

### Option 2: FlutLab
1. Go to [FlutLab.io](https://flutlab.io/).
2. Create a new Flutter Project.
3. Copy the contents of `pubspec.yaml` into their `pubspec.yaml`.
4. Copy the contents of `lib/` (including all the `domain`, `data`, and `presentation` folders) into their `lib` folder.
5. Add the `assets/data` JSON files.
6. Hit the "Web" or "Android" build button!

### Next Steps Setup (Database & Whisper)
Right now, the `FloatingActionButton` in the app simulates the Whisper output of "الحمد لله الرحمن الرحيم" to test the UI.

To make it real inside your online IDE:
1. Initialize Hive DB in `main.dart` to save Weaknesses.
2. Bind the UI to actual audio recording using the `record` package.
3. Hook up the audio file to `whisper.cpp` using the native `ffi` bindings.
