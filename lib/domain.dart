typedef RecordData = Map<String, dynamic>;

const collections = [
  'clients',
  'events',
  'packages',
  'vendors',
  'schedules',
  'tasks',
  'assignments',
  'extras',
];

List<RecordData> rows(RecordData db, String key) => (db[key] as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();
RecordData? recordById(RecordData db, String key, String? id) {
  for (final item in rows(db, key)) {
    if (item['id'] == id) return item;
  }
  return null;
}

List<RecordData> related(RecordData db, String key, String event) =>
    rows(db, key).where((r) => r['event'] == event).toList();
String label(RecordData? row) => row?['name']?.toString() ?? '—';
int amount(Object? value) => int.tryParse('$value') ?? 0;
String rupiah(Object? value) =>
    'Rp${amount(value).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
int estimate(RecordData db, RecordData event) =>
    amount(event['agreed']) +
    related(db, 'extras', event['id'])
        .where((e) => e['status'] == 'Disetujui')
        .fold<int>(0, (sum, x) => sum + amount(x['price']));
int? progress(RecordData db, String event) {
  final active = related(
    db,
    'tasks',
    event,
  ).where((r) => r['status'] != 'Batal').toList();
  if (active.isEmpty) return null;
  return (active.fold<int>(
            0,
            (sum, r) =>
                sum + (r['status'] == 'Selesai' ? 100 : amount(r['progress'])),
          ) /
          active.length)
      .round();
}

bool scheduleConflict(RecordData db, RecordData row) =>
    related(db, 'schedules', row['event']).any(
      (r) =>
          r['id'] != row['id'] &&
          r['date'] == row['date'] &&
          r['status'] != 'Batal' &&
          row['status'] != 'Batal' &&
          (r['start'] as String).compareTo(row['end']) < 0 &&
          (row['start'] as String).compareTo(r['end']) < 0,
    );

String normalize(String x) =>
    x.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
List<String> services(Object? value) => '$value'
    .split(',')
    .map(normalize)
    .where((s) => s.isNotEmpty && s != 'null')
    .toList();

String? validate(
  RecordData db,
  String module,
  RecordData row, {
  bool creating = false,
}) {
  String str(String key) => '${row[key] ?? ''}'.trim();
  if (str('name').isEmpty) return 'Nama wajib diisi.';
  if (module == 'clients') {
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(str('email'))) {
      return 'Masukkan email yang valid.';
    }
    if (!RegExp(r'^\+?[0-9 -]{8,20}$').hasMatch(str('contact'))) {
      return 'Masukkan nomor kontak yang valid.';
    }
    if (rows(db, 'clients').any(
      (r) =>
          r['id'] != row['id'] &&
          normalize('${r['email']}') == normalize(str('email')),
    )) {
      return 'Email sudah dipakai oleh klien lain.';
    }
  }
  if (module == 'events') {
    final client = recordById(db, 'clients', row['client']);
    if (client == null || (creating && client['status'] != 'Aktif')) {
      return 'Pilih klien aktif.';
    }
  }
  if (module == 'events' || module == 'schedules') {
    if (DateTime.tryParse(str('date')) == null) return 'Pilih tanggal.';
    final clock = RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$');
    if (!clock.hasMatch(str('start')) ||
        !clock.hasMatch(str('end')) ||
        str('end').compareTo(str('start')) <= 0) {
      return 'Jam selesai harus setelah jam mulai.';
    }
    if (str('location').isEmpty) return 'Lokasi wajib diisi.';
  }
  if (['packages', 'extras', 'assignments'].contains(module) &&
      ((int.tryParse(str('price')) ?? -1) < 0 ||
          amount(row['price']) > 1000000000000)) {
    return 'Masukkan nominal rupiah bulat yang valid.';
  }
  if (module == 'extras') {
    final event = recordById(db, 'events', row['event']);
    final key = normalize(str('name'));
    if (services(event?['included']).contains(key)) {
      return 'Layanan ini sudah termasuk dalam paket.';
    }
    if (related(
      db,
      'extras',
      str('event'),
    ).any((r) => r['id'] != row['id'] && normalize('${r['name']}') == key)) {
      return 'Tambahan dengan nama ini sudah tercatat.';
    }
  }
  if (module == 'assignments' &&
      (recordById(db, 'vendors', row['vendor'])?['status'] != 'Aktif')) {
    return 'Pilih vendor aktif.';
  }
  if (module == 'vendors' &&
      (str('category').isEmpty || str('contact').isEmpty)) {
    return 'Kategori dan kontak vendor wajib diisi.';
  }
  if (module == 'tasks') {
    if (DateTime.tryParse(str('date')) == null) return 'Pilih tenggat tugas.';
    final p = int.tryParse(str('progress'));
    if (p == null || p < 0 || p > 100) return 'Progres harus 0–100.';
  }
  return null;
}

void saveRow(RecordData db, String module, RecordData row) {
  final data = rows(db, module);
  final index = data.indexWhere((r) => r['id'] == row['id']);
  if (index < 0) {
    data.add(row);
  } else {
    data[index] = row;
  }
  db[module] = data;
}

