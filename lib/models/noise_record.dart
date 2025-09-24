class NoiseRecord {
  final int id; // DB id
  final DateTime start;
  final DateTime end;
  final double meanDb; // mean loudness over 10s window
  final String label; // silence/normal/noisy


  NoiseRecord({
    required this.id,
    required this.start,
    required this.end,
    required this.meanDb,
    required this.label,
  });


  Map<String, dynamic> toMap() => {
    'id': id,
    'start': start.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
    'mean_db': meanDb,
    'label': label,
  };


  factory NoiseRecord.fromMap(Map<String, dynamic> m) => NoiseRecord(
    id: m['id'] as int,
    start: DateTime.fromMillisecondsSinceEpoch(m['start'] as int),
    end: DateTime.fromMillisecondsSinceEpoch(m['end'] as int),
    meanDb: (m['mean_db'] as num).toDouble(),
    label: m['label'] as String,
  );
}