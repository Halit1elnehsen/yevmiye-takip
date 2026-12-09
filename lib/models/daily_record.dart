enum WorkStatus { completed, half, absent }

WorkStatus _parseWorkStatus(Object? raw) {
  if (raw is String) {
    for (final value in WorkStatus.values) {
      if (value.name == raw) return value;
    }
  }
  if (raw is int && raw >= 0 && raw < WorkStatus.values.length) {
    return WorkStatus.values[raw];
  }
  return WorkStatus.absent;
}

class DailyRecord {
  final int? id;
  final int workerId;
  final String date; // YYYY-MM-DD format
  final WorkStatus status;
  final double amount;
  final bool isPaid;
  final String? notes;
  final DateTime createdAt;

  DailyRecord({
    this.id,
    required this.workerId,
    required this.date,
    required this.status,
    required this.amount,
    this.isPaid = false,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'worker_id': workerId,
      'date': date,
      'status': status.name,
      'amount': amount,
      'is_paid': isPaid ? 1 : 0,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory DailyRecord.fromMap(Map<String, dynamic> map) {
    return DailyRecord(
      id: (map['id'] as num?)?.toInt(),
      workerId: (map['worker_id'] as num?)?.toInt() ?? 0,
      date: map['date']?.toString() ?? '',
      status: _parseWorkStatus(map['status']),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      isPaid: (map['is_paid'] as num?)?.toInt() == 1,
      notes: map['notes']?.toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  DailyRecord copyWith({
    int? id,
    int? workerId,
    String? date,
    WorkStatus? status,
    double? amount,
    bool? isPaid,
    String? notes,
    DateTime? createdAt,
  }) {
    return DailyRecord(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      date: date ?? this.date,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      isPaid: isPaid ?? this.isPaid,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
