import 'package:hive/hive.dart';

part 'mistake_record.g.dart';

@HiveType(typeId: 0)
class MistakeRecord extends HiveObject {
  @HiveField(0)
  final int surahNumber;

  @HiveField(1)
  final int ayahNumber;

  @HiveField(2)
  final int wordIndex;

  @HiveField(3)
  final String mistakeType; // 'wrongWord', 'harakat', 'missing'

  @HiveField(4)
  final String correctWord;

  @HiveField(5)
  final String spokenWord;

  @HiveField(6)
  final DateTime timestamp;

  MistakeRecord({
    required this.surahNumber,
    required this.ayahNumber,
    required this.wordIndex,
    required this.mistakeType,
    required this.correctWord,
    required this.spokenWord,
    required this.timestamp,
  });
}
