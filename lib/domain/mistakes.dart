import 'package:equatable/equatable.dart';

enum EditType {
  match,
  substitute,
  insert,
  delete,
}

enum WordStatus {
  hidden,     // For Hide & Reveal mode: user hasn't reached it
  revealed,   // Word spoken correctly
  wrongWord,  // Base letters wrong (Red)
  harakat,    // Base letters correct, vowels wrong (Orange)
  missing,    // Word skipped
  extra,      // Added word that wasn't there
}

class EditOperation extends Equatable {
  final EditType type;
  final String correctWord;
  final String spokenWord;

  const EditOperation({
    required this.type,
    this.correctWord = "",
    this.spokenWord = "",
  });

  @override
  List<Object?> get props => [type, correctWord, spokenWord];

  @override
  String toString() {
    return 'EditOperation(type: $type, correct: "$correctWord", spoken: "$spokenWord")';
  }
}

class Mistake extends Equatable {
  final WordStatus type;
  final int position;
  final String spokenWord;
  final String correctWord;

  const Mistake({
    required this.type,
    required this.position,
    required this.spokenWord,
    required this.correctWord,
  });

  @override
  List<Object?> get props => [type, position, spokenWord, correctWord];

  @override
  String toString() {
    return 'Mistake(type: $type, pos: $position, spoken: "$spokenWord", correct: "$correctWord")';
  }
}

class RecitationResult {
  final List<EditOperation> editOps;
  final List<Mistake> mistakes;

  RecitationResult({
    required this.editOps,
    required this.mistakes,
  });

  bool get isPerfect => mistakes.isEmpty;
  int get mistakeCount => mistakes.length;
}
