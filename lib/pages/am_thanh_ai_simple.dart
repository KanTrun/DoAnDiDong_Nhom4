import 'package:flutter/material.dart';
import '../esc50_srv.dart';

class AmThanhPage extends StatefulWidget {
  const AmThanhPage({super.key});

  @override
  State<AmThanhPage> createState() => _AmThanhPageState();
}

class _AmThanhPageState extends State<AmThanhPage> {
  final Esc50Service _service = Esc50Service();
  bool _isInitialized = false;
  bool _isRecording = false;
  String _result = 'Chưa có kết quả';

  @override
  void initState() {
    super.initState();
    _initService();
  }

  Future<void> _initService() async {
    try {
      await _service.initModel();
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      setState(() {
        _result = 'Lỗi khởi tạo: $e';
      });
    }
  }

  Future<void> _startRecording() async {
    if (!_isInitialized || _isRecording) return;

    setState(() {
      _isRecording = true;
      _result = 'Đang ghi âm...';
    });

    try {
      final prediction = await _service.recordAndPredict();
      setState(() {
        _result = prediction?.label ?? 'Không nhận diện được';
        _isRecording = false;
      });
    } catch (e) {
      setState(() {
        _result = 'Lỗi: $e';
        _isRecording = false;
      });
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Âm thanh AI'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _isInitialized ? 'ESC-50 AI sẵn sàng!' : 'Đang khởi tạo...',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _isInitialized && !_isRecording ? _startRecording : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
              ),
              child: Text(
                _isRecording ? 'Đang ghi âm...' : 'Bắt đầu ghi âm 5s',
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
            const SizedBox(height: 40),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  const Text('Kết quả:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(_result, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}