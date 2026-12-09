import 'package:flutter_test/flutter_test.dart';
import 'package:yevmiye_takip/models/alarm.dart';
import 'package:yevmiye_takip/models/daily_record.dart';
import 'package:yevmiye_takip/models/worker.dart';

void main() {
  group('Corrupt record parsing safety', () {
    test('DailyRecord.fromMap handles invalid status and date safely', () {
      final record = DailyRecord.fromMap({
        'id': 1,
        'worker_id': 7,
        'date': '2026-12-10',
        'status': 'corrupted_enum_value',
        'amount': null,
        'is_paid': null,
        'created_at': 'not-an-iso-date',
      });

      expect(record.id, 1);
      expect(record.workerId, 7);
      expect(record.status, WorkStatus.absent);
      expect(record.amount, 0.0);
      expect(record.isPaid, false);
      expect(record.createdAt, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('Worker.fromMap handles corrupt timestamps and numeric nulls safely',
        () {
      final worker = Worker.fromMap({
        'id': 3,
        'name': 'Ali',
        'daily_wage': null,
        'is_active': 1,
        'created_at': 'invalid',
        'updated_at': null,
      });

      expect(worker.id, 3);
      expect(worker.name, 'Ali');
      expect(worker.dailyWage, 0.0);
      expect(worker.isActive, true);
      expect(worker.createdAt, DateTime.fromMillisecondsSinceEpoch(0));
      expect(worker.updatedAt, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('Alarm.fromMap clamps out-of-range times and skips invalid repeat days',
        () {
      final alarm = Alarm.fromMap({
        'id': 9,
        'hour': 99,
        'minute': -5,
        'is_active': 1,
        'repeat_days': '1,bad,99,5,1',
        'vibrate': null,
        'created_at': null,
      });

      expect(alarm.id, 9);
      expect(alarm.hour, 23);
      expect(alarm.minute, 0);
      expect(alarm.repeatDays, [1, 5]);
      expect(alarm.vibrate, true);
      expect(alarm.createdAt, '');
    });
  });
}
