import 'package:hive_flutter/hive_flutter.dart';
import 'models/mistake_record.dart';
import '../domain/mistakes.dart';

class WeaknessRepository {
  static const String boxName = 'mistakes_box';

  Future<void> init() async {
    await Hive.initFlutter();
    // Registering adapter - in a real project this is generated
    // For now we'll assume the user runs build_runner or we provide a mock/manual adapter
    if (!Hive.isAdapterRegistered(0)) {
      // Hive.registerAdapter(MistakeRecordAdapter()); 
    }
    await Hive.openBox<MistakeRecord>(boxName);
  }

  Future<void> saveMistakes(int surah, int ayah, List<Mistake> mistakes) async {
    final box = Hive.box<MistakeRecord>(boxName);
    final now = DateTime.now();

    for (var m in mistakes) {
      final record = MistakeRecord(
        surahNumber: surah,
        ayahNumber: ayah,
        wordIndex: m.position,
        mistakeType: _statusToString(m.type),
        correctWord: m.correctWord,
        spokenWord: m.spokenWord,
        timestamp: now,
      );
      await box.add(record);
    }
  }

  List<MistakeRecord> getAllMistakes() {
    final box = Hive.box<MistakeRecord>(boxName);
    return box.values.toList();
  }

  List<MistakeRecord> getMistakesForAyah(int surah, int ayah) {
    final box = Hive.box<MistakeRecord>(boxName);
    return box.values.where((m) => m.surahNumber == surah && m.ayahNumber == ayah).toList();
  }

  String _statusToString(WordStatus status) {
    switch (status) {
      case WordStatus.wrongWord: return 'wrongWord';
      case WordStatus.harakat: return 'harakat';
      case WordStatus.missing: return 'missing';
      case WordStatus.extra: return 'extra';
      default: return 'unknown';
    }
  }
}