RecordData selectPackage(RecordData db, RecordData event, RecordData package) {
  if (package['status'] != 'Aktif') throw StateError('Pilih paket aktif.');
  if (related(db, 'extras', event['id']).any(
    (x) => services(package['services']).contains(normalize('${x['name']}')),
  )) {
    throw StateError('Ada tambahan yang sudah termasuk dalam paket baru.');
  }
  return {
    ...event,
    'package': package['id'],
    'packageName': package['name'],
    'agreed': amount(package['price']),
    'included': package['services'],
  };
}

RecordData projection(RecordData db, String clientId) {
  final events = rows(db, 'events').where((e) => e['client'] == clientId).map((
    e,
  ) {
    final id = e['id'] as String;
    return {
      for (final k in [
        'id',
        'name',
        'date',
        'start',
        'end',
        'location',
        'status',
        'packageName',
        'agreed',
        'included',
      ])
        if (e[k] != null) k: e[k],
      'estimate': estimate(db, e),
      'progress': progress(db, id),
      'extras': related(db, 'extras', id)
          .where((r) => r['status'] == 'Disetujui')
          .map((r) => {'name': r['name'], 'price': r['price']})
          .toList(),
      'vendors': related(db, 'assignments', id)
          .where((r) => r['status'] != 'Diganti')
          .map(
            (r) => {
              'name': r['name'],
              'category': r['category'],
              'status': r['status'],
            },
          )
          .toList(),
      'schedules': related(db, 'schedules', id)
          .where((r) => r['visible'] == true)
          .map(
            (r) => {
              for (final k in [
                'name',
                'date',
                'start',
                'end',
                'location',
                'status',
              ])
                k: r[k],
            },
          )
          .toList(),
      'tasks': related(db, 'tasks', id)
          .where((r) => r['visible'] == true)
          .map(
            (r) => {
              for (final k in ['name', 'date', 'status', 'progress']) k: r[k],
            },
          )
          .toList(),
    };
  }).toList();
  return {'name': label(recordById(db, 'clients', clientId)), 'events': events};
}

RecordData demoData() {
  String day(int delta) => DateTime.now()
      .add(Duration(days: delta))
      .toIso8601String()
      .substring(0, 10);
  return {
    'clients': [
      {
        'id': 'c1',
        'name': 'Alya & Raka',
        'email': 'alya@example.test',
        'contact': '0800000001',
        'status': 'Aktif',
      },
      {
        'id': 'c2',
        'name': 'Nadia & Dimas',
        'email': 'nadia@example.test',
        'contact': '0800000002',
        'status': 'Aktif',
      },
    ],
    'events': [
      {
        'id': 'e1',
        'client': 'c1',
        'name': 'Pernikahan Alya & Raka',
        'date': day(21),
        'start': '09:00',
        'end': '14:00',
        'location': 'Grand Ballroom Medan',
        'status': 'Dikonfirmasi',
        'package': 'p1',
        'packageName': 'Anggrek',
        'agreed': 12000000,
        'included': 'Dekorasi, Dokumentasi',
        'notes': '',
      },
      {
        'id': 'e2',
        'client': 'c2',
        'name': 'Pernikahan Nadia & Dimas',
        'date': day(35),
        'start': '10:00',
        'end': '15:00',
        'location': 'Taman Sari',
        'status': 'Direncanakan',
        'package': 'p2',
        'packageName': 'Melati',
        'agreed': 8500000,
        'included': 'Dekorasi',
        'notes': '',
      },
    ],
    'packages': [
      {
        'id': 'p1',
        'name': 'Anggrek',
        'price': 12000000,
        'status': 'Aktif',
        'services': 'Dekorasi, Dokumentasi',
      },
      {
        'id': 'p2',
        'name': 'Melati',
        'price': 8500000,
        'status': 'Aktif',
        'services': 'Dekorasi',
      },
    ],
    'vendors': [
      {
        'id': 'v1',
        'name': 'Bunga Raya',
        'category': 'Dekorasi',
        'contact': '0800000003',
        'status': 'Aktif',
        'notes': '',
      },
      {
        'id': 'v2',
        'name': 'Lensa Pagi',
        'category': 'Dokumentasi',
        'contact': '0800000004',
        'status': 'Aktif',
        'notes': '',
      },
    ],
    'schedules': [
      {
        'id': 's1',
        'event': 'e1',
        'name': 'Akad nikah',
        'date': day(21),
        'start': '09:00',
        'end': '10:00',
        'location': 'Grand Ballroom Medan',
        'status': 'Dikonfirmasi',
        'visible': true,
      },
    ],
    'tasks': [
      for (var i = 0; i < 4; i++)
        {
          'id': 't$i',
          'event': 'e1',
          'name': [
            'Konfirmasi lokasi',
            'Cek dekorasi',
            'Rundown akad',
            'Cek daftar tamu',
          ][i],
          'date': day(14),
          'status': i < 3 ? 'Selesai' : 'Belum mulai',
          'progress': i < 3 ? 100 : 0,
          'visible': true,
          'notes': 'Tim WO',
        },
    ],
    'assignments': [
      {
        'id': 'a1',
        'event': 'e1',
        'vendor': 'v1',
        'name': 'Bunga Raya',
        'category': 'Dekorasi',
        'price': 2500000,
        'status': 'Ditetapkan',
        'notes': '',
      },
    ],
    'extras': [
      {
        'id': 'x1',
        'event': 'e1',
        'name': 'Panggung tambahan',
        'price': 500000,
        'status': 'Disetujui',
        'notes': '',
      },
    ],
  };
}
