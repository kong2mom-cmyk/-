import 'dart:convert';

class WordItem {
  final String id;
  final String word;
  final String contextSentence;
  final DateTime createdAt;
  bool isFavorite;

  WordItem({
    required this.id,
    required this.word,
    this.contextSentence = '',
    required this.createdAt,
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'word': word,
      'contextSentence': contextSentence,
      'createdAt': createdAt.toIso8601String(),
      'isFavorite': isFavorite,
    };
  }

  factory WordItem.fromMap(Map<String, dynamic> map) {
    return WordItem(
      id: map['id'] as String,
      word: map['word'] as String,
      contextSentence: (map['contextSentence'] ?? '') as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isFavorite: (map['isFavorite'] ?? false) as bool,
    );
  }

  String toJson() => json.encode(toMap());

  factory WordItem.fromJson(String source) =>
      WordItem.fromMap(json.decode(source) as Map<String, dynamic>);
}
