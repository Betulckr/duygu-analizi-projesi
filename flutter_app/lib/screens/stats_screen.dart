import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  static const Color _primary = Color(0xFF6C47FF); //mor
  static const Color _positive = Color(0xFF22C55E); //yeşil
  static const Color _negative = Color(0xFFEF4444); //kırmızı
  static const Color _neutral = Color(0xFF94A3B8); //gri
  static const Color _background = Color(0xFFF0EEFF); //açık lila

  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final stats = await ApiService.getStats();
      if (mounted) {
        setState(() {
          _stats = stats;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _buildError()
                      : _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.bar_chart_rounded, color: _primary, size: 28),
          const SizedBox(width: 10),
          const Text(
            'İstatistikler',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            onPressed: _loadStats,
            icon: const Icon(Icons.refresh_rounded),
            color: _primary,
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
          const Text('Veri yüklenemedi',
              style:
                  TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Backend çalışıyor mu kontrol edin.',
              style: TextStyle(color: Colors.black45)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadStats,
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
//veriyi dağıt
  Widget _buildContent() {
    if (_stats == null) return const SizedBox();

    final total = _stats!['total'] as int? ?? 0;
    final pozitif = _stats!['pozitif'] as int? ?? 0;
    final negatif = _stats!['negatif'] as int? ?? 0;
    final notr = _stats!['notr'] as int? ?? 0;
    final posPct = (_stats!['pozitif_pct'] as num?)?.toDouble() ?? 0;
    final negPct = (_stats!['negatif_pct'] as num?)?.toDouble() ?? 0;
    final neuPct = (_stats!['notr_pct'] as num?)?.toDouble() ?? 0;
    final daily = (_stats!['daily'] as List?) ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTotalCard(total), //toplam
          const SizedBox(height: 14),
          _buildCountCards(pozitif, notr, negatif),
          const SizedBox(height: 14),
          if (total > 0) ...[
            _buildDistributionCard(posPct, neuPct, negPct), //pasta verisi
            const SizedBox(height: 14),
          ],
          _buildBarChartCard(daily), //bar
          const SizedBox(height: 20),
        ],
      ),
    );
  }

//üstteki büyük mor kart
  Widget _buildTotalCard(int total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4776E6), Color(0xFF8E54E9)], //mor gradyan
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Toplam Analiz Sayısı',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 8),
                Text( //büyük sayı
                  total.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 46,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('metin analiz edildi',
                    style:
                        TextStyle(color: Colors.white60, fontSize: 13)),
              ],
            ),
          ),
          const Icon(Icons.psychology, //soluk beyin
              size: 64, color: Colors.white24),
        ],
      ),
    );
  }

  Widget _buildCountCards(int pozitif, int notr, int negatif) {
    return Row(
      children: [
        _countCard('😊', 'Pozitif', pozitif, _positive),
        const SizedBox(width: 10),
        _countCard('😐', 'Nötr', notr, _neutral),
        const SizedBox(width: 10),
        _countCard('😞', 'Negatif', negatif, _negative),
      ],
    );
  }

  Widget _countCard(
      String emoji, String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05), blurRadius: 8),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 6),
            Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: Colors.black45)),
          ],
        ),
      ),
    );
  }
//pasta grafiği
  Widget _buildDistributionCard(
      double posPct, double neuPct, double negPct) {
    final sections = <PieChartSectionData>[];
    if (posPct > 0) {
      sections.add(PieChartSectionData(
        value: posPct,
        color: _positive,
        title: '%${posPct.toStringAsFixed(0)}',
        titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13),
        radius: 85,
      ));
    }
    if (neuPct > 0) {
      sections.add(PieChartSectionData(
        value: neuPct,
        color: _neutral,
        title: '%${neuPct.toStringAsFixed(0)}',
        titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13),
        radius: 85,
      ));
    }
    if (negPct > 0) {
      sections.add(PieChartSectionData(
        value: negPct,
        color: _negative,
        title: '%${negPct.toStringAsFixed(0)}',
        titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13),
        radius: 85,
      ));
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Duygu Dağılımı',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 44,
                sectionsSpace: 3,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem('Pozitif', _positive, '%${posPct.toStringAsFixed(1)}'), //renkli nokta
              const SizedBox(width: 20),
              _legendItem('Nötr', _neutral, '%${neuPct.toStringAsFixed(1)}'),
              const SizedBox(width: 20),
              _legendItem('Negatif', _negative, '%${negPct.toStringAsFixed(1)}'),
            ],
          ),
          //renki çubuklar
          const SizedBox(height: 16),
          _progressRow('😊 Pozitif', posPct / 100, _positive),
          const SizedBox(height: 10),
          _progressRow('😐 Nötr', neuPct / 100, _neutral),
          const SizedBox(height: 10),
          _progressRow('😞 Negatif', negPct / 100, _negative),
        ],
      ),
    );
  }

//renkli nokta
  Widget _legendItem(String label, Color color, String pct) {
    return Column(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration:
              BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(height: 4),
        Text(label,
            style:
                const TextStyle(fontSize: 11, color: Colors.black45)),
        Text(pct,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color)),
      ],
    );
  }
//dolan çubuk
  Widget _progressRow(String label, double value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(label,
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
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
          width: 40,
          child: Text(
            '%${(value * 100).toStringAsFixed(1)}',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
//Bar grafiği
  Widget _buildBarChartCard(List daily) {
    if (daily.isEmpty) return const SizedBox();

    double maxY = 0;
    for (final d in daily) {
      final t = (d['total'] as int? ?? 0).toDouble();
      if (t > maxY) maxY = t;
    }
    if (maxY == 0) maxY = 5;

    final barGroups = daily.asMap().entries.map((entry) {
      final i = entry.key;
      final d = entry.value as Map<String, dynamic>;
      final pos = (d['pozitif'] as int? ?? 0).toDouble();
      final neg = (d['negatif'] as int? ?? 0).toDouble();
      final neu = (d['notr'] as int? ?? 0).toDouble();
      final total = pos + neg + neu;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: total,
            width: 22,
            borderRadius: BorderRadius.circular(6),
            rodStackItems: [
              BarChartRodStackItem(0, neg, _negative), //alttaki kırmızı
              BarChartRodStackItem(neg, neg + neu, _neutral), //ortadaki gri
              BarChartRodStackItem(neg + neu, total, _positive), //üstteki yeşil
            ],
            color: Colors.transparent,
          ),
        ],
      );
    }).toList();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Son 7 Gün',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              _legendDot('Pozitif', _positive), //Neg.
              const SizedBox(width: 10),
              _legendDot('Nötr', _neutral), //Nötr
              const SizedBox(width: 10),
              _legendDot('Negatif', _negative), //Poz.
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                barGroups: barGroups,
                maxY: maxY * 1.3,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (v) => FlLine(
                    color: Colors.grey.shade100,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, meta) => Text(
                        v.toInt().toString(),
                        style: const TextStyle(
                            fontSize: 10, color: Colors.black38),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, meta) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= daily.length) {
                          return const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            daily[idx]['date'] as String? ?? '',
                            style: const TextStyle(
                                fontSize: 10, color: Colors.black38),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => Colors.black87,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final total = rod.toY.toInt();
                      return BarTooltipItem(
                        '$total analiz',
                        const TextStyle(
                            color: Colors.white, fontSize: 12),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration:
              BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label,
            style:
                const TextStyle(fontSize: 11, color: Colors.black45)),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
        ],
      ),
      child: child,
    );
  }

}
