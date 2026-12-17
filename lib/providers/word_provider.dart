import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_item.dart';

class WordProvider extends ChangeNotifier {
  static const String _storageKey = 'catchword_saved_words_v1';

  List<WordItem> _words = [];
  String _searchQuery = '';
  bool _onlyFavorites = false;
  bool _isLoading = true;

  List<WordItem> get words {
    return _words.where((item) {
      final matchesFavorite = !_onlyFavorites || item.isFavorite;
      final matchesQuery = _searchQuery.isEmpty ||
          item.word.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.contextSentence.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesFavorite && matchesQuery;
    }).toList();
  }

  int get totalCount => _words.length;
  String get searchQuery => _searchQuery;
  bool get onlyFavorites => _onlyFavorites;
  bool get isLoading => _isLoading;

  WordProvider() {
    loadWords();
  }

  Future<void> loadWords() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(_storageKey) ?? [];
      _words = rawList.map((e) => WordItem.fromJson(e)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('Error loading words: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = _words.map((e) => e.toJson()).toList();
    await prefs.setStringList(_storageKey, rawList);
  }

  Future<bool> addWord(String word, {String contextSentence = ''}) async {
    final trimmed = word.trim();
    if (trimmed.isEmpty) return false;

    final exists = _words.any(
      (item) => item.word.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return false;

    final newItem = WordItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      word: trimmed,
      contextSentence: contextSentence.trim(),
      createdAt: DateTime.now(),
    );

    _words.insert(0, newItem);
    notifyListeners();
    await _saveToPrefs();
    return true;
  }

  Future<void> toggleFavorite(String id) async {
    final index = _words.indexWhere((item) => item.id == id);
    if (index != -1) {
      _words[index].isFavorite = !_words[index].isFavorite;
      notifyListeners();
      await _saveToPrefs();
    }
  }

  Future<void> deleteWord(String id) async {
    _words.removeWhere((item) => item.id == id);
    notifyListeners();
    await _saveToPrefs();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleOnlyFavorites() {
    _onlyFavorites = !_onlyFavorites;
    notifyListeners();
  }
}
