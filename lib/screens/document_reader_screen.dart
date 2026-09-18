import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../repositories/repository.dart';
import '../models/models.dart';
import '../services/audio_service.dart';

class DocumentReaderScreen extends StatefulWidget {
  final String currentLanguage;
  const DocumentReaderScreen({Key? key, required this.currentLanguage}) : super(key: key);

  @override
  State<DocumentReaderScreen> createState() => _DocumentReaderScreenState();
}

class _DocumentReaderScreenState extends State<DocumentReaderScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  final AudioService _audioService = AudioService();
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  
  List<Document> _documents = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  @override
  void didUpdateWidget(covariant DocumentReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLanguage != widget.currentLanguage) {
      _loadDocuments();
    }
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    try {
      final docs = await _repo.getDocuments(widget.currentLanguage, query: _searchController.text);
      if (mounted) {
        setState(() => _documents = docs);
      }
    } catch (e) {
      debugPrint("Error loading documents: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAndTranslate(String type) async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      // Call the Supabase Edge Function to get the real Gemini translation
      final res = await Supabase.instance.client.functions.invoke(
        'translate',
        body: {'text': text, 'targetLang': widget.currentLanguage},
      );
      
      String translated = "[Translation Error]";
      if (res.status == 200 && res.data != null) {
        translated = res.data['translation'] as String;
      } else {
        debugPrint("Edge function failed: \${res.status} \${res.data}");
      }
      
      final title = text.length > 30 ? "\${text.substring(0, 30)}..." : text;

      await _repo.addDocument(
        title: title,
        originalContent: text,
        translatedContent: translated,
        targetLanguage: widget.currentLanguage,
        documentType: type,
      );

      _textController.clear();
      await _loadDocuments();
    } catch (e) {
      debugPrint("Error saving document: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openDocument(Document doc) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF18181B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      doc.title,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF00F0FF)),
                    onPressed: () => _audioService.speak(doc.translatedContent, widget.currentLanguage),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Original:", style: TextStyle(color: Color(0xFF00F0FF), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(doc.originalContent, style: const TextStyle(color: Colors.white70, fontSize: 16)),
                      const SizedBox(height: 24),
                      const Text("Translation:", style: TextStyle(color: Color(0xFF00F0FF), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(doc.translatedContent, style: const TextStyle(color: Colors.white, fontSize: 18)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reader', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 24),
            
            // Paste Area
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF18181B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _textController,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Paste long text or email here...',
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(20),
                    ),
                  ),
                  const Divider(color: Colors.white10, height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.email_rounded, color: Color(0xFF00F0FF)),
                          label: const Text('Save Email', style: TextStyle(color: Color(0xFF00F0FF))),
                          onPressed: () => _saveAndTranslate('email'),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          icon: const Icon(Icons.translate_rounded, color: Color(0xFF00F0FF)),
                          label: const Text('Translate Text', style: TextStyle(color: Color(0xFF00F0FF))),
                          onPressed: () => _saveAndTranslate('text'),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Search Bar
            TextField(
              controller: _searchController,
              onChanged: (_) => _loadDocuments(),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search saved documents...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                filled: true,
                fillColor: const Color(0xFF18181B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Document List
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF00F0FF)))
                : ListView.builder(
                    itemCount: _documents.length,
                    itemBuilder: (context, index) {
                      final doc = _documents[index];
                      return Card(
                        color: const Color(0xFF1E1E1E),
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          leading: Icon(
                            doc.documentType == 'email' ? Icons.email_rounded : Icons.article_rounded,
                            color: const Color(0xFF00F0FF),
                          ),
                          title: Text(doc.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Text(doc.createdAt.toLocal().toString().split(' ')[0], style: const TextStyle(color: Colors.white54)),
                          trailing: IconButton(
                            icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF00F0FF)),
                            onPressed: () => _audioService.speak(doc.translatedContent, widget.currentLanguage),
                          ),
                          onTap: () => _openDocument(doc),
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
