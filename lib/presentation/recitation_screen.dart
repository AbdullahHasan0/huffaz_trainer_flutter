import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/mistakes.dart';
import '../domain/differ.dart';
import '../data/quran_loader.dart';
import '../data/weakness_repository.dart';
import '../infrastructure/model_downloader.dart';
import '../main.dart'; // To access weaknessRepositoryProvider

import '../infrastructure/whisper_ffi.dart';
import '../infrastructure/audio_recorder.dart';

// Provide the active Ayah data
final ayahProvider = StateProvider<Map<String, dynamic>?>((ref) => null);

// Provide the current recitation result
final recitationResultProvider = StateProvider<RecitationResult?>((ref) => null);

// State for recording and processing
final isRecordingProvider = StateProvider<bool>((ref) => false);
final isProcessingProvider = StateProvider<bool>((ref) => false);

class RecitationScreen extends ConsumerStatefulWidget {
  final QuranLoader loader;

  const RecitationScreen({super.key, required this.loader});

  @override
  ConsumerState<RecitationScreen> createState() => _RecitationScreenState();
}

class _RecitationScreenState extends ConsumerState<RecitationScreen> {
  @override
  void initState() {
    super.initState();
    // Start downloading the Whisper model as soon as the screen opens
    Future.microtask(() async {
      final modelPath = await ModelDownloader.ensureModelDownloaded(ref);
      if (modelPath != null) {
        // Initialize the FFI engine with the downloaded model
        await ref.read(whisperEngineProvider).initModel(modelPath);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ayahInfo = ref.watch(ayahProvider);
    final result = ref.watch(recitationResultProvider);
    final downloadProgress = ref.watch(downloadProgressProvider);
    final modelPath = ref.watch(modelPathProvider);
    final isModelReady = modelPath != null;
    final isRecording = ref.watch(isRecordingProvider);
    final isProcessing = ref.watch(isProcessingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memorization Practice'),
        centerTitle: true,
      ),
      body: ayahInfo == null 
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                _buildRecitationView(context, ref, ayahInfo, result),
                if (isProcessing)
                  const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text("Analyzing Recitation..."),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: isModelReady 
          ? null 
          : _buildDownloadProgress(downloadProgress),
      floatingActionButton: isModelReady ? FloatingActionButton.extended(
        backgroundColor: isRecording ? Colors.red : Colors.teal,
        onPressed: isProcessing ? null : () => _handleMicTap(ref, ayahInfo!),
        icon: Icon(isRecording ? Icons.stop : Icons.mic),
        label: Text(isRecording ? 'Tap to Stop' : 'Tap to Recite'),
      ) : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Future<void> _handleMicTap(WidgetRef ref, Map<String, dynamic> ayahInfo) async {
    final recorder = ref.read(audioRecordingProvider);
    final whisper = ref.read(whisperEngineProvider);
    final isRecording = ref.read(isRecordingProvider);

    if (!isRecording) {
      // START RECORDING
      final path = await recorder.startRecording();
      if (path != null) {
        ref.read(isRecordingProvider.notifier).state = true;
      }
    } else {
      // STOP & TRANSCRIBE
      ref.read(isRecordingProvider.notifier).state = false;
      ref.read(isProcessingProvider.notifier).state = true;

      try {
        final path = await recorder.stopRecording();
        if (path != null) {
          // 1. Read WAV and convert to float samples
          final samples = WhisperEngineFFI.loadWavSamples(path);
          
          // 2. Run Whisper inference
          final transcription = await whisper.transcribe(samples);
          
          // 3. Compare with reference
          final analysis = RecitationDiffer.alignAndAnalyze(
            referenceSimple: ayahInfo['simple'] ?? "",
            referenceUthmani: ayahInfo['uthmani'] ?? "",
            spokenText: transcription,
          );
          
          ref.read(recitationResultProvider.notifier).state = analysis;

          // 4. Save mistakes
          if (analysis.mistakes.isNotEmpty) {
            ref.read(weaknessRepositoryProvider).saveMistakes(
              ayahInfo['surah_number'] ?? 0,
              ayahInfo['ayah_number'] ?? 0,
              analysis.mistakes,
            );
          }
        }
      } finally {
        ref.read(isProcessingProvider.notifier).state = false;
      }
    }
  }

  Widget _buildDownloadProgress(double progress) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      color: Colors.blueGrey.shade50,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Downloading Offline Speech Model (290MB)...",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 4),
          Text("${(progress * 100).toStringAsFixed(1)}% completed"),
        ],
      ),
    );
  }

  Widget _buildRecitationView(BuildContext context, WidgetRef ref, Map<String, dynamic> ayahInfo, RecitationResult? result) {
    if (result == null) {
      // HIDE & REVEAL INITIAL STATE
      // Show blanks or blurred text for the Ayah
      final String uthmaniText = ayahInfo['uthmani'] ?? "";
      final words = uthmaniText.split(' ');
      return Padding(
        padding: const EdgeInsets.all(24.0),
        child: Wrap(
          textDirection: TextDirection.rtl,
          spacing: 12.0,
          runSpacing: 20.0,
          children: words.map((w) => _buildHiddenWord(w)).toList(),
        ),
      );
    }

    // RESULT STATE: Display colored words based on Two-Pass Differ
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Wrap(
            textDirection: TextDirection.rtl,
            spacing: 12.0,
            runSpacing: 20.0,
            children: result.mistakes.map((m) {
              return _buildResultWord(m.correctWord, m.type);
            }).toList(),
          ),
          const SizedBox(height: 40),
          Text(
            result.isPerfect ? "Perfect! ما شاء الله" : "Mistakes found: ${result.mistakeCount}",
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          )
        ],
      ),
    );
  }

  Widget _buildHiddenWord(String word) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
      // Hide the actual text, but keep the space using transparent color
      child: Text(
        word,
        style: const TextStyle(
          fontSize: 32,
          color: Colors.transparent, 
          fontFamily: 'Uthmani',
        ),
      ),
    );
  }

  Widget _buildResultWord(String word, WordStatus status) {
    Color textColor;
    switch (status) {
      case WordStatus.revealed:
        textColor = Colors.black; // Correctly recited
        break;
      case WordStatus.wrongWord:
        textColor = Colors.red; // Base letters wrong
        break;
      case WordStatus.harakat:
        textColor = Colors.orange; // Vowels wrong
        break;
      case WordStatus.missing:
        textColor = Colors.redAccent; // Skipped
        break;
      default:
        textColor = Colors.grey;
    }

    return Text(
      word,
      style: TextStyle(
        fontSize: 32,
        color: textColor,
        fontWeight: status == WordStatus.revealed ? FontWeight.normal : FontWeight.bold,
        fontFamily: 'Uthmani',
      ),
    );
  }
}
