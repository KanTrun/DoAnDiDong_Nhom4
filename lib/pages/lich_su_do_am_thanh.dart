import 'package:flutter/material.dart';
import '../services/professional_db_service.dart';

/// 📋 Trang Lịch Sử Đo Âm Thanh - Hoàn Chỉnh
class LichSuDoAmThanh extends StatefulWidget {
  const LichSuDoAmThanh({Key? key}) : super(key: key);

  @override
  State<LichSuDoAmThanh> createState() => _LichSuDoAmThanhState();
}

class _LichSuDoAmThanhState extends State<LichSuDoAmThanh> {
  final ProfessionalDBService _dbService = ProfessionalDBService();
  
  List<Map<String, dynamic>> _recordings = [];
  bool _isLoading = true;
  String _filterType = 'Tất cả';
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _loadRecordings();
  }

  /// Map Vietnamese filter names to database classification patterns
  String? _mapFilterToClassification(String filter) {
    if (filter == 'Tất cả') return null;
    // Không dùng mapping cứng, thay vào đó dùng partial matching trong _loadRecordings
    return null;
  }

  Future<void> _loadRecordings() async {
    setState(() => _isLoading = true);
    
    try {
      final mappedClassification = _mapFilterToClassification(_filterType);
      
      final recordings = await _dbService.getProfessionalRecordings(
        startDate: _selectedDate,
        endDate: _selectedDate?.add(const Duration(days: 1)),
        classification: mappedClassification,
        limit: 100,
      );
      
      // Apply filter using exact pattern matching
      List<Map<String, dynamic>> filteredRecordings = recordings;
      
      if (_filterType != 'Tất cả') {
        filteredRecordings = recordings.where((record) {
          final classification = record['noise_classification'] as String? ?? '';
          
          return switch (_filterType) {
            'Yên tĩnh' => classification == 'Quiet/Ồn không ý nghĩa' || 
                          classification == 'Very Quiet/Rất yên tĩnh' ||
                          classification == 'Quiet/Yên tĩnh',
            'Vừa phải' => classification == 'Moderate/Vừa phải',
            'Ồn ào' => classification == 'Noisy/Ồn ão',
            'Rất ồn' => classification == 'Very Noisy/Rất ồn ào',
            'Có hại' => classification == 'Harmful/Có hại',
            'Nguy hiểm' => classification == 'Dangerous/Nguy hiểm',
            _ => true,
          };
        }).toList();
      }
      
      setState(() {
        _recordings = filteredRecordings;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi tải dữ liệu: $e')),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lịch Sử Đo Âm Thanh',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecordings,
          ),
        ],
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              _buildSummaryStats(),
              _buildQuickFilters(),
              Expanded(
                child: _recordings.isEmpty
                  ? _buildEmptyState()
                  : _buildRecordingsList(),
              ),
            ],
          ),
    );
  }

  Widget _buildSummaryStats() {
    if (_recordings.isEmpty) return const SizedBox();
    
    final totalRecordings = _recordings.length;
    final avgDB = _recordings
      .map((r) => r['spl_mean'] as double? ?? 0.0)
      .reduce((a, b) => a + b) / totalRecordings;
    final maxDB = _recordings
      .map((r) => r['spl_max'] as double? ?? 0.0)
      .reduce((a, b) => a > b ? a : b);
    final totalTime = _recordings
      .map((r) => r['duration_seconds'] as double? ?? 0.0)
      .reduce((a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Tổng số lần đo',
              '$totalRecordings',
              Icons.mic,
              Colors.blue,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'TB âm thanh',
              '${avgDB.toStringAsFixed(1)} dB',
              Icons.volume_up,
              Colors.orange,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Đỉnh cao nhất',
              '${maxDB.toStringAsFixed(1)} dB',
              Icons.trending_up,
              Colors.red,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Tổng thời gian',
              '${(totalTime / 60).toStringAsFixed(0)}p',
              Icons.timer,
              Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: color.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilters() {
    final filters = ['Tất cả', 'Yên tĩnh', 'Vừa phải', 'Ồn ào', 'Rất ồn', 'Có hại', 'Nguy hiểm'];
    
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _filterType == filter;
          
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => _filterType = filter);
                _loadRecordings();
              },
              selectedColor: Colors.blue.withOpacity(0.2),
              checkmarkColor: Colors.blue,
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecordingsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _recordings.length,
      itemBuilder: (context, index) {
        final record = _recordings[index];
        return _buildRecordingCard(record, index);
      },
    );
  }

  Widget _buildRecordingCard(Map<String, dynamic> record, int index) {
    final startTime = DateTime.fromMillisecondsSinceEpoch(record['start_time']);
    final duration = (record['duration_seconds'] as double? ?? 0.0).toInt();
    final splMean = record['spl_mean'] as double? ?? 0.0;
    final classification = record['noise_classification'] as String? ?? 'Không xác định';
    final laeq = record['laeq'] as double? ?? 0.0;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showRecordingDetail(record),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getDBColor(splMean),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${splMean.toStringAsFixed(1)} dB',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _formatDateTime(startTime),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Text(
                    '${duration}s',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Phân loại: $classification',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'LAeq: ${laeq.toStringAsFixed(1)} dB',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Icon(
                        _getComplianceIcon(record['who_standard_compliance']),
                        color: _getComplianceColor(record['who_standard_compliance']),
                        size: 20,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'WHO',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (splMean - 20) / 70, // Normalized từ 20-90 dB
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation(_getDBColor(splMean)),
                minHeight: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Chưa có dữ liệu đo âm thanh',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Hãy bắt đầu đo âm thanh để xem lịch sử',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.mic),
            label: const Text('Bắt đầu đo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Color _getDBColor(double db) {
    if (db < 40) return Colors.green;
    if (db < 55) return Colors.lightGreen;
    if (db < 70) return Colors.orange;
    return Colors.red;
  }

  IconData _getComplianceIcon(String? compliance) {
    switch (compliance) {
      case 'Compliant':
      case 'Excellent':
      case 'Good':
        return Icons.check_circle;
      case 'Caution':
        return Icons.warning;
      default:
        return Icons.error;
    }
  }

  Color _getComplianceColor(String? compliance) {
    switch (compliance) {
      case 'Compliant':
      case 'Excellent':
      case 'Good':
        return Colors.green;
      case 'Caution':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lọc dữ liệu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Chọn ngày'),
              subtitle: Text(_selectedDate != null 
                ? _formatDateTime(_selectedDate!) 
                : 'Tất cả các ngày'),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (date != null) {
                  setState(() => _selectedDate = date);
                }
              },
            ),
            if (_selectedDate != null)
              ListTile(
                title: const Text('Xóa bộ lọc ngày'),
                trailing: const Icon(Icons.clear),
                onTap: () => setState(() => _selectedDate = null),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _loadRecordings();
            },
            child: const Text('Áp dụng'),
          ),
        ],
      ),
    );
  }

  void _showRecordingDetail(Map<String, dynamic> record) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chi tiết phiên đo #${record['id']}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              _buildDetailRow('Thời gian bắt đầu', 
                _formatDateTime(DateTime.fromMillisecondsSinceEpoch(record['start_time']))),
              _buildDetailRow('Thời gian kết thúc', 
                _formatDateTime(DateTime.fromMillisecondsSinceEpoch(record['end_time']))),
              _buildDetailRow('Thời lượng', '${record['duration_seconds']?.toStringAsFixed(0)}s'),
              
              const Divider(),
              
              _buildDetailRow('SPL Trung bình', '${record['spl_mean']?.toStringAsFixed(1)} dB'),
              _buildDetailRow('SPL Tối thiểu', '${record['spl_min']?.toStringAsFixed(1)} dB'),
              _buildDetailRow('SPL Tối đa', '${record['spl_max']?.toStringAsFixed(1)} dB'),
              _buildDetailRow('LAeq', '${record['laeq']?.toStringAsFixed(1)} dB'),
              
              const Divider(),
              
              _buildDetailRow('Phân loại', record['noise_classification']),
              _buildDetailRow('Tác động môi trường', record['environmental_impact']),
              _buildDetailRow('WHO Compliance', record['who_standard_compliance']),
              _buildDetailRow('EPA Compliance', record['epa_standard_compliance']),
              
              const SizedBox(height: 24),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: const TextStyle(color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
