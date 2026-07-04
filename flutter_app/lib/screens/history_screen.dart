import 'package:flutter/material.dart';
import '../services/api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const Color _primary = Color(0xFF6C47FF); //mor (vurgu)
  static const Color _positive = Color(0xFF22C55E); //yeşil (pozitif)
  static const Color _negative = Color(0xFFEF4444); //kırmızı (negatif)
  static const Color _neutral = Color(0xFF94A3B8); //gri (nötr)
  static const Color _background = Color(0xFFF0EEFF); // açık lila (arka plan)

  List<dynamic> _history = [];
  bool _isLoading = true;
  String? _error;

  String _duyguFilter = 'Tümü';
  String _zamanFilter = 'Tümü';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _loadHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final history = await ApiService.getHistory(limit: 200); //backende varsayılan 100 ama 200 analiz çeker
      if (mounted) {
        setState(() {
          _history = history;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> get _filtered {
    var list = _history;

    // Duygu filtresi
    if (_duyguFilter != 'Tümü') {
      final map = {'Pozitif': 'pozitif', 'Negatif': 'negatif', 'Nötr': 'nötr'};
      list = list.where((item) => item['prediction'] == map[_duyguFilter]).toList();
    }

    // Zaman filtresi
    if (_zamanFilter != 'Tümü') {
      final now = DateTime.now();
      list = list.where((item) {
        try {
          final dt = DateTime.parse(item['created_at'] as String);
          final diff = now.difference(dt);
          if (_zamanFilter == 'Bugün') return diff.inDays == 0;
          if (_zamanFilter == 'Son iki Hafta') return diff.inDays < 14;
          if (_zamanFilter == 'Bu Ay') return diff.inDays < 30;
         
        } catch (_) {}
        return true;
      }).toList();
    }

    // Arama filtresi
    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((item) {
        final text = (item['text'] as String? ?? '').toLowerCase();
        return text.contains(query);
      }).toList();
    }

    return list;
  }

  bool get _hasActiveFilter =>
      _duyguFilter != 'Tümü' || //Duygu seçili mi
      _zamanFilter != 'Tümü' || //zaman seçili mi
      _searchController.text.trim().isNotEmpty; //arama var mı

  void _clearFilters() {
    setState(() {
      _duyguFilter = 'Tümü';
      _zamanFilter = 'Tümü';
      _searchController.clear();
    });
  }

  Color _colorFor(String? s) {
    switch (s) {
      case 'pozitif': return _positive; //yeşil
      case 'negatif': return _negative; //kırmızı
      default: return _neutral; //gri
    }
  }

  String _emojiFor(String? s) {
    switch (s) {
      case 'pozitif': return '😊';
      case 'negatif': return '😞';
      default: return '😐';
    }
  }

  String _labelFor(String? s) {
    switch (s) {
      case 'pozitif': return 'Pozitif';
      case 'negatif': return 'Negatif';
      default: return 'Nötr';
    }
  }
//Ne kadar zaman geçmiş
  String _formatDate(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso);
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1) return 'Az önce';
      if (diff.inHours < 1) return '${diff.inMinutes}dk önce';
      if (diff.inDays < 1) return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      if (diff.inDays == 1) return 'Dün';
      if (diff.inDays < 7) return '${diff.inDays} gün önce';
      return '${dt.day}.${dt.month}.${dt.year}';
    } catch (_) {
      return '';
    }
  }

//alttaki kart
  void _showDetail(Map<String, dynamic> item) {
    final prediction = item['prediction'] as String?;
    final color = _colorFor(prediction);
    final confidence = (item['confidence'] as num?)?.toDouble() ?? 0;
    final posPct = ((item['pozitif_prob'] as num?)?.toDouble() ?? 0) * 100;
    final neuPct = ((item['notr_prob'] as num?)?.toDouble() ?? 0) * 100;
    final negPct = ((item['negatif_prob'] as num?)?.toDouble() ?? 0) * 100;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.only(top: 80),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(_emojiFor(prediction),
                          style: const TextStyle(fontSize: 30)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_labelFor(prediction),
                          style: TextStyle(
                              color: color, fontSize: 24,
                              fontWeight: FontWeight.bold)),
                      Text('Güven: %${(confidence * 100).toStringAsFixed(1)}',
                          style: const TextStyle(
                              color: Colors.black45, fontSize: 13)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Metin',
                  style: TextStyle(fontWeight: FontWeight.w600,
                      fontSize: 13, color: Colors.black45)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(item['text'] as String? ?? '',
                    style: const TextStyle(fontSize: 15, height: 1.6)),
              ),
              const SizedBox(height: 20),
              const Text('Olasılık Dağılımı',
                  style: TextStyle(fontWeight: FontWeight.w600,
                      fontSize: 13, color: Colors.black45)),
              const SizedBox(height: 12),
              _probRow('😊  Pozitif', posPct / 100, _positive, posPct), //olasılık çubuğu
              const SizedBox(height: 10),
              _probRow('😐  Nötr', neuPct / 100, _neutral, neuPct),
              const SizedBox(height: 10),
              _probRow('😞  Negatif', negPct / 100, _negative, negPct),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 14, color: Colors.black38),
                  const SizedBox(width: 6),
                  Text(_formatDate(item['created_at'] as String?),
                      style: const TextStyle(color: Colors.black38, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
//olsaılık çubuğu
  Widget _probRow(String label, double value, Color color, double pct) {
    return Row(
      children: [
        SizedBox(width: 100,
            child: Text(label, style: const TextStyle(fontSize: 13))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 44,
          child: Text('%${pct.toStringAsFixed(1)}',
              style: TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w600, color: color),
              textAlign: TextAlign.right),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBox(),
            _buildDuyguChips(),
            _buildZamanChips(),
            if (_hasActiveFilter) _buildActiveFilterBar(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _buildError()
                      : _buildList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
      child: Row(
        children: [
          const Icon(Icons.history_rounded, color: _primary, size: 28),
          const SizedBox(width: 10),
          const Text('Geçmiş Analizler',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Spacer(),
          IconButton(
            onPressed: _loadHistory,
            icon: const Icon(Icons.refresh_rounded),
            color: _primary,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Metinlerde ara...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: Colors.black38, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18, color: Colors.black38),
                  onPressed: () => _searchController.clear(),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _primary.withValues(alpha: 0.4), width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildDuyguChips() {
    return _buildChipRow(
      label: 'Duygu:',
      options: ['Tümü', 'Pozitif', 'Nötr', 'Negatif'],
      selected: _duyguFilter,
      onSelect: (val) => setState(() => _duyguFilter = val),
    );
  }

  Widget _buildZamanChips() {
    return _buildChipRow(
      label: 'Zaman:',
      options: ['Tümü', 'Bugün', 'Son iki Hafta', 'Bu Ay'],
      selected: _zamanFilter,
      onSelect: (val) => setState(() => _zamanFilter = val),
    );
  }

  Widget _buildChipRow({
    required String label,
    required List<String> options,
    required String selected,
    required Function(String) onSelect,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: Colors.black45,
                    fontWeight: FontWeight.w500)),
            const SizedBox(width: 8),
            ...options.map((f) {
              final isSelected = selected == f;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(f),
                  selected: isSelected,
                  onSelected: (_) => onSelect(f),
                  selectedColor: _primary.withValues(alpha: 0.14),
                  checkmarkColor: _primary,
                  labelStyle: TextStyle(
                    color: isSelected ? _primary : Colors.black54,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 12,
                  ),
                  backgroundColor: Colors.white,
                  side: BorderSide(
                      color: isSelected
                          ? _primary.withValues(alpha: 0.3)
                          : Colors.grey.shade200),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  visualDensity: VisualDensity.compact,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilterBar() {
    final filtered = _filtered;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Text('${filtered.length} sonuç',
              style: const TextStyle(
                  fontSize: 12, color: Colors.black45,
                  fontWeight: FontWeight.w500)),
          const Spacer(),
          GestureDetector(
            onTap: _clearFilters,
            child: Row(
              children: [
                const Icon(Icons.close, size: 14, color: _primary),
                const SizedBox(width: 4),
                const Text('Filtreleri Temizle',
                    style: TextStyle(fontSize: 12, color: _primary,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 56, color: Colors.black26),
          const SizedBox(height: 16),
          const Text('Geçmiş yüklenemedi',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Backend çalışıyor mu?',
              style: TextStyle(color: Colors.black45)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadHistory,
            icon: const Icon(Icons.refresh),
            label: const Text('Tekrar Dene'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    final filtered = _filtered;

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔍', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              _history.isEmpty ? 'Henüz analiz yapılmadı' : 'Sonuç bulunamadı',
              style: const TextStyle(fontSize: 16, color: Colors.black45),
            ),
            if (_hasActiveFilter) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: _clearFilters,
                child: const Text('Filtreleri Temizle'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, index) =>
          _buildItem(filtered[index] as Map<String, dynamic>),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final prediction = item['prediction'] as String?;
    final color = _colorFor(prediction);
    final text = item['text'] as String? ?? '';
    final displayText = text.length > 65 ? '${text.substring(0, 65)}...' : text;
    final confidence = (item['confidence'] as num?)?.toDouble() ?? 0;

    return GestureDetector(
      onTap: () => _showDetail(item),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(_emojiFor(prediction),
                    style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayText,
                      style: const TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w500, height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(_labelFor(prediction),
                            style: TextStyle(color: color, fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Text('%${(confidence * 100).toStringAsFixed(0)} güven',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black38)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_formatDate(item['created_at'] as String?),
                    style: const TextStyle(fontSize: 11, color: Colors.black38)),
                const SizedBox(height: 6),
                const Icon(Icons.chevron_right, size: 16, color: Colors.black26),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
