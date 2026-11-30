import 'package:flutter_test/flutter_test.dart';
import 'package:worganice_rebuild/domain.dart';

void main() {
  late RecordData db;
  setUp(() => db = demoData());

  test('FR-2.2 rejects malformed client email and duplicate email', () {
    final row = {...recordById(db, 'clients', 'c1')!, 'id': 'new'};
    expect(
      validate(db, 'clients', {...row, 'email': 'broken'}),
      contains('valid'),
    );
    expect(validate(db, 'clients', row), contains('dipakai'));
  });
  test('FR-2.4 requires an active existing client', () {
    final event = recordById(db, 'events', 'e1')!;
    expect(
      validate(db, 'events', {...event, 'client': 'missing'}, creating: true),
      contains('aktif'),
    );
    saveRow(db, 'clients', {
      ...recordById(db, 'clients', 'c1')!,
      'status': 'Nonaktif',
    });
    expect(validate(db, 'events', event, creating: true), contains('aktif'));
    expect(validate(db, 'events', event), isNull);
  });
  test('FR-2.5 rejects equal and reversed event times', () {
    final event = recordById(db, 'events', 'e1')!;
    expect(
      validate(db, 'events', {...event, 'end': event['start']}),
      contains('setelah'),
    );
    expect(
      validate(db, 'events', {...event, 'end': '08:59'}),
      contains('setelah'),
    );
    expect(validate(db, 'events', {...event, 'end': '09:01'}), isNull);
  });
  test('FR-2.6 updating one event preserves all other records', () {
    final other = recordById(db, 'events', 'e2');
    saveRow(db, 'events', {
      ...recordById(db, 'events', 'e1')!,
      'location': 'Gedung baru',
    });
    expect(recordById(db, 'events', 'e2'), other);
    expect(recordById(db, 'events', 'e1')!['location'], 'Gedung baru');
  });
  test('FR-3.2 rejects negative and fractional prices', () {
    final row = recordById(db, 'packages', 'p1')!;
    expect(validate(db, 'packages', {...row, 'price': 0}), isNull);
    expect(validate(db, 'packages', {...row, 'price': -1}), isNotNull);
    expect(validate(db, 'packages', {...row, 'price': '1.5'}), isNotNull);
  });
  test('FR-3.4 keeps the agreed price after a catalogue edit', () {
    final p = recordById(db, 'packages', 'p1')!;
    final event = selectPackage(db, recordById(db, 'events', 'e1')!, p);
    saveRow(db, 'packages', {...p, 'price': 18000000});
    expect(event['agreed'], 12000000);
    expect(estimate(db, event), 12500000);
  });
  test('FR-3.6 and FR-4.6 exclude unapproved and vendor charges', () {
    saveRow(db, 'extras', {
      'id': 'draft',
      'event': 'e1',
      'name': 'Orkestra',
      'price': 99999999,
      'status': 'Diusulkan',
    });
    expect(estimate(db, recordById(db, 'events', 'e1')!), 12500000);
  });
  test('FR-3.7 detects included and already added services', () {
    final row = {
      'id': 'new',
      'event': 'e1',
      'name': '  dEKorasi  ',
      'price': 1000,
    };
    expect(validate(db, 'extras', row), contains('termasuk'));
    expect(
      validate(db, 'extras', {...row, 'name': 'panggung   tambahan'}),
      contains('tercatat'),
    );
  });
  test('FR-4.5 rejects inactive vendor assignment', () {
    saveRow(db, 'vendors', {
      ...recordById(db, 'vendors', 'v1')!,
      'status': 'Nonaktif',
    });
    expect(
      validate(db, 'assignments', {
        'name': 'Bunga Raya',
        'vendor': 'v1',
        'price': 0,
      }),
      contains('aktif'),
    );
  });
  test(
    'FR-5.9 finds overlap but permits touching and other-event intervals',
    () {
      final sample = related(db, 'schedules', 'e1').single;
      final row = {...sample, 'id': 'other', 'start': '09:59', 'end': '11:00'};
      expect(scheduleConflict(db, row), isTrue);
      expect(scheduleConflict(db, {...row, 'start': '10:00'}), isFalse);
      expect(scheduleConflict(db, {...row, 'event': 'e2'}), isFalse);
    },
  );
  test('FR-5.6 progress boundaries reject 101 and minus one', () {
    final row = related(db, 'tasks', 'e1').first;
    expect(validate(db, 'tasks', {...row, 'progress': 0}), isNull);
    expect(validate(db, 'tasks', {...row, 'progress': 100}), isNull);
    expect(validate(db, 'tasks', {...row, 'progress': 101}), isNotNull);
    expect(validate(db, 'tasks', {...row, 'progress': -1}), isNotNull);
  });
  test('FR-5.7 averages active tasks and represents empty state', () {
    expect(progress(db, 'e1'), 75);
    expect(progress(db, 'e2'), isNull);
    final task = related(db, 'tasks', 'e1').last;
    saveRow(db, 'tasks', {...task, 'status': 'Batal'});
    expect(progress(db, 'e1'), 100);
  });
  test(
    'FR-6.5 client views contain different events and limited vendor data',
    () {
      final a = rows(projection(db, 'c1'), 'events').single;
      final b = rows(projection(db, 'c2'), 'events').single;
      expect([a['id'], b['id']], ['e1', 'e2']);
      expect(
        rows(a, 'vendors').single.keys,
        unorderedEquals(['name', 'category', 'status']),
      );
      expect(rows(a, 'extras').single['price'], 500000);
      expect(rows(b, 'vendors'), isEmpty);
    },
  );
  test('FR-6.7 client view omits schedules and tasks withheld by admin', () {
    final task = related(db, 'tasks', 'e1').first;
    saveRow(db, 'tasks', {...task, 'visible': false});
    final event = rows(projection(db, 'c1'), 'events').single;
    expect(rows(event, 'tasks').map(label), isNot(contains(label(task))));
  });
}
