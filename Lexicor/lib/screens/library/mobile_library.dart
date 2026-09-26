import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/status_pill.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import '../../widgets/add_sentence_dialog.dart';

class MobileLibrary extends StatefulWidget {
  final String currentLanguage;
  const MobileLibrary({super.key, required this.currentLanguage});

  @override
  State<MobileLibrary> createState() => _MobileLibraryState();
}

class _MobileLibraryState extends State<MobileLibrary> {
  final SupabaseRepository _repo = SupabaseRepository();
  List<Sentence> _sentences = [];
  List<Sentence> _filteredSentences = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _activeFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadSentences();
  }

  @override
  void didUpdateWidget(MobileLibrary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadSentences();
    }
  }

  Future<void> _loadSentences() async {
    setState(() => _isLoading = true);
    try {
      final sentences = await _repo.getAllSentences(widget.currentLanguage);
      setState(() {
        _sentences = sentences;
        _filterSentences();
      });
    } catch (e) {
      // Handle error implicitly
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterSentences() {
    List<Sentence> list = _sentences;
    if (_activeFilter != 'All') {
      list = list.where((s) {
        if (_activeFilter == 'Mastered') return s.intervalDays > 21 || s.repetitions > 5;
        if (_activeFilter == 'Learning') return s.repetitions > 0 && s.intervalDays <= 21;
        if (_activeFilter == 'Needs Review') return s.repetitions == 0;
        return true;
      }).toList();
    }
    
    if (_searchQuery.isEmpty) {
      _filteredSentences = list;
    } else {
      _filteredSentences = list.where((s) {
        return s.targetText.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               s.englishText.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }
  }

  void _deleteSentence(Sentence s) async {
    await _repo.deleteSentence(s.id);
    _loadSentences();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await showDialog(
            context: context,
            builder: (context) => AddSentenceDialog(currentLanguage: widget.currentLanguage),
          );
          if (result == true) {
            _loadSentences();
          }
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search & Actions Bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      style: const TextStyle(color: AppColors.textPrimary),
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val;
                          _filterSentences();
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search sentences...',
                        hintStyle: const TextStyle(color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.surfaceLow,
                        prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                        suffixIcon: const Icon(Icons.mic, color: AppColors.textSecondary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(Icons.tune, color: AppColors.textPrimary),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.cyan,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Filter Carousel
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildFilterChip('All', count: _sentences.length),
                  _buildFilterChip('Mastered', dotColor: AppColors.emerald),
                  _buildFilterChip('Learning', dotColor: AppColors.amber),
                  _buildFilterChip('Workplace', icon: Icons.work_outline),
                  _buildFilterChip('Needs Review', dotColor: AppColors.error),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Swipe Affordance Banner
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.swipe_left, color: AppColors.cyan, size: 20),
                  const SizedBox(width: 8),
                  Text('Swipe to manage', style: AppTypography.bodySm.copyWith(color: AppColors.textPrimary)),
                  const Spacer(),
                  Text('Queue: 12 due', style: AppTypography.bodySm.copyWith(color: AppColors.cyanLight)),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Sentence Card Stack
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredSentences.length,
                    itemBuilder: (context, index) {
                      final sentence = _filteredSentences[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Dismissible(
                          key: Key(sentence.id),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _deleteSentence(sentence),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.error),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delete, color: AppColors.error),
                                Text('DELETE', style: TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          child: CockpitCard(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceContainer,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(sentence.topic, style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                                      ),
                                      const Spacer(),
                                      StatusPill(status: 'interval: 4d'), // Mock status
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    sentence.targetText,
                                    style: AppTypography.headlineSm.copyWith(color: AppColors.textPrimary),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    sentence.englishText,
                                    style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: const BoxDecoration(
                                          color: AppColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.volume_up, color: Colors.white, size: 20),
                                      ),
                                      const SizedBox(width: 12),
                                      Row(
                                        children: [
                                          const Icon(Icons.bolt, color: AppColors.cyan, size: 16),
                                          const SizedBox(width: 4),
                                          Text('Cached Audio', style: AppTypography.labelSm.copyWith(color: AppColors.cyan)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            ),
            
            // Bottom Sync Container
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.surfaceContainer,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.cyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('Local DB Ready', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                    const Spacer(),
                    Text('${_sentences.length} items', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, {int? count, Color? dotColor, IconData? icon}) {
    final isActive = _activeFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeFilter = label;
          _filterSentences();
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(4),
          border: isActive ? null : Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            if (dotColor != null) ...[
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
              const SizedBox(width: 6),
            ],
            if (icon != null) ...[
              Icon(icon, size: 16, color: isActive ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.labelLg.copyWith(
                color: isActive ? Colors.white : AppColors.textPrimary,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive ? Colors.white.withValues(alpha: 0.2) : AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  count.toString(),
                  style: AppTypography.labelSm.copyWith(
                    color: isActive ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
