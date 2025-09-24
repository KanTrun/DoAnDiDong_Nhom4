import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/professional_db_service.dart';

/// 📊 Trang Thống Kê Âm Thanh với AI Analytics
class ThongKeAmThanh extends StatefulWidget {
  const ThongKeAmThanh({Key? key}) : super(key: key);

  @override
  State<ThongKeAmThanh> createState() => _ThongKeAmThanhState();
}

class _ThongKeAmThanhState extends State<ThongKeAmThanh> with TickerProviderStateMixin {
  final ProfessionalDBService _dbService = ProfessionalDBService();
  
  late TabController _tabController;
  
  // Data
  Map<String, dynamic> _statistics = {};
  List<Map<String, dynamic>> _recordings = [];
  bool _isLoading = true;
  
  // AI Insights
  String _aiInsight = "";
  List<String> _recommendations = [];
  
  // Date range
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadStatistics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);
    
    try {
      // Kiểm tra số lượng recordings trong database
      final recordingsCount = await _dbService.getRecordingsCount();
      
      if (recordingsCount == 0) {
        // Database trống
        setState(() => _isLoading = false);
        _showEmptyDatabaseDialog();
        return;
      }
      
      final stats = await _dbService.getAdvancedStatistics(
        startDate: _startDate,
        endDate: _endDate,
      );
      
      final recordings = await _dbService.getProfessionalRecordings(
        startDate: _startDate,
        endDate: _endDate,
      );
      
      // Filter out invalid recordings
      final validRecordings = recordings.where((record) {
        final splMean = record['spl_mean'] as double?;
        return splMean != null && splMean >= 0 && splMean <= 200;
      }).toList();
      
      setState(() {
        _statistics = stats;
        _recordings = validRecordings;
        _isLoading = false;
      });
      
      _generateAIInsights();
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi tải dữ liệu: $e'),
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  void _showEmptyDatabaseDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📊 Chưa có dữ liệu'),
        content: const Text(
          'Database hiện tại chưa có dữ liệu âm thanh nào. '
          'Vui lòng thực hiện đo âm thanh để thu thập dữ liệu thực tế.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _showResetDatabaseDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Reset Database'),
        content: const Text(
          'Bạn có chắc muốn xóa TOÀN BỘ dữ liệu âm thanh đã lưu?\n\n'
          'Hành động này KHÔNG thể hoàn tác!'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _resetDatabase();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('XÓA TOÀN BỘ'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetDatabase() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đang xóa database...')),
      );

      final success = await _dbService.resetDatabase();
      
      if (success) {
        setState(() {
          _statistics = {};
          _recordings = [];
          _aiInsight = "";
          _recommendations = [];
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Database đã được reset thành công!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Lỗi reset database!'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Lỗi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _generateAIInsights() {
    if (_recordings.isEmpty) {
      setState(() {
        _aiInsight = "📊 Chưa có dữ liệu để phân tích. Hãy thực hiện một số phép đo âm thanh trước.";
        _recommendations = ["Bắt đầu ghi âm để thu thập dữ liệu", "Đo âm thanh ít nhất 5-10 lần để có thống kê chính xác"];
      });
      return;
    }
    
    // Đảm bảo dữ liệu valid trước khi tính toán
    final validRecordings = _recordings.where((r) {
      final splMean = r['spl_mean'] as double?;
      return splMean != null && splMean >= 0 && splMean <= 200;
    }).toList();
    
    if (validRecordings.isEmpty) {
      setState(() {
        _aiInsight = "⚠️ Dữ liệu không hợp lệ. Vui lòng reset database và tạo lại dữ liệu.";
        _recommendations = ["Nhấn biểu tượng 🔧 để kiểm tra và sửa chữa database"];
      });
      return;
    }
    
    final avgDB = validRecordings
      .map((r) => r['spl_mean'] as double)
      .reduce((a, b) => a + b) / validRecordings.length;
    
    final maxDB = validRecordings
      .map((r) => r['spl_max'] as double? ?? r['spl_mean'] as double)
      .reduce((a, b) => a > b ? a : b);
    
    final noisyCount = validRecordings
      .where((r) => (r['spl_mean'] as double) > 60)
      .length;
    
    final noisePercentage = (noisyCount / validRecordings.length * 100);
    
    // Generate AI insights
    String insight = "";
    List<String> recs = [];
    
    if (avgDB < 40) {
      insight = "🌟 Môi trường âm thanh của bạn RẤT TUYỆT VỜI! Mức độ âm thanh trung bình ${avgDB.toStringAsFixed(1)}dB nằm trong ngưỡng lý tưởng.";
      recs.add("Duy trì môi trường yên tĩnh hiện tại");
      recs.add("Có thể tăng cường các hoạt động cần tập trung");
    } else if (avgDB < 55) {
      insight = "😊 Môi trường âm thanh TƯƠNG ĐỐI TỐT với mức trung bình ${avgDB.toStringAsFixed(1)}dB. Phù hợp cho sinh hoạt hàng ngày.";
      recs.add("Cân nhắc giảm tiếng ồn vào buổi tối");
      recs.add("Sử dụng vật liệu cách âm nếu cần thiết");
    } else if (avgDB < 70) {
      insight = "⚠️ Môi trường âm thanh hơi ỒN với ${avgDB.toStringAsFixed(1)}dB. Cần quan tâm đến sức khỏe thính giác.";
      recs.add("Tìm cách giảm thiểu nguồn gây ồn");
      recs.add("Sử dụng tai nghe chống ồn khi cần");
      recs.add("Tránh tiếp xúc lâu dài với tiếng ồn cao");
    } else {
      insight = "🚨 Môi trường âm thanh RẤT ỒN (${avgDB.toStringAsFixed(1)}dB)! Có thể gây hại cho sức khỏe.";
      recs.add("KHẨN CẤP: Tìm biện pháp giảm tiếng ồn ngay lập tức");
      recs.add("Sử dụng thiết bị bảo vệ thính giác");
      recs.add("Cân nhắc thay đổi địa điểm làm việc/sinh sống");
    }
    
    if (noisePercentage > 30) {
      recs.add("${noisePercentage.toStringAsFixed(1)}% thời gian có tiếng ồn cao - cần cải thiện");
    }
    
    if (maxDB > 85) {
      recs.add("Đã ghi nhận mức ồn cực cao ${maxDB.toStringAsFixed(1)}dB - rất nguy hiểm!");
    }
    
    setState(() {
      _aiInsight = insight;
      _recommendations = recs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Thống Kê & Phân Tích AI',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _showResetDatabaseDialog,
            tooltip: 'Reset Database',
          ),
          IconButton(
            icon: const Icon(Icons.date_range),
            onPressed: _selectDateRange,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStatistics,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Tổng quan', icon: Icon(Icons.dashboard)),
            Tab(text: 'Biểu đồ', icon: Icon(Icons.show_chart)),
            Tab(text: 'AI Phân tích', icon: Icon(Icons.psychology)),
          ],
        ),
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(),
              _buildChartsTab(),
              _buildAIAnalysisTab(),
            ],
          ),
    );
  }

  Widget _buildOverviewTab() {
    final basic = _statistics['basic'] as Map<String, dynamic>? ?? {};
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thời gian phân tích
          _buildDateRangeCard(),
          
          const SizedBox(height: 16),
          
          // Thống kê tổng quan
          _buildOverviewStats(basic),
          
          const SizedBox(height: 16),
          
          // Phân bố theo mức độ
          _buildDistributionCard(),
          
          const SizedBox(height: 16),
          
          // Tuân thủ tiêu chuẩn
          _buildComplianceCard(),
        ],
      ),
    );
  }

  Widget _buildChartsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Biểu đồ xu hướng theo thời gian
          _buildTrendChart(),
          
          const SizedBox(height: 16),
          
          // Biểu đồ phân bố
          _buildDistributionChart(),
          
          const SizedBox(height: 16),
          
          // Biểu đồ theo giờ
          _buildHourlyChart(),
        ],
      ),
    );
  }

  Widget _buildAIAnalysisTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI Insight chính
          _buildAIInsightCard(),
          
          const SizedBox(height: 16),
          
          // Phân tích thời gian thông minh
          _buildSmartTimeAnalysisCard(),
          
          const SizedBox(height: 16),
          
          // Khuyến nghị từ AI
          _buildRecommendationsCard(),
          
          const SizedBox(height: 16),
          
          // Dự đoán xu hướng
          _buildTrendPredictionCard(),
          
          const SizedBox(height: 16),
          
          // Điểm số môi trường
          _buildEnvironmentScoreCard(),
        ],
      ),
    );
  }

  Widget _buildDateRangeCard() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.calendar_today, color: Colors.blue),
        title: const Text('Khoảng thời gian phân tích'),
        subtitle: Text(
          '${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
        ),
        trailing: const Icon(Icons.edit),
        onTap: _selectDateRange,
      ),
    );
  }

  Widget _buildOverviewStats(Map<String, dynamic> basic) {
    final totalRecordings = basic['total_recordings'] ?? 0;
    final avgSPL = basic['avg_spl'] ?? 0.0;
    final maxSPL = basic['max_spl'] ?? 0.0;
    final totalDuration = (basic['total_duration'] ?? 0.0) / 3600; // Convert to hours
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thống kê tổng quan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Tổng lần đo',
                '$totalRecordings',
                Icons.mic,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'TB âm thanh',
                '${avgSPL.toStringAsFixed(1)} dB',
                Icons.volume_up,
                Colors.orange,
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 12),
        
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Đỉnh cao nhất',
                '${maxSPL.toStringAsFixed(1)} dB',
                Icons.trending_up,
                Colors.red,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Tổng thời gian',
                '${totalDuration.toStringAsFixed(1)}h',
                Icons.timer,
                Colors.green,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDistributionCard() {
    final classifications = _statistics['classification'] as List? ?? [];
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Phân bố theo mức độ âm thanh',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            if (classifications.isNotEmpty)
              ...classifications.map((item) {
                final classification = item['noise_classification'] as String;
                final count = item['count'] as int;
                final percentage = (count / _recordings.length * 100);
                
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          classification,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: LinearProgressIndicator(
                          value: percentage / 100,
                          backgroundColor: Colors.grey[300],
                          valueColor: AlwaysStoppedAnimation(
                            _getClassificationColor(classification),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${percentage.toStringAsFixed(1)}%',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList()
            else
              const Center(
                child: Text('Chưa có dữ liệu phân loại'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildComplianceCard() {
    final whoCompliant = _recordings
      .where((r) => r['who_standard_compliance'] == 'Compliant')
      .length;
    final epaCompliant = _recordings
      .where((r) => r['epa_standard_compliance'] == 'Compliant')
      .length;
    
    final whoPercentage = _recordings.isNotEmpty ? whoCompliant / _recordings.length * 100 : 0.0;
    final epaPercentage = _recordings.isNotEmpty ? epaCompliant / _recordings.length * 100 : 0.0;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tuân thủ tiêu chuẩn quốc tế',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            _buildComplianceRow(
              'WHO Guidelines 2018',
              whoPercentage,
              whoPercentage >= 80 ? Colors.green : whoPercentage >= 60 ? Colors.orange : Colors.red,
            ),
            
            const SizedBox(height: 8),
            
            _buildComplianceRow(
              'EPA Standards',
              epaPercentage,
              epaPercentage >= 80 ? Colors.green : epaPercentage >= 60 ? Colors.orange : Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComplianceRow(String title, double percentage, Color color) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          flex: 4,
          child: LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          flex: 2,
          child: Text(
            '${percentage.toStringAsFixed(1)}%',
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  Widget _buildTrendChart() {
    if (_recordings.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'Xu hướng âm thanh theo thời gian',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Container(
                height: 200,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.show_chart, size: 48, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'Chưa có dữ liệu đo âm thanh',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      Text(
                        'Bắt đầu đo để xem xu hướng',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    // Group recordings by day
    Map<String, List<double>> dailyData = {};
    for (final record in _recordings) {
      final timestamp = record['start_time'] as int?;
      if (timestamp != null) {
        try {
          final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
          final dateKey = '${date.day}/${date.month}';
          final spl = record['spl_mean'] as double? ?? 0.0;
          
          // Validate SPL data
          if (spl > 0 && spl <= 200) {
            dailyData[dateKey] = dailyData[dateKey] ?? [];
            dailyData[dateKey]!.add(spl);
          }
        } catch (e) {
          print('Error processing timestamp $timestamp: $e');
        }
      }
    }
    
    final spots = dailyData.entries.map((entry) {
      final avg = entry.value.reduce((a, b) => a + b) / entry.value.length;
      return FlSpot(dailyData.keys.toList().indexOf(entry.key).toDouble(), avg);
    }).toList();
    
    return Card(
      elevation: 8,
      shadowColor: Colors.grey.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.purple.shade50, Colors.white],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.show_chart, color: Colors.purple),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Xu hướng âm thanh theo thời gian',
                    style: TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${spots.length} ngày',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.purple,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true, 
                    drawVerticalLine: true,
                    verticalInterval: 1,
                    horizontalInterval: 10,
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        interval: 10,
                        getTitlesWidget: (value, meta) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '${value.toInt()}dB',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 35,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < dailyData.keys.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                dailyData.keys.elementAt(value.toInt()),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.2), 
                      width: 1,
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      curveSmoothness: 0.35,
                      preventCurveOverShooting: true,
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.purple.shade400,
                          Colors.blue.shade400,
                          Colors.teal.shade400,
                        ],
                      ),
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                          radius: 5,
                          color: Colors.white,
                          strokeWidth: 3,
                          strokeColor: Colors.purple.shade400,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.purple.withOpacity(0.3),
                            Colors.purple.withOpacity(0.1),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      shadow: Shadow(
                        color: Colors.purple.withOpacity(0.2),
                        offset: const Offset(0, 3),
                        blurRadius: 6,
                      ),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (touchedSpot) => Colors.purple.shade700,
                      tooltipPadding: const EdgeInsets.all(8),
                      getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                        return touchedBarSpots.map((barSpot) {
                          final dateIndex = barSpot.x.toInt();
                          final date = dateIndex < dailyData.keys.length 
                              ? dailyData.keys.elementAt(dateIndex) 
                              : '';
                          return LineTooltipItem(
                            '$date\n${barSpot.y.toStringAsFixed(1)} dB',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        }).toList();
                      },
                    ),
                    handleBuiltInTouches: true,
                    getTouchedSpotIndicator: (LineChartBarData barData, List<int> spotIndexes) {
                      return spotIndexes.map((spotIndex) {
                        return TouchedSpotIndicatorData(
                          FlLine(
                            color: Colors.purple.withOpacity(0.5),
                            strokeWidth: 2,
                            dashArray: [3, 3],
                          ),
                          FlDotData(
                            getDotPainter: (spot, percent, barData, index) =>
                                FlDotCirclePainter(
                              radius: 8,
                              color: Colors.purple.shade400,
                              strokeWidth: 3,
                              strokeColor: Colors.white,
                            ),
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Stats summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.purple.shade100),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildTrendStat(
                    'Trung bình',
                    spots.isEmpty ? '0' : '${(spots.map((s) => s.y).reduce((a, b) => a + b) / spots.length).toStringAsFixed(1)} dB',
                    Icons.analytics,
                    Colors.purple.shade600,
                  ),
                  _buildTrendStat(
                    'Cao nhất',
                    spots.isEmpty ? '0' : '${spots.map((s) => s.y).reduce((a, b) => a > b ? a : b).toStringAsFixed(1)} dB',
                    Icons.trending_up,
                    Colors.red.shade500,
                  ),
                  _buildTrendStat(
                    'Thấp nhất',
                    spots.isEmpty ? '0' : '${spots.map((s) => s.y).reduce((a, b) => a < b ? a : b).toStringAsFixed(1)} dB',
                    Icons.trending_down,
                    Colors.green.shade500,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDistributionChart() {
    final classifications = _statistics['classification'] as List? ?? [];
    
    // If no statistics data, create from recordings directly
    List<Map<String, dynamic>> rawData = [];
    
    if (classifications.isNotEmpty) {
      rawData = classifications.map((item) => item as Map<String, dynamic>).toList();
    } else if (_recordings.isNotEmpty) {
      // Generate classification data from recordings
      Map<String, int> classificationCount = {};
      
      for (final record in _recordings) {
        final classification = record['noise_classification'] as String? ?? 'Không xác định';
        classificationCount[classification] = (classificationCount[classification] ?? 0) + 1;
      }
      
      rawData = classificationCount.entries.map((entry) => {
        'noise_classification': entry.key,
        'count': entry.value,
        'avg_spl': 50.0, // Default value
      }).toList();
    }
    
    // Group data by display name to avoid duplicate labels
    Map<String, int> groupedData = {};
    Map<String, double> groupedSpl = {};
    
    for (final item in rawData) {
      final classification = item['noise_classification'] as String? ?? 'Không xác định';
      final count = item['count'] as int? ?? 0;
      final avgSpl = item['avg_spl'] as double? ?? 50.0;
      
      // Use short display name for grouping
      final displayName = _getShortClassificationName(classification);
      
      groupedData[displayName] = (groupedData[displayName] ?? 0) + count;
      groupedSpl[displayName] = ((groupedSpl[displayName] ?? 0) + avgSpl) / 2;
    }
    
    // Convert grouped data back to chart format
    List<Map<String, dynamic>> chartData = groupedData.entries.map((entry) => {
      'noise_classification': entry.key,
      'count': entry.value,
      'avg_spl': groupedSpl[entry.key] ?? 50.0,
    }).toList();
    
    if (chartData.isEmpty) {
      return Card(
        elevation: 8,
        shadowColor: Colors.grey.withOpacity(0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.blue.shade50, Colors.white],
            ),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pie_chart_outline, size: 48, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Chưa có dữ liệu phân loại',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    final totalRecordings = chartData.map((item) => item['count'] as int).reduce((a, b) => a + b);
    int touchedIndex = -1;
    
    return Card(
      elevation: 8,
      shadowColor: Colors.grey.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade50, Colors.white],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.pie_chart, color: Colors.blue),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Biểu đồ phân bố mức độ âm thanh',
                    style: TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            StatefulBuilder(
              builder: (context, setState) {
                return SizedBox(
                  height: 250,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 50,
                      pieTouchData: PieTouchData(
                        touchCallback: (FlTouchEvent event, pieTouchResponse) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              touchedIndex = -1;
                              return;
                            }
                            touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                          });
                        },
                      ),
                      sections: chartData.asMap().entries.map((entry) {
                        final index = entry.key;
                        final data = entry.value;
                        final classification = data['noise_classification'] as String? ?? 'Không xác định';
                        final count = data['count'] as int? ?? 0;
                        final percentage = totalRecordings > 0 ? (count / totalRecordings * 100) : 0.0;
                        final isTouched = index == touchedIndex;
                        final radius = isTouched ? 95.0 : 85.0;
                        
                        return PieChartSectionData(
                          color: _getModernClassificationColor(classification),
                          value: percentage,
                          title: percentage > 5 ? '${percentage.toStringAsFixed(1)}%' : '',
                          titleStyle: TextStyle(
                            fontSize: isTouched ? 14 : 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                offset: const Offset(1, 1),
                                blurRadius: 3,
                                color: Colors.black.withOpacity(0.3),
                              ),
                            ],
                          ),
                          radius: radius,
                          borderSide: BorderSide(
                            color: Colors.white,
                            width: isTouched ? 3 : 1,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 20),
            
            // Modern Legend with better spacing and design
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chi tiết phân loại',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: chartData.map((item) {
                      final classification = item['noise_classification'] as String? ?? 'Không xác định';
                      final count = item['count'] as int? ?? 0;
                      final percentage = totalRecordings > 0 ? (count / totalRecordings * 100) : 0.0;
                      
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _getModernClassificationColor(classification).withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: _getModernClassificationColor(classification),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _getModernClassificationColor(classification).withOpacity(0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              classification,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '($count - ${percentage.toStringAsFixed(1)}%)',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyChart() {
    // Generate hourly data from recordings
    Map<int, List<double>> hourlyData = {};
    
    // Initialize all hours with empty lists
    for (int i = 0; i < 24; i++) {
      hourlyData[i] = [];
    }
    
    // Process recordings to extract hourly data
    for (final record in _recordings) {
      final timestamp = record['start_time'] as int?;
      if (timestamp != null) {
        try {
          final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
          final hour = date.hour;
          final spl = record['spl_mean'] as double? ?? 0.0;
          
          // Validate SPL data before adding
          if (spl > 0 && spl <= 200) {
            hourlyData[hour]!.add(spl);
          }
        } catch (e) {
          print('Error processing hourly timestamp $timestamp: $e');
        }
      }
    }
    
    return Card(
      elevation: 8,
      shadowColor: Colors.grey.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.orange.shade50, Colors.white],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.access_time, color: Colors.orange),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Mức độ âm thanh theo giờ trong ngày',
                    style: TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 80,
                  minY: 0,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) => Colors.orange.shade700,
                      tooltipPadding: const EdgeInsets.all(8),
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final hour = group.x.toInt();
                        final avgValue = hourlyData[hour]!.isEmpty 
                            ? 0.0 
                            : hourlyData[hour]!.reduce((a, b) => a + b) / hourlyData[hour]!.length;
                        final count = hourlyData[hour]!.length;
                        
                        return BarTooltipItem(
                          '${hour.toString().padLeft(2, '0')}:00\n${avgValue.toStringAsFixed(1)} dB\n($count lần đo)',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        interval: 20,
                        getTitlesWidget: (value, meta) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '${value.toInt()}dB',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 35,
                        interval: 6, // Show every 6 hours
                        getTitlesWidget: (value, meta) => Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${value.toInt()}h',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 20,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  barGroups: _buildModernHourlyBarData(hourlyData),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Peak hours analysis
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Phân tích giờ cao điểm',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildPeakHoursAnalysis(hourlyData),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIInsightCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue[50]!,
            Colors.indigo[50]!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue[600],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI Phân tích thông minh',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Dựa trên ${_recordings.length} mẫu dữ liệu',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_aiInsight.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: Colors.green[600], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Hoàn thành',
                          style: TextStyle(
                            color: Colors.green[600],
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue[100]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.insights, color: Colors.blue[600], size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Kết quả phân tích',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _aiInsight.isNotEmpty 
                        ? _aiInsight 
                        : 'Đang thu thập và phân tích dữ liệu môi trường âm thanh...',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.6,
                      color: _aiInsight.isNotEmpty ? Colors.black87 : Colors.grey[600],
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

  Widget _buildRecommendationsCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.orange[50]!,
            Colors.amber[50]!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange[600],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lightbulb,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Khuyến nghị thông minh',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Được tối ưu hóa cho môi trường của bạn',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_recommendations.length} gợi ý',
                    style: TextStyle(
                      color: Colors.orange[700],
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            if (_recommendations.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange[100]!),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.pending_actions, color: Colors.grey[400], size: 48),
                      const SizedBox(height: 8),
                      Text(
                        'Đang phân tích để đưa ra khuyến nghị',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: _recommendations.asMap().entries.map((entry) {
                  final index = entry.key;
                  final recommendation = entry.value;
                  final isImportant = recommendation.contains('KHẨN CẤP') || 
                                    recommendation.contains('nguy hiểm') ||
                                    recommendation.contains('RẤT ỒN');
                  
                  return Container(
                    margin: EdgeInsets.only(bottom: index < _recommendations.length - 1 ? 12 : 0),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isImportant ? Colors.red[200]! : Colors.orange[100]!,
                        width: isImportant ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isImportant ? Colors.red[100] : Colors.orange[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isImportant ? Colors.red[700] : Colors.orange[700],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isImportant)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  margin: const EdgeInsets.only(bottom: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.red[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'QUAN TRỌNG',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red[700],
                                    ),
                                  ),
                                ),
                              Text(
                                recommendation,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: Colors.black87,
                                  fontWeight: isImportant ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isImportant)
                          Icon(
                            Icons.priority_high,
                            color: Colors.red[600],
                            size: 20,
                          ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendPredictionCard() {
    // Enhanced trend prediction with more detailed analysis
    String trendText = "Đang phân tích xu hướng...";
    String trendDescription = "Cần thêm dữ liệu để dự đoán chính xác";
    Color trendColor = Colors.grey;
    IconData trendIcon = Icons.trending_flat;
    double? trendValue;
    
    if (_recordings.length >= 5) {
      final recent = _recordings.take(5).map((r) => r['spl_mean'] as double? ?? 0.0).toList();
      final older = _recordings.skip(5).take(5).map((r) => r['spl_mean'] as double? ?? 0.0).toList();
      
      if (older.isNotEmpty) {
        final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
        final olderAvg = older.reduce((a, b) => a + b) / older.length;
        final trend = recentAvg - olderAvg;
        trendValue = trend;
        
        if (trend > 2) {
          trendText = "Xu hướng TĂNG mạnh";
          trendDescription = "Môi trường đang trở nên ồn ào hơn! Cần hành động ngay lập tức để cải thiện.";
          trendColor = Colors.red;
          trendIcon = Icons.trending_up;
        } else if (trend > 0.5) {
          trendText = "Xu hướng tăng nhẹ";
          trendDescription = "Mức độ ồn có xu hướng tăng. Nên theo dõi chặt chẽ và tìm biện pháp phòng ngừa.";
          trendColor = Colors.orange;
          trendIcon = Icons.trending_up;
        } else if (trend < -2) {
          trendText = "Xu hướng GIẢM mạnh";
          trendDescription = "Môi trường âm thanh đang được cải thiện đáng kể! Hãy duy trì các biện pháp hiện tại.";
          trendColor = Colors.green;
          trendIcon = Icons.trending_down;
        } else if (trend < -0.5) {
          trendText = "Xu hướng giảm nhẹ";
          trendDescription = "Tín hiệu tích cực! Môi trường đang dần trở nên yên tĩnh hơn.";
          trendColor = Colors.lightGreen;
          trendIcon = Icons.trending_down;
        } else {
          trendText = "Xu hướng ổn định";
          trendDescription = "Môi trường âm thanh không có biến đổi lớn. Tiếp tục duy trì hiện trạng.";
          trendColor = Colors.blue;
          trendIcon = Icons.trending_flat;
        }
      }
    }
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            trendColor.withOpacity(0.1),
            trendColor.withOpacity(0.05),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: trendColor.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: trendColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    trendIcon,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dự đoán xu hướng AI',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Phân tích ${_recordings.length >= 10 ? "10" : _recordings.length} mẫu gần nhất',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (trendValue != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: trendColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${trendValue > 0 ? "+" : ""}${trendValue.toStringAsFixed(1)}dB',
                      style: TextStyle(
                        color: trendColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: trendColor.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.insights, color: trendColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        trendText,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: trendColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trendDescription,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                  ),
                  if (_recordings.length >= 5 && trendValue != null)
                    Column(
                      children: [
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: trendColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.data_usage, color: trendColor, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Độ tin cậy: ${_recordings.length >= 20 ? "Cao" : _recordings.length >= 10 ? "Trung bình" : "Thấp"}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: trendColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentScoreCard() {
    // Enhanced environment score calculation with detailed metrics
    double score = 0.0;
    String scoreText = "";
    String scoreDescription = "";
    Color scoreColor = Colors.grey;
    List<Map<String, dynamic>> metrics = [];
    
    if (_recordings.isNotEmpty) {
      final avgDB = _recordings
        .map((r) => r['spl_mean'] as double? ?? 0.0)
        .reduce((a, b) => a + b) / _recordings.length;
      
      final whoCompliant = _recordings
        .where((r) => r['who_standard_compliance'] == 'Compliant')
        .length;
      
      final complianceRate = whoCompliant / _recordings.length;
      
      final maxDB = _recordings
        .map((r) => r['spl_mean'] as double? ?? 0.0)
        .reduce((a, b) => a > b ? a : b);
        
      final minDB = _recordings
        .map((r) => r['spl_mean'] as double? ?? 0.0)
        .reduce((a, b) => a < b ? a : b);
      
      // Enhanced score calculation
      double baseScore = 100 - (avgDB - 20) * 1.5;
      double complianceScore = complianceRate * 100;
      double consistencyScore = 100 - ((maxDB - minDB) * 2);
      
      score = (baseScore * 0.5 + complianceScore * 0.3 + consistencyScore * 0.2).clamp(0.0, 100.0);
      
      // Populate metrics
      metrics = [
        {
          'label': 'Mức trung bình',
          'value': '${avgDB.toStringAsFixed(1)}dB',
          'score': baseScore.clamp(0, 100),
          'color': _getDBLevelColor(avgDB),
        },
        {
          'label': 'Tuân thủ WHO',
          'value': '${(complianceRate * 100).toStringAsFixed(0)}%',
          'score': complianceScore,
          'color': complianceRate > 0.8 ? Colors.green : complianceRate > 0.5 ? Colors.orange : Colors.red,
        },
        {
          'label': 'Ổn định',
          'value': '${(maxDB - minDB).toStringAsFixed(1)}dB',
          'score': consistencyScore.clamp(0, 100),
          'color': (maxDB - minDB) < 10 ? Colors.green : (maxDB - minDB) < 20 ? Colors.orange : Colors.red,
        },
      ];
      
      if (score >= 90) {
        scoreText = "XUẤT SẮC";
        scoreDescription = "Môi trường âm thanh lý tưởng, an toàn cho sức khỏe";
        scoreColor = Colors.green;
      } else if (score >= 80) {
        scoreText = "TỐT";
        scoreDescription = "Môi trường âm thanh chấp nhận được, ít rủi ro";
        scoreColor = Colors.lightGreen;
      } else if (score >= 60) {
        scoreText = "TRUNG BÌNH";
        scoreDescription = "Cần cải thiện một số yếu tố môi trường";
        scoreColor = Colors.orange;
      } else if (score >= 40) {
        scoreText = "KÉM";
        scoreDescription = "Môi trường có nhiều vấn đề, cần hành động";
        scoreColor = Colors.deepOrange;
      } else {
        scoreText = "RẤT KÉM";
        scoreDescription = "Môi trường nguy hiểm, cần khắc phục ngay!";
        scoreColor = Colors.red;
      }
    }
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scoreColor.withOpacity(0.1),
            scoreColor.withOpacity(0.05),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: scoreColor.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scoreColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.eco,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Điểm số môi trường',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Đánh giá tổng thể chất lượng âm thanh',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Main Score Display
            Center(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CircularProgressIndicator(
                          value: score / 100,
                          strokeWidth: 16,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation(scoreColor),
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            '${score.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: scoreColor,
                            ),
                          ),
                          Text(
                            '/100',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: scoreColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      scoreText,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    scoreDescription,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            
            if (metrics.isNotEmpty) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.analytics, color: Colors.grey[600], size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Chi tiết đánh giá',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...metrics.map((metric) => 
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: metric['color'],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                metric['label'],
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                            Text(
                              metric['value'],
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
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
          ],
        ),
      ),
    );
  }
  
  Widget _buildSmartTimeAnalysisCard() {
    Map<int, List<double>> hourlyData = {};
    List<Map<String, dynamic>> timeInsights = [];
    
    // Group data by hour using correct timestamp field
    for (var record in _recordings) {
      final startTime = record['start_time'] as int?;
      if (startTime != null) {
        try {
          final dateTime = DateTime.fromMillisecondsSinceEpoch(startTime);
          final hour = dateTime.hour;
          final spl = record['spl_mean'] as double? ?? 0.0;
          
          if (spl > 0 && spl <= 200) { // Validate SPL data
            hourlyData.putIfAbsent(hour, () => []);
            hourlyData[hour]!.add(spl);
          }
        } catch (e) {
          // Skip invalid timestamps
          print('Invalid timestamp: $startTime');
        }
      }
    }
    
    // Calculate hourly averages and generate insights
    Map<int, double> hourlyAverage = {};
    hourlyData.forEach((hour, values) {
      if (values.isNotEmpty) {
        hourlyAverage[hour] = values.reduce((a, b) => a + b) / values.length;
      }
    });
    
    if (hourlyAverage.isNotEmpty) {
      // Find peak noise hours
      var sortedHours = hourlyAverage.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      if (sortedHours.isNotEmpty) {
        final peakHour = sortedHours.first;
        final quietHour = sortedHours.last;
        
        timeInsights.add({
          'icon': Icons.volume_up,
          'title': 'Giờ cao điểm ồn ào',
          'subtitle': 'Thời gian có tiếng ồn cao nhất trong ngày',
          'value': '${peakHour.key}:00 - ${peakHour.key + 1}:00',
          'detail': '${peakHour.value.toStringAsFixed(1)}dB',
          'color': _getDBLevelColor(peakHour.value),
        });
        
        timeInsights.add({
          'icon': Icons.volume_down,
          'title': 'Giờ yên tĩnh nhất',
          'subtitle': 'Thời gian thích hợp cho nghỉ ngơi, học tập',
          'value': '${quietHour.key}:00 - ${quietHour.key + 1}:00',
          'detail': '${quietHour.value.toStringAsFixed(1)}dB',
          'color': _getDBLevelColor(quietHour.value),
        });
      }
      
      // Analyze morning/afternoon/evening patterns
      double morningAvg = 0, afternoonAvg = 0, eveningAvg = 0;
      int morningCount = 0, afternoonCount = 0, eveningCount = 0;
      
      hourlyAverage.forEach((hour, avg) {
        if (hour >= 6 && hour < 12) {
          morningAvg += avg;
          morningCount++;
        } else if (hour >= 12 && hour < 18) {
          afternoonAvg += avg;
          afternoonCount++;
        } else if (hour >= 18 && hour <= 23) {
          eveningAvg += avg;
          eveningCount++;
        }
      });
      
      if (morningCount > 0) morningAvg /= morningCount;
      if (afternoonCount > 0) afternoonAvg /= afternoonCount;
      if (eveningCount > 0) eveningAvg /= eveningCount;
      
      List<Map<String, dynamic>> periodData = [];
      if (morningCount > 0) {
        periodData.add({
          'period': 'Sáng (6-12h)',
          'average': morningAvg,
          'icon': Icons.wb_sunny,
          'color': Colors.orange,
        });
      }
      if (afternoonCount > 0) {
        periodData.add({
          'period': 'Chiều (12-18h)',
          'average': afternoonAvg,
          'icon': Icons.wb_cloudy,
          'color': Colors.blue,
        });
      }
      if (eveningCount > 0) {
        periodData.add({
          'period': 'Tối (18-23h)',
          'average': eveningAvg,
          'icon': Icons.nightlight_round,
          'color': Colors.indigo,
        });
      }
      
      periodData.sort((a, b) => (b['average'] as double).compareTo(a['average'] as double));
    }
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple[50]!,
            Colors.deepPurple[50]!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple[600],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.schedule,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Phân tích thời gian thông minh',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'AI phân tích mẫu âm thanh theo thời gian',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.purple[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time, color: Colors.purple[600], size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '24h',
                        style: TextStyle(
                          color: Colors.purple[600],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            if (timeInsights.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.purple[100]!),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.hourglass_empty, color: Colors.grey[400], size: 48),
                      const SizedBox(height: 8),
                      Text(
                        'Thu thập thêm dữ liệu để phân tích mẫu thời gian',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: timeInsights.map((insight) => 
                  Container(
                    margin: EdgeInsets.only(bottom: timeInsights.indexOf(insight) < timeInsights.length - 1 ? 12 : 0),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.purple[100]!),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: (insight['color'] as Color).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            insight['icon'],
                            color: insight['color'],
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                insight['title'],
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                insight['subtitle'],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                insight['value'],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: insight['color'],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (insight['color'] as Color).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            insight['detail'],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: insight['color'],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Color _getDBLevelColor(double db) {
    if (db < 40) return Colors.green;
    if (db < 55) return Colors.lightGreen;
    if (db < 70) return Colors.orange;
    return Colors.red;
  }



  Color _getClassificationColor(String classification) {
    switch (classification.toLowerCase()) {
      case 'rất yên tĩnh':
      case 'yên tĩnh':
        return Colors.green;
      case 'bình thường':
        return Colors.blue;
      case 'hơi ồn':
        return Colors.orange;
      case 'ồn ào':
      case 'rất ồn':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getModernClassificationColor(String classification) {
    // Modern gradient colors with better visual appeal
    switch (classification.toLowerCase()) {
      case 'very quiet/rất yên tĩnh':
      case 'quiet/rất yên tĩnh':
      case 'quiet/yên tĩnh':
      case 'quiet/ồn không ý nghĩa':
      case 'rất yên tĩnh':
      case 'yên tĩnh':
        return const Color(0xFF4CAF50); // Modern green
      case 'moderate/vừa phải':
      case 'moderate/bình thường':  
      case 'acceptable/chấp nhận được':
      case 'bình thường':
      case 'vừa phải':
        return const Color(0xFF2196F3); // Modern blue
      case 'noisy/hơi ồn':
      case 'noisy/ồn ào':
      case 'hơi ồn':
        return const Color(0xFFFF9800); // Modern orange
      case 'very noisy/rất ồn':
      case 'loud/to':
      case 'ồn ào':
      case 'rất ồn':
        return const Color(0xFFE91E63); // Modern pink-red
      case 'harmful/có hại':
      case 'dangerous/nguy hiểm':
      case 'có hại':
      case 'nguy hiểm':
        return const Color(0xFFD32F2F); // Deep red
      default:
        return const Color(0xFF9E9E9E); // Modern grey
    }
  }

  String _getShortClassificationName(String classification) {
    // Shorten long classification names for better display
    // Group all quiet levels into one category to match filter consistency
    switch (classification.toLowerCase()) {
      case 'very quiet/rất yên tĩnh':
        return 'Yên tĩnh';
      case 'quiet/rất yên tĩnh':
        return 'Yên tĩnh';
      case 'quiet/yên tĩnh':
        return 'Yên tĩnh';
      case 'quiet/ồn không ý nghĩa':
        return 'Yên tĩnh';
      case 'moderate/vừa phải':
        return 'Vừa phải';
      case 'moderate/bình thường':
        return 'Bình thường';
      case 'acceptable/chấp nhận được':
        return 'Chấp nhận được';
      case 'noisy/hơi ồn':
        return 'Hơi ồn';
      case 'noisy/ồn ào':
        return 'Ồn ào';
      case 'very noisy/rất ồn':
        return 'Rất ồn';
      case 'loud/to':
        return 'To';
      case 'harmful/có hại':
        return 'Có hại';
      case 'dangerous/nguy hiểm':
        return 'Nguy hiểm';
      default:
        return classification.length > 15 
            ? '${classification.substring(0, 12)}...' 
            : classification;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildTrendStat(String label, String value, IconData icon, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  List<BarChartGroupData> _buildModernHourlyBarData(Map<int, List<double>> hourlyData) {
    return List.generate(24, (index) {
      final hourData = hourlyData[index] ?? [];
      final avgValue = hourData.isEmpty 
          ? 0.0 
          : hourData.reduce((a, b) => a + b) / hourData.length;
      
      // Determine bar color based on noise level
      Color barColor;
      if (avgValue < 40) {
        barColor = Colors.green.shade400;
      } else if (avgValue < 55) {
        barColor = Colors.blue.shade400;
      } else if (avgValue < 70) {
        barColor = Colors.orange.shade400;
      } else {
        barColor = Colors.red.shade400;
      }
      
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: avgValue,
            color: barColor,
            width: 12,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                barColor.withOpacity(0.7),
                barColor,
              ],
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 80,
              color: Colors.grey.withOpacity(0.1),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildPeakHoursAnalysis(Map<int, List<double>> hourlyData) {
    // Find peak hours
    double maxAvg = 0;
    int peakHour = 0;
    double minAvg = 100;
    int quietHour = 0;
    
    for (int hour = 0; hour < 24; hour++) {
      final hourDataList = hourlyData[hour] ?? [];
      if (hourDataList.isNotEmpty) {
        final avg = hourDataList.reduce((a, b) => a + b) / hourDataList.length;
        
        if (avg > maxAvg) {
          maxAvg = avg;
          peakHour = hour;
        }
        
        if (avg < minAvg) {
          minAvg = avg;
          quietHour = hour;
        }
      }
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildHourAnalysisItem(
                'Cao điểm',
                '${peakHour.toString().padLeft(2, '0')}:00',
                '${maxAvg.toStringAsFixed(1)} dB',
                Icons.trending_up,
                Colors.red.shade500,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildHourAnalysisItem(
                'Yên tĩnh nhất',
                '${quietHour.toString().padLeft(2, '0')}:00',
                '${minAvg.toStringAsFixed(1)} dB',
                Icons.trending_down,
                Colors.green.shade500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _getHourlyAdvice(peakHour, quietHour),
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildHourAnalysisItem(String label, String time, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  String _getHourlyAdvice(int peakHour, int quietHour) {
    if (peakHour >= 6 && peakHour <= 18) {
      return '💡 Mức ồn cao vào ban ngày (${peakHour}h) là bình thường. Nên thư giãn vào ${quietHour}h.';
    } else if (peakHour >= 22 || peakHour <= 6) {
      return '⚠️ Mức ồn cao vào đêm muộn (${peakHour}h) có thể ảnh hưởng giấc ngủ. Cần cải thiện.';
    } else {
      return '📊 Mức ồn tối đa vào ${peakHour}h. Thời gian yên tĩnh nhất là ${quietHour}h.';
    }
  }

  void _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _loadStatistics();
    }
  }
}