import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provides the download progress (0.0 to 1.0)
final downloadProgressProvider = StateProvider<double>((ref) => 0.0);

// Provides the path to the downloaded model once complete
final modelPathProvider = StateProvider<String?>((ref) => null);

class ModelDownloader {
  // Direct HuggingFace download link for the ggml bin file optimized for whisper.cpp
  static const String modelUrl = 
      "https://huggingface.co/tarteel-ai/whisper-base-ar-quran/resolve/main/ggml-model-bin";
      
  static const String modelFileName = "tarteel_whisper_base_ar.bin";

  /// Check if model is already downloaded, if not, download it.
  static Future<void> ensureModelDownloaded(WidgetRef ref) async {
    final dir = await getApplicationDocumentsDirectory();
    final modelPath = '${dir.path}/$modelFileName';
    final file = File(modelPath);

    if (await file.exists()) {
      // Already downloaded (we could check file size to be extra safe)
      ref.read(modelPathProvider.notifier).state = modelPath;
      ref.read(downloadProgressProvider.notifier).state = 1.0;
      return;
    }

    try {
      final dio = Dio();
      await dio.download(
        modelUrl,
        modelPath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            double progress = received / total;
            ref.read(downloadProgressProvider.notifier).state = progress;
          }
        },
      );
      
      // Download complete
      ref.read(modelPathProvider.notifier).state = modelPath;
    } catch (e) {
      debugPrint("Error downloading model: $e");
      // Handle error gracefully in real app (show retry button)
    }
  }
}
