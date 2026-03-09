import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';

final audioRecordingProvider = Provider<AudioRecordingService>((ref) => AudioRecordingService());

class AudioRecordingService {
  final AudioRecorder _audioRecorder = AudioRecorder();
  String? _currentPath;

  /// Check and request microphone permissions
  Future<bool> checkPermission() async {
    return await _audioRecorder.hasPermission();
  }

  /// Start recording 16kHz Mono WAV (Whisper requirement)
  Future<String?> startRecording() async {
    try {
      if (await checkPermission()) {
        final dir = await getTemporaryDirectory();
        _currentPath = '${dir.path}/recitation_${DateTime.now().millisecondsSinceEpoch}.wav';

        await _audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.wav,
            sampleRate: 16000, 
            numChannels: 1, // Mono
          ),
          path: _currentPath!,
        );
        return _currentPath;
      }
    } catch (e) {
      debugPrint("Error starting record: $e");
    }
    return null;
  }

  /// Stop recording and return the absolute file path
  Future<String?> stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      return path;
    } catch (e) {
      debugPrint("Error stopping record: $e");
      return null;
    }
  }

  /// Dispose recorder
  void dispose() {
    _audioRecorder.dispose();
  }
}
