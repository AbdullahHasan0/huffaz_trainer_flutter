import 'dart:convert';
import 'package:flutter/services.dart';

class QuranLoader {
  Map<String, dynamic>? _simpleData;
  Map<String, dynamic>? _uthmaniData;

  /// Load both Uthmani and Simple Quran JSON files from assets
  Future<void> load() async {
    try {
      final String simpleString = await rootBundle.loadString('assets/data/quran_simple.json');
      final String uthmaniString = await rootBundle.loadString('assets/data/quran_uthmani.json');
      
      _simpleData = json.decode(simpleString);
      _uthmaniData = json.decode(uthmaniString);
    } catch (e) {
      debugPrint("Error loading Quran data: $e");
    }
  }

  /// Get all surah metadata for selection screen
  List<Map<String, dynamic>> getAllSurahs() {
    if (_simpleData == null) return [];
    
    final List surahs = _simpleData!['data']['surahs'];
    return surahs.map((s) => {
      'number': s['number'],
      'name': s['name'],
      'englishName': s['englishName'],
      'numberOfAyahs': (s['ayahs'] as List).length,
    }).toList();
  }

  /// Get specific Ayah text
  Map<String, dynamic>? getAyah(int surahNum, int ayahNum) {
    if (_simpleData == null || _uthmaniData == null) return null;

    // Find in simple
    var simpleAyahs = _simpleData!['data']['surahs'][surahNum - 1]['ayahs'];
    var ayahSimple = simpleAyahs.firstWhere((a) => a['numberInSurah'] == ayahNum, orElse: () => null);
    
    // Find in uthmani
    var uthmaniAyahs = _uthmaniData!['data']['surahs'][surahNum - 1]['ayahs'];
    var ayahUthmani = uthmaniAyahs.firstWhere((a) => a['numberInSurah'] == ayahNum, orElse: () => null);

    if (ayahSimple == null || ayahUthmani == null) return null;

    final name = _simpleData!['data']['surahs'][surahNum - 1]['englishName'];
    
    return {
      'surah_number': surahNum,
      'ayah_number': ayahNum,
      'surah_transliteration': name,
      'simple': ayahSimple['text'],
      'uthmani': ayahUthmani['text'],
    };
  }
}
