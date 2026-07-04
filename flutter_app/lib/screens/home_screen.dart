import 'package:flutter/material.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToHistory;

  const HomeScreen({super.key, required this.onNavigateToHistory});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _primary = Color(0xFF6C47FF); //mor (vurgu)
  static const Color _positive = Color(0xFF22C55E); //yeşil (pozitif)
  static const Color _negative = Color(0xFFEF4444); //kırmızı (negatif)
  static const Color _neutral = Color(0xFF94A3B8); //gri (nötr)
  static const Color _background = Color(0xFFF0EEFF); // açık lila (arka plan)

  final TextEditingController _textController = TextEditingController();

  // Tek cümle sonucu
  Map<String, dynamic>? _result;
  // Toplu sonuçlar
  List<Map<String, dynamic>> _bulkResults = [];

  bool _isLoading = false;
  List<dynamic> _recentAnalyses = []; //son 3 analiz
  bool _loadingRecent = true;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() => setState(() {}));
    _loadRecentAnalyses(); //son üç analizi yükle
  }

  @override
  void dispose() {
    _textController.dispose(); //metin kutusunu bellekten temizle
    super.dispose();
  }

  // Kaç satır var
  int get _lineCount {
    if (_textController.text.trim().isEmpty) return 0;
    return _textController.text
        .split('\n') //satırları böl
        .where((l) => l.trim().isNotEmpty) //boş satırları çıkar
        .length;
  }

  bool get _isBulk => _lineCount > 1; //birden fazla satır toplu mod

  Future<void> _loadRecentAnalyses() async {
    try {
      final history = await ApiService.getHistory(limit: 3); //son 3 ü çek
      if (mounted) {
        setState(() {
          _recentAnalyses = history;
          _loadingRecent = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingRecent = false);
    }
  }
//Analiz Et Butonu
  Future<void> _analyze() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isLoading = true;
      _result = null;
      _bulkResults = [];
    });

    try {
      if (_isBulk) {
        // Toplu analiz
        final lines = _textController.text
            .split('\n')
            .where((l) => l.trim().isNotEmpty)
            .toList();
        final response = await ApiService.analyzeBulk(lines);
        final sonuclar = response['sonuclar'] as List<dynamic>;
        setState(() {
          _bulkResults =
              sonuclar.map((e) => e as Map<String, dynamic>).toList();
        });
      } else {
        // Tek cümle analiz
        final result = await ApiService.analyze(text);
        setState(() => _result = result);
      }
      _loadRecentAnalyses();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: ${e.toString()}'),
            backgroundColor: _negative,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _colorFor(String? s) {
    switch (s) {
      case 'pozitif':
        return _positive;
      case 'negatif':
        return _negative;
      default:
        return _neutral;
    }
  }

  String _emojiFor(String? s) {
    switch (s) {
      case 'pozitif':
        return '😊';
      case 'negatif':
        return '😞';
      default:
        return '😐';
    }
  }

  String _labelFor(String? s) {
    switch (s) {
      case 'pozitif':
        return 'Pozitif';
      case 'negatif':
        return 'Negatif';
      default:
        return 'Nötr';
    }
  }

  String _descFor(String? s) {
    switch (s) {
      case 'pozitif':
        return 'Bu metin olumlu bir duygu içeriyor.';
      case 'negatif':
        return 'Bu metin olumsuz bir duygu içeriyor.';
      default:
        return 'Bu metin nötr bir duygu içeriyor.';
    }
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso);
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1) return 'Az önce';
      if (diff.inDays < 1) {
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      if (diff.inDays == 1) return 'Dün';
      if (diff.inDays < 7) return '${diff.inDays} gün önce';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background, //açık lila arka plan
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(), //DuyguAnalizi AI 1. Üst başlık
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    _buildSubtitle(), //2. alt açıklama
                    const SizedBox(height: 16),
                    _buildInputCard(), //3. metin giriş kutusu
                    const SizedBox(height: 12),
                    _buildAnalyzeButton(), //4. Analiz et butonu
                    const SizedBox(height: 20),
                    // 5. Tek cümle sonucu
                    if (_result != null) ...[
                      _buildResultSection(),
                      const SizedBox(height: 20),
                    ],
                    // 6. Toplu sonuçlar
                    if (_bulkResults.isNotEmpty) ...[
                      _buildBulkResults(),
                      const SizedBox(height: 20),
                    ],
                    // 7. son üç analiz
                    if (_bulkResults.isEmpty) _buildRecentSection(),
                    const SizedBox(height: 20),
                    _buildModelInfoCard(), //8. model bilgisi kartı
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() { // 1. Üst başlık DuyguAnalizi AI 
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.psychology, color: _primary, size: 30), //beyin ikonu
          const SizedBox(width: 8),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Duygu',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const TextSpan(
                  text: 'Analiz',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _primary,
                  ),
                ),
                const TextSpan(
                  text: ' AI',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w400,
                    color: Colors.black45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitle() { //2. alt açıklama
    return const Center(
      child: Text(
        'Türkçe metinler için yapay zekâ tabanlı\nduygu analizi',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Colors.black45, height: 1.6),
      ),
    );
  }

  Widget _buildInputCard() { //3. metin giriş kutusu
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, //beyaz
        borderRadius: BorderRadius.circular(20), //yuvarlak köşe
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_outlined, color: _primary, size: 18), //kalem ikonu
              const SizedBox(width: 8),
              Text(
                _isBulk ? 'Toplu analiz modu' : 'Metninizi giriniz',
                style: const TextStyle(
                  color: _primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              if (_isBulk) //sadece toplu moddaysa
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_lineCount / 100', //100 sayacı
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            maxLines: _isBulk ? 10 : 5,
            minLines: 3,
            style: const TextStyle(fontSize: 14, height: 1.5),
            decoration: InputDecoration(
              hintText: 'Türkçe metin giriniz...',
              hintStyle:
                  TextStyle(color: Colors.grey.shade400, fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12), //köşe yuvarlaklığı
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200), //açık gri
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                    color: _primary.withValues(alpha: 0.4), width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          if (_isBulk) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                'Her satır ayrı cümle olarak analiz edilir',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnalyzeButton() { //4. Analiz et butonu
    final enabled = !_isLoading && _lineCount > 0 && _lineCount <= 100;
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: enabled
              ? const [Color(0xFF4776E6), Color(0xFF8E54E9)] //Aktif: mavi - mor
              : [Colors.grey.shade300, Colors.grey.shade400], // Pasif: gri geçiş
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: _primary.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? _analyze : null,
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white), //beyaz dönen çember
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_awesome, //yıldız ikonu
                          color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        _isBulk
                            ? '$_lineCount Cümleyi Analiz Et'
                            : 'Analiz Et',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ── Tek cümle sonucu ─────────────────────────────────────────────
  Widget _buildResultSection() {
    final prediction = _result?['prediction'] as String?;
    final confidence = (_result?['confidence'] as num?)?.toDouble() ?? 0;
    final probs = _result?['probabilities'] as Map<String, dynamic>?;
    final color = _colorFor(prediction);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(Icons.bar_chart_rounded, 'Analiz Sonucu'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(_emojiFor(prediction),
                      style: const TextStyle(fontSize: 38)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sentimentBadge(color, _labelFor(prediction)),
                    const SizedBox(height: 6),
                    Text(
                      _labelFor(prediction),
                      style: TextStyle(
                          color: color,
                          fontSize: 26,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(_descFor(prediction),
                        style: const TextStyle(
                            color: Colors.black45, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(
                      'Güven Oranı: %${(confidence * 100).toStringAsFixed(0)}',
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: confidence,
                        backgroundColor: color.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation(color),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (probs != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              _probCard('😊', probs['pozitif'] ?? 0, 'Pozitif', _positive),
              const SizedBox(width: 8),
              _probCard('😐', probs['nötr'] ?? 0, 'Nötr', _neutral),
              const SizedBox(width: 8),
              _probCard('😞', probs['negatif'] ?? 0, 'Negatif', _negative),
            ],
          ),
        ],
      ],
    );
  }

  // ── Toplu sonuçlar ───────────────────────────────────────────────
  Widget _buildBulkResults() {
    final pozitif =
        _bulkResults.where((r) => r['prediction'] == 'pozitif').length;
    final negatif =
        _bulkResults.where((r) => r['prediction'] == 'negatif').length;
    final notr =
        _bulkResults.where((r) => r['prediction'] == 'nötr').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(Icons.bar_chart_rounded, 'Toplu Analiz Sonuçları'),
        const SizedBox(height: 12),
        Row(
          children: [
            _summaryCard('😊', 'Pozitif', pozitif, _positive),
            const SizedBox(width: 8),
            _summaryCard('😐', 'Nötr', notr, _neutral),
            const SizedBox(width: 8),
            _summaryCard('😞', 'Negatif', negatif, _negative),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            children: _bulkResults.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final isLast = i == _bulkResults.length - 1;
              return _bulkResultRow(i + 1, item, isLast: isLast);
            }).toList(),
          ),
        ),
      ],
    );
  }
//3 özet kart
  Widget _summaryCard(String emoji, String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white, //kartların arka planı
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05), //gölge
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              count.toString(),
              style: TextStyle(
                  color: color, //sayının rengi dışarıdan gelir.
                  fontSize: 22, 
                  fontWeight: FontWeight.bold),
            ),
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: Colors.black45)), //etiket rengi
          ],
        ),
      ),
    );
  }

  Widget _bulkResultRow(int index, Map<String, dynamic> item,
      {bool isLast = false}) {
    final prediction = item['prediction'] as String?;
    final confidence = (item['confidence'] as num?)?.toDouble() ?? 0;
    final text = item['text'] as String? ?? '';
    final color = _colorFor(prediction);
    final displayText =
        text.length > 80 ? '${text.substring(0, 80)}...' : text;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.08), //soluk mor daire
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$index',
                    style: const TextStyle(
                        fontSize: 11,
                        color: _primary, //koyu mor rakam
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayText,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(_emojiFor(prediction),
                            style: const TextStyle(fontSize: 13)),
                        const SizedBox(width: 4),
                        Text(
                          _labelFor(prediction),
                          style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '%${(confidence * 100).toStringAsFixed(0)} güven',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black38),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: Colors.grey.shade100),
      ],
    );
  }
