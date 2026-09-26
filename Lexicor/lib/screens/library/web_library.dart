import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/status_pill.dart';
import '../../widgets/metric_tile.dart';
import '../../widgets/executive_button.dart';
import '../../repositories/repository.dart';
import '../../models/models.dart';
import '../../widgets/add_sentence_dialog.dart';

class WebLibrary extends StatefulWidget {
  final String currentLanguage;
  const WebLibrary({super.key, required this.currentLanguage});

  @override
  State<WebLibrary> createState() => _WebLibraryState();
}

class _WebLibraryState extends State<WebLibrary> {
  final SupabaseRepository _repo = SupabaseRepository();
  List<Sentence> _sentences = [];
  List<Sentence> _filteredSentences = [];
  bool _isLoading = true;
  int? _selectedIndex;
  String _searchQuery = '';
  String _activeFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadSentences();
  }

  @override
  void didUpdateWidget(WebLibrary oldWidget) {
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
    if (_filteredSentences.isNotEmpty && (_selectedIndex == null || _selectedIndex! >= _filteredSentences.length)) {
      _selectedIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Actions
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sentence Library & Manager', style: AppTypography.headlineXl.copyWith(color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        Text('${_sentences.length} Curated Sentences', style: AppTypography.bodyLg.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                    const Spacer(),
                    ExecutiveButton(
                      label: 'Batch Export',
                      onPressed: () {},
                      isPrimary: false,
                    ),
                    const SizedBox(width: 16),
                    ExecutiveButton(
                      label: 'Add Sentence',
                      onPressed: () async {
                        final result = await showDialog(
                          context: context,
                          builder: (context) => AddSentenceDialog(currentLanguage: widget.currentLanguage),
                        );
                        if (result == true) {
                          _loadSentences();
                        }
                      },
                      isPrimary: true,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Search Bar
                Row(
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
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppColors.border, width: 1),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppColors.border, width: 1),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Text('Sort by: Newest', style: TextStyle(color: AppColors.textPrimary)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.filter_list, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Category Filter Carousel
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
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
                const SizedBox(height: 24),
                
                // Master-Detail Split
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left (flex 8): Master Table
                      Expanded(
                        flex: 8,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLow,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              // Sticky header
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: const BoxDecoration(
                                  border: Border(bottom: BorderSide(color: AppColors.border)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(flex: 4, child: Text('SENTENCE & TRANSLATION', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary))),
                                    Expanded(flex: 2, child: Text('TOPIC', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary))),
                                    Expanded(flex: 2, child: Text('SRS INTERVAL', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary))),
                                    Expanded(flex: 2, child: Text('STATUS', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary))),
                                  ],
                                ),
                              ),
                              // Sentence rows
                              Expanded(
                                child: ListView.builder(
                                  itemCount: _sentences.length,
                                  itemBuilder: (context, index) {
                                    final sentence = _sentences[index];
                                    final isSelected = _selectedIndex == index;
                                    return InkWell(
                                      onTap: () {
                                        setState(() {
                                          _selectedIndex = index;
                                        });
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: isSelected ? AppColors.surfaceContainer : Colors.transparent,
                                          border: Border(
                                            bottom: const BorderSide(color: AppColors.border),
                                            left: BorderSide(
                                              color: isSelected ? AppColors.primary : Colors.transparent,
                                              width: 4,
                                            ),
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 4,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(sentence.targetText, style: AppTypography.labelLg.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                                                  const SizedBox(height: 4),
                                                  Text(sentence.englishText, style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(sentence.topic, style: AppTypography.bodySm.copyWith(color: AppColors.textPrimary)),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text('4 days', style: AppTypography.bodySm.copyWith(color: AppColors.textPrimary)),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Row(
                                                children: [
                                                  StatusPill(status: 'Learning'),
                                                  const Spacer(),
                                                  const Icon(Icons.volume_up, color: AppColors.textSecondary, size: 20),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              // Pagination footer
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: const BoxDecoration(
                                  border: Border(top: BorderSide(color: AppColors.border)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Showing 1-${_sentences.length} of ${_sentences.length} sentences', style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
                                    Row(
                                      children: [
                                        ExecutiveButton(label: 'Previous', onPressed: () {}, isPrimary: false),
                                        const SizedBox(width: 8),
                                        ExecutiveButton(label: 'Next', onPressed: () {}, isPrimary: false),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      // Right (flex 4): Sentence Inspector Pane
                      if (_selectedIndex != null && _sentences.isNotEmpty)
                        Expanded(
                          flex: 4,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                // Header
                                Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: const BoxDecoration(
                                    border: Border(bottom: BorderSide(color: AppColors.border)),
                                  ),
                                  child: Row(
                                    children: [
                                      Text('Sentence Inspector', style: AppTypography.headlineSm.copyWith(color: AppColors.textPrimary)),
                                      const Spacer(),
                                      StatusPill(status: 'Active'),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text('ID: ${_sentences[_selectedIndex!].id}', style: AppTypography.labelSm.copyWith(color: AppColors.textSecondary)),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        // Target phrase card
                                        CockpitCard(
                                          child: Padding(
                                            padding: const EdgeInsets.all(24),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _sentences[_selectedIndex!].targetText,
                                                  style: AppTypography.headlineLg.copyWith(color: AppColors.textPrimary),
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  _sentences[_selectedIndex!].englishText,
                                                  style: AppTypography.bodyLg.copyWith(color: AppColors.textSecondary),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 32),
                                        Text('SRS Retention', style: AppTypography.labelLg.copyWith(color: AppColors.textPrimary)),
                                        const SizedBox(height: 16),
                                        // SRS Retention grid (2x2)
                                        Row(
                                          children: [
                                            Expanded(child: MetricTile(title: 'Current Interval', value: '4 days')),
                                            const SizedBox(width: 16),
                                            Expanded(child: MetricTile(title: 'Ease Factor', value: '2.5')),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            Expanded(child: MetricTile(title: 'Total Reviews', value: '12')),
                                            const SizedBox(width: 16),
                                            Expanded(child: MetricTile(title: 'Retention', value: '88%')),
                                          ],
                                        ),
                                        const SizedBox(height: 32),
                                        // Action bar
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ExecutiveButton(
                                                label: 'Edit Sentence',
                                                onPressed: () {},
                                                isPrimary: true,
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: ExecutiveButton(
                                                label: 'Delete',
                                                onPressed: () async {
                                                  await _repo.deleteSentence(_sentences[_selectedIndex!].id);
                                                  _loadSentences();
                                                },
                                                isPrimary: false,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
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
          borderRadius: BorderRadius.circular(20),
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
                  borderRadius: BorderRadius.circular(10),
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
