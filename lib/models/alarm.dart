class Alarm {
  final int? id;
  final int hour;
  final int minute;
  final bool isActive;
  final String label;
  final String? ringtonePath;
  final List<int> repeatDays;
  final bool vibrate;
  final int? systemAlarmId;
  final String createdAt;

  Alarm({
    this.id,
    required this.hour,
    required this.minute,
    this.isActive = true,
    this.label = 'Yevmiye',
    this.ringtonePath,
    this.repeatDays = const [],
    this.vibrate = true,
    this.systemAlarmId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'is_active': isActive ? 1 : 0,
      'label': label,
      'ringtone_path': ringtonePath,
      'repeat_days': repeatDays.join(','),
      'vibrate': vibrate ? 1 : 0,
      'system_alarm_id': systemAlarmId,
      'created_at': createdAt,
    };
  }

  factory Alarm.fromMap(Map<String, dynamic> map) {
    final parsedDays = (map['repeat_days']?.toString() ?? '')
        .split(',')
        .map((day) => int.tryParse(day.trim()))
        .whereType<int>()
        .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
        .toSet()
        .toList()
      ..sort();

    return Alarm(
      id: (map['id'] as num?)?.toInt(),
      hour: ((map['hour'] as num?)?.toInt() ?? 0).clamp(0, 23),
      minute: ((map['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      isActive: (map['is_active'] as num?)?.toInt() == 1,
      label: map['label']?.toString() ?? '',
      ringtonePath: map['ringtone_path']?.toString(),
      repeatDays: parsedDays,
      vibrate: ((map['vibrate'] as num?)?.toInt() ?? 1) == 1,
      systemAlarmId: (map['system_alarm_id'] as num?)?.toInt(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }

  Alarm copyWith({
    int? id,
    int? hour,
    int? minute,
    bool? isActive,
    String? label,
    String? ringtonePath,
    List<int>? repeatDays,
    bool? vibrate,
    int? systemAlarmId,
    bool clearSystemAlarmId = false,
    String? createdAt,
  }) {
    return Alarm(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      isActive: isActive ?? this.isActive,
      label: label ?? this.label,
      ringtonePath: ringtonePath ?? this.ringtonePath,
      repeatDays: repeatDays ?? this.repeatDays,
      vibrate: vibrate ?? this.vibrate,
      systemAlarmId:
          clearSystemAlarmId ? null : systemAlarmId ?? this.systemAlarmId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
