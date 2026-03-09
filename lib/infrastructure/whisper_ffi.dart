import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// IMPORTANT: This requires compiling whisper.cpp to a shared library 
// (libwhisper.so for Android/Linux, whisper.dll for Windows, libwhisper.dylib for macOS/iOS)
// and bundling it with your app.

// Define the C structs and signatures for whisper.cpp
final class WhisperContext extends Opaque {}
final class WhisperState extends Opaque {}

// whisper_init_from_file_with_params(const char * path_model, struct whisper_context_params params);
typedef NativeWhisperInit = Pointer<WhisperContext> Function(Pointer<Utf8> pathModel, WhisperContextParams params);
typedef DartWhisperInit = Pointer<WhisperContext> Function(Pointer<Utf8> pathModel, WhisperContextParams params);

// whisper_full(struct whisper_context * ctx, struct whisper_full_params params, const float * samples, int n_samples);
typedef NativeWhisperFull = Int32 Function(Pointer<WhisperContext> ctx, WhisperFullParams params, Pointer<Float> samples, Int32 nSamples);
typedef DartWhisperFull = int Function(Pointer<WhisperContext> ctx, WhisperFullParams params, Pointer<Float> samples, int nSamples);

// whisper_full_get_segment_text(struct whisper_context * ctx, int i_segment);
typedef NativeWhisperGetText = Pointer<Utf8> Function(Pointer<WhisperContext> ctx, Int32 iSegment);
typedef DartWhisperGetText = Pointer<Utf8> Function(Pointer<WhisperContext> ctx, int iSegment);

// whisper_full_n_segments(struct whisper_context * ctx);
typedef NativeWhisperNSegments = Int32 Function(Pointer<WhisperContext> ctx);
typedef DartWhisperNSegments = int Function(Pointer<WhisperContext> ctx);

// whisper_free(struct whisper_context * ctx);
typedef NativeWhisperFree = Void Function(Pointer<WhisperContext> ctx);
typedef DartWhisperFree = void Function(Pointer<WhisperContext> ctx);

// Simple struct passing (requires exact byte alignment as in C)
// Note: In real production, use ffigen to generate these from whisper.h
final class WhisperContextParams extends Struct {
  @Bool() external bool useGpu;
}
final class WhisperFullParams extends Struct {
  @Int32() external int strategy; // 0 for GREEDY
  @Int32() external int nThreads;
  @Int32() external int maxLen;
  @Bool() external bool translate;
  @Bool() external bool noContext;
  // ... many other fields omitted for brevity to map to default whisper.h
// FFIGEN should be used for full bindings to ensure memory safety
}

final whisperEngineProvider = Provider<WhisperEngineFFI>((ref) => WhisperEngineFFI());

/// A wrapper class demonstrating how to call the FFI bindings
class WhisperEngineFFI {
  late DynamicLibrary _lib;
  Pointer<WhisperContext>? _ctx;

  // Function pointers
  late DartWhisperInit _init;
  late DartWhisperFull _full;
  late DartWhisperGetText _getText;
  late DartWhisperNSegments _nSegments;
  late DartWhisperFree _free;

  WhisperEngineFFI() {
    _loadLibrary();
  }

  void _loadLibrary() {
    // Load the platform-specific shared library
    if (Platform.isAndroid || Platform.isLinux) {
      _lib = DynamicLibrary.open('libwhisper.so');
    } else if (Platform.isIOS || Platform.isMacOS) {
      _lib = DynamicLibrary.process(); // Or whisper.framework
    } else if (Platform.isWindows) {
      _lib = DynamicLibrary.open('whisper.dll');
    }

    _init = _lib.lookupFunction<NativeWhisperInit, DartWhisperInit>('whisper_init_from_file_with_params');
    _full = _lib.lookupFunction<NativeWhisperFull, DartWhisperFull>('whisper_full_with_state'); 
    _getText = _lib.lookupFunction<NativeWhisperGetText, DartWhisperGetText>('whisper_full_get_segment_text');
    _nSegments = _lib.lookupFunction<NativeWhisperNSegments, DartWhisperNSegments>('whisper_full_n_segments');
    _free = _lib.lookupFunction<NativeWhisperFree, DartWhisperFree>('whisper_free');
  }

  Future<void> initModel(String modelPath) async {
    final pathPtr = modelPath.toNativeUtf8();
    
    // Create zeroed params
    final paramsPtr = calloc<WhisperContextParams>();
    paramsPtr.ref.useGpu = false; // Set true if compiled with OpenBLAS/CoreML/Vulkan

    _ctx = _init(pathPtr, paramsPtr.ref);
    
    calloc.free(pathPtr);
    calloc.free(paramsPtr);
  }

  /// Takes normalized float audio samples (-1.0 to 1.0) and transcribes
  Future<String> transcribe(List<double> samples) async {
    if (_ctx == null) return "";

    // 1. Allocate native memory for audio samples
    final samplesPtr = calloc<Float>(samples.length);
    for (int i = 0; i < samples.length; i++) {
      samplesPtr[i] = samples[i];
    }

    // 2. Setup full params (GREEDY, 4 threads, etc via FFI)
    // Note: Due to struct size/alignment complexities, it is highly
    // recommended to use `ffigen` on the original whisper.h rather than
    // manual struct definition.
    final paramsPtr = calloc<WhisperFullParams>();
    paramsPtr.ref.strategy = 0; // Simple greedy decodimg
    paramsPtr.ref.nThreads = 4;
    // ...

    // 3. Run inference!
    _full(_ctx!, paramsPtr.ref, samplesPtr, samples.length);

    // 4. Extract text segments
    final numSegments = _nSegments(_ctx!);
    String fullTranscription = "";
    
    for (int i = 0; i < numSegments; i++) {
      final textPtr = _getText(_ctx!, i);
      fullTranscription += textPtr.toDartString();
    }

    // Clean up
    calloc.free(samplesPtr);
    calloc.free(paramsPtr);

    return fullTranscription.trim();
  }

  /// Helper to load 16-bit PCM WAV and convert to Float32
  static List<double> loadWavSamples(String filePath) {
    final file = File(filePath);
    final bytes = file.readAsBytesSync();
    
    // Skip 44-byte WAV header
    final pcmData = bytes.sublist(44);
    
    // Interpret as 16-bit signed integers
    final int16List = pcmData.buffer.asInt16List(pcmData.offsetInBytes, pcmData.lengthInBytes ~/ 2);
    
    // Convert to Float32 (-1.0 to 1.0)
    return int16List.map((sample) => sample / 32768.0).toList();
  }

  void dispose() {
    if (_ctx != null) {
      _free(_ctx!);
      _ctx = null;
    }
  }
}