//Tek analiz
  Widget _sentimentBadge(Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _probCard(String emoji, dynamic prob, String label, Color color) {
    final value = (prob as num).toDouble();
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 6),
                Text(
                  '%${(value * 100).toStringAsFixed(0)}',
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(label,
                style:
                    const TextStyle(fontSize: 11, color: Colors.black45)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value,
                backgroundColor: color.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }
//Geçmiş analizler
  Widget _buildRecentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionHeader(Icons.history_rounded, 'Geçmiş Analizler'),
            GestureDetector(
              onTap: widget.onNavigateToHistory,
              child: const Row(
                children: [
                  Text('Tümünü Gör',
                      style: TextStyle(
                          color: _primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                  Icon(Icons.chevron_right, color: _primary, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loadingRecent)
          const Center(child: CircularProgressIndicator())
        else if (_recentAnalyses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white, //arka plan
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Text('🔍', style: TextStyle(fontSize: 32)),
                SizedBox(height: 8),
                Text('Henüz analiz yapılmadı',
                    style: TextStyle(color: Colors.black38)),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Column(
              children: _recentAnalyses.asMap().entries.map((e) {
                final isLast = e.key == _recentAnalyses.length - 1;
                return _recentItem(e.value as Map<String, dynamic>,
                    isLast: isLast);
              }).toList(),
            ),
          ),
      ],
    );
  }

//
  Widget _recentItem(Map<String, dynamic> item, {bool isLast = false}) {
    final prediction = item['prediction'] as String?;
    final color = _colorFor(prediction);
    final text = item['text'] as String? ?? '';
    final displayText =
        text.length > 42 ? '${text.substring(0, 42)}...' : text;

    return Column(
      children: [
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(_emojiFor(prediction),
                  style: const TextStyle(fontSize: 20)),
            ),
          ),
          title: Text(displayText,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500)),
          subtitle: Text(_labelFor(prediction),
              style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w500)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_formatDate(item['created_at'] as String?),
                  style: const TextStyle(
                      fontSize: 12, color: Colors.black38)), //tarih rengi
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right,
                  size: 16, color: Colors.black26), //ok rengi
            ],
          ),
        ),
        if (!isLast)
          Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: Colors.grey.shade100), //ekrandaki satır aralarındaki çizgi rengi
      ],
    );
  }
//Model Bilgisi
  Widget _buildModelInfoCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _primary.withValues(alpha: 0.08), //soluk mor
            const Color(0xFF4F8EFF).withValues(alpha: 0.08), //soluk mavi
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _primary.withValues(alpha: 0.15)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🤖', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              const Text(
                'Model Bilgisi',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'BERTurk  •  TRSAv1 + Wikipedia  •  150.000 cümle',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _metricChip('Doğruluk', '%88.0'),
              const SizedBox(width: 8),
              _metricChip('F1', '%87.97'),
              const SizedBox(width: 8),
              _metricChip('Precision', '%87.9'),
              const SizedBox(width: 8),
              _metricChip('Recall', '%88.0'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _metricChip('Epoch', '3'),
              const SizedBox(width: 8),
              _metricChip('Batch', '16'),
              const SizedBox(width: 8),
              _metricChip('LR', '2e-5'),
              const SizedBox(width: 8),
              _metricChip('Test', '15K cümle'),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0x1A6C47FF)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('📊', style: TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
              const Text(
                'Veri Seti Dağılımı',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: _primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _datasetChip('😊', 'Pozitif', '50.000', Color(0xFF22C55E)),
              const SizedBox(width: 6),
              _datasetChip('😞', 'Negatif', '50.000', Color(0xFFEF4444)),
              const SizedBox(width: 6),
              _datasetChip('😐', 'Nötr (TRSAv1)', '25.000', Color(0xFF94A3B8)),
              const SizedBox(width: 6),
              _datasetChip('📖', 'Nötr (Wiki)', '25.000', Color(0xFF6C47FF)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _datasetChip(String emoji, String label, String count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 2),
            Text(
              count,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: Colors.black45),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
//model kartındaki beyaz kutular
  Widget _metricChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _primary.withValues(alpha: 0.15)), //soluk mor çerçeve
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black45), //doğruluk
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                  fontSize: 10,
                  color: _primary, //%88
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

//Geçmiş Analizler - Analiz Sonucu
  Widget _sectionHeader(IconData icon, String title) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _primary, size: 20),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}
