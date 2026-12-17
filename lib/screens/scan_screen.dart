import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../providers/word_provider.dart';
import '../services/ocr_service.dart';

class ScanScreen extends StatefulWidget {
  final ImageSource initialSource;

  const ScanScreen({super.key, required this.initialSource});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final OcrService _ocrService = OcrService();
  final TextEditingController _filterController = TextEditingController();

  File? _selectedImage;
  String _fullText = '';
  List<String> _allExtractedWords = [];
  final Set<String> _selectedWords = {};
  bool _isProcessing = false;
  String _filterText = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pickAndProcessImage(widget.initialSource);
    });
  }

  @override
  void dispose() {
    _ocrService.dispose();
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _pickAndProcessImage(ImageSource source) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('카메라 권한이 필요합니다. 설정에서 허용해 주세요.')),
          );
        }
        return;
      }
    }

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
      );
      if (picked == null) {
        if (_selectedImage == null && mounted) {
          Navigator.pop(context);
        }
        return;
      }

      setState(() {
        _isProcessing = true;
        _selectedImage = File(picked.path);
        _selectedWords.clear();
        _allExtractedWords = [];
        _fullText = '';
      });

      final result = await _ocrService.extractWordsFromImage(picked.path);

      if (mounted) {
        setState(() {
          _fullText = result.fullText;
          _allExtractedWords = result.extractedWords;
          _isProcessing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('글자 인식 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _saveSelectedWords() async {
    if (_selectedWords.isEmpty) return;

    final provider = context.read<WordProvider>();
    int savedCount = 0;

    for (final word in _selectedWords) {
      final added = await provider.addWord(
        word,
        contextSentence: _findSentenceForWord(word),
      );
      if (added) savedCount++;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedCount > 0
                ? '$savedCount개의 단어를 단어장에 저장했습니다.'
                : '이미 단어장에 등록된 단어입니다.',
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  String _findSentenceForWord(String word) {
    final lines = _fullText.split('\n');
    for (final line in lines) {
      if (line.contains(word)) {
        return line.trim();
      }
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final filteredWords = _allExtractedWords
        .where((w) => w.toLowerCase().contains(_filterText.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('단어 스캔 및 추출'),
        actions: [
          IconButton(
            tooltip: '카메라 다시 찍기',
            icon: const Icon(Icons.camera_alt_outlined),
            onPressed: () => _pickAndProcessImage(ImageSource.camera),
          ),
          IconButton(
            tooltip: '갤러리에서 선택',
            icon: const Icon(Icons.photo_library_outlined),
            onPressed: () => _pickAndProcessImage(ImageSource.gallery),
          ),
        ],
      ),
      body: _isProcessing
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('이미지에서 단어를 찾고 있습니다...'),
                ],
              ),
            )
          : Column(
              children: [
                if (_selectedImage != null)
                  Container(
                    height: 180,
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.file(_selectedImage!, fit: BoxFit.contain),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    controller: _filterController,
                    decoration: InputDecoration(
                      hintText: '추출된 단어 내 검색...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _filterText.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _filterController.clear();
                                setState(() => _filterText = '');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                    onChanged: (val) => setState(() => _filterText = val),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '찾은 단어 (${filteredWords.length}개)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (filteredWords.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (_selectedWords.length == filteredWords.length) {
                                _selectedWords.clear();
                              } else {
                                _selectedWords.addAll(filteredWords);
                              }
                            });
                          },
                          child: Text(
                            _selectedWords.length == filteredWords.length
                                ? '전체 해제'
                                : '전체 선택',
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredWords.isEmpty
                      ? const Center(
                          child: Text(
                            '인식된 단어가 없습니다.\n글자가 선명하게 보이도록 다시 촬영해 보세요.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: filteredWords.map((word) {
                              final isSelected = _selectedWords.contains(word);
                              return FilterChip(
                                label: Text(
                                  word,
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedWords.add(word);
                                    } else {
                                      _selectedWords.remove(word);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _selectedWords.isEmpty ? null : _saveSelectedWords,
            icon: const Icon(Icons.bookmark_add),
            label: Text(
              _selectedWords.isEmpty
                  ? '저장할 단어를 선택하세요'
                  : '선택한 ${_selectedWords.length}개 단어 저장하기',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
