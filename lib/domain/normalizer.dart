/// Normalizes Arabic text for comparison by removing diacritics and standardizing characters.
class ArabicNormalizer {
  // Arabic Unicode ranges for diacritics (Tashkeel)
  static final RegExp _tashkeel = RegExp(r'[\u0617-\u061A\u064B-\u0652\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]');
  
  // Tatweel (Kashida)
  static final RegExp _tatweel = RegExp(r'\u0640');
  
  // Alef variants
  static final RegExp _alefVariants = RegExp(r'[أإآٱ]');
  
  // Taa Marbuta
  static final RegExp _taaMarbuta = RegExp(r'ة');
  
  // Yaa variants
  static final RegExp _yaaVariants = RegExp(r'[ىيئ]');
  
  // Hamza standalone
  static final RegExp _hamza = RegExp(r'ء');
  
  // Waw variants
  static final RegExp _wawVariants = RegExp(r'ؤ');

  static String stripDiacritics(String text) {
    return text.replaceAll(_tashkeel, '');
  }

  static String normalize(String text) {
    if (text.isEmpty) return text;
    
    // 1. Strip all diacritics first
    String result = stripDiacritics(text);
    
    // 2. Remove tatweel (kashida)
    result = result.replaceAll(_tatweel, '');
    
    // 3. Normalize Alef variants to plain Alef (ا)
    result = result.replaceAll(_alefVariants, 'ا');
    
    // 4. Normalize Taa Marbuta to Haa (ه)
    result = result.replaceAll(_taaMarbuta, 'ه');
    
    // 5. Normalize Yaa variants to bare Yaa (ي)
    result = result.replaceAll(_yaaVariants, 'ي');
    
    // 6. Remove standalone Hamzas (aggressively for vocal comparison)
    result = result.replaceAll(_hamza, '');
    
    // 7. Normalize Waw with Hamza to plain Waw
    result = result.replaceAll(_wawVariants, 'و');
    
    // 8. Normalize whitespace (collapse multiple spaces)
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    return result;
  }

  static List<String> extractWords(String text) {
    if (text.isEmpty) return [];
    return text.trim().split(RegExp(r'\s+'));
  }
}
