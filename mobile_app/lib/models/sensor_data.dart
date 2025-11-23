class SensorData {
  final double suhu;
  final String pintu;
  final String buzzer;
  final DateTime waktu;

  SensorData({
    required this.suhu,
    required this.pintu,
    required this.buzzer,
    required this.waktu,
  });

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      suhu: (json['suhu'] as num).toDouble(),
      pintu: json['pintu'] as String,
      buzzer: json['buzzer'] as String,
      waktu: DateTime.parse(json['waktu'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'suhu': suhu,
      'pintu': pintu,
      'buzzer': buzzer,
      'waktu': waktu.toIso8601String(),
    };
  }

  bool get isPintuTerbuka => pintu.toLowerCase() == 'terbuka';
  bool get isBuzzerOn => buzzer.toUpperCase() == 'ON';
  bool get isSuhuNormal => suhu >= -5 && suhu <= 5;
  bool get isSuhuBahaya => suhu >= 35.0;
}
