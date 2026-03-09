import 'dart:math';
import 'normalizer.dart';
import 'mistakes.dart';

class RecitationDiffer {
  /// Two-pass alignment algorithm to classify errors.
  /// First, it aligns stripped base words using Levenshtein distance.
  /// Second, for matched words, it compares the un-diacritic-stripped
  /// (Harakat) text to flag vowel/Tashkeel mistakes.
  static RecitationResult alignAndAnalyze({
    required String referenceSimple,   // Without diacritics
    required String referenceUthmani,  // With diacritics
    required String spokenText,
  }) {
    List<String> refSimpleWords = ArabicNormalizer.extractWords(ArabicNormalizer.normalize(referenceSimple));
    List<String> spokenWords = ArabicNormalizer.extractWords(ArabicNormalizer.normalize(spokenText));
    
    // Original words to compare Harakat
    List<String> refUthmaniWords = ArabicNormalizer.extractWords(referenceUthmani);
    List<String> rawSpokenWords = ArabicNormalizer.extractWords(spokenText);

    List<EditOperation> editOps = _alignWords(refSimpleWords, spokenWords);
    List<Mistake> mistakes = [];

    int refIndex = 0;
    int spokenIndex = 0;

    for (var op in editOps) {
      if (op.type == EditType.match) {
        String refOriginal = refIndex < refUthmaniWords.length ? refUthmaniWords[refIndex] : op.correctWord;
        String spokenOriginal = spokenIndex < rawSpokenWords.length ? rawSpokenWords[spokenIndex] : op.spokenWord;

        // Perform Harakat check (Pass 2)
        if (refOriginal != spokenOriginal && refOriginal.isNotEmpty && spokenOriginal.isNotEmpty) {
           mistakes.add(Mistake(
             type: WordStatus.harakat, 
             position: refIndex, 
             spokenWord: spokenOriginal, 
             correctWord: refOriginal
           ));
        }

        refIndex++;
        spokenIndex++;
      } else if (op.type == EditType.delete) {
        String refOriginal = refIndex < refUthmaniWords.length ? refUthmaniWords[refIndex] : op.correctWord;
        mistakes.add(Mistake(
          type: WordStatus.missing, 
          position: refIndex, 
          spokenWord: "", 
          correctWord: refOriginal
        ));
        refIndex++;
      } else if (op.type == EditType.insert) {
        String spokenOriginal = spokenIndex < rawSpokenWords.length ? rawSpokenWords[spokenIndex] : op.spokenWord;
        mistakes.add(Mistake(
          type: WordStatus.extra, 
          position: refIndex, 
          spokenWord: spokenOriginal, 
          correctWord: ""
        ));
        spokenIndex++;
      } else if (op.type == EditType.substitute) {
        String refOriginal = refIndex < refUthmaniWords.length ? refUthmaniWords[refIndex] : op.correctWord;
        String spokenOriginal = spokenIndex < rawSpokenWords.length ? rawSpokenWords[spokenIndex] : op.spokenWord;
        
        mistakes.add(Mistake(
          type: WordStatus.wrongWord, 
          position: refIndex, 
          spokenWord: spokenOriginal, 
          correctWord: refOriginal
        ));
        refIndex++;
        spokenIndex++;
      }
    }

    return RecitationResult(editOps: editOps, mistakes: mistakes);
  }

  static List<EditOperation> _alignWords(List<String> ref, List<String> hyp) {
    if (ref.isEmpty && hyp.isEmpty) return [];
    if (ref.isEmpty) return hyp.map((h) => EditOperation(type: EditType.insert, spokenWord: h)).toList();
    if (hyp.isEmpty) return ref.map((r) => EditOperation(type: EditType.delete, correctWord: r)).toList();

    int n = ref.length;
    int m = hyp.length;
    
    // DP matrix
    List<List<double>> dp = List.generate(n + 1, (_) => List.filled(m + 1, 0.0));
    
    // Intialization
    for (int i = 1; i <= n; i++) {
      dp[i][0] = i * 1.0;
    }
    for (int j = 1; j <= m; j++) {
      dp[0][j] = j * 1.0;
    }
    
    // Substitution cost is 1.5 to heavily penalize mismatching entire words instead of separating into extra/missing
    double subCost = 1.5;

    for (int i = 1; i <= n; i++) {
        for (int j = 1; j <= m; j++) {
            if (ref[i-1] == hyp[j-1]) {
                dp[i][j] = dp[i-1][j-1];
            } else {
                dp[i][j] = [
                    dp[i-1][j] + 1.0,           // Delete
                    dp[i][j-1] + 1.0,           // Insert
                    dp[i-1][j-1] + subCost      // Substitute
                ].reduce(min);
            }
        }
    }

    // Backtrace
    List<EditOperation> ops = [];
    int i = n;
    int j = m;

    while (i > 0 || j > 0) {
        if (i > 0 && j > 0 && ref[i-1] == hyp[j-1]) {
            ops.add(EditOperation(type: EditType.match, correctWord: ref[i-1], spokenWord: hyp[j-1]));
            i--;
            j--;
        } else if (i > 0 && j > 0 && dp[i][j] == dp[i-1][j-1] + subCost) {
            ops.add(EditOperation(type: EditType.substitute, correctWord: ref[i-1], spokenWord: hyp[j-1]));
            i--;
            j--;
        } else if (i > 0 && dp[i][j] == dp[i-1][j] + 1.0) {
            ops.add(EditOperation(type: EditType.delete, correctWord: ref[i-1]));
            i--;
        } else if (j > 0 && dp[i][j] == dp[i][j-1] + 1.0) {
            ops.add(EditOperation(type: EditType.insert, spokenWord: hyp[j-1]));
            j--;
        }
    }
    
    return ops.reversed.toList();
  }
}
