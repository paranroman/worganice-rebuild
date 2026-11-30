import 'package:flutter/material.dart';
import 'domain.dart';
import 'storage.dart';

void main() => runApp(const WOrganice());

class WOrganice extends StatelessWidget {
  const WOrganice({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WOrganice',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff6b3653)),
      scaffoldBackgroundColor: const Color(0xfffff9f5),
      useMaterial3: true,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.only(bottom: 12),
      ),
    ),
    home: const Workspace(),
  );
}

const titles = {
  'clients': 'Klien',
  'events': 'Acara',
  'packages': 'Paket',
  'vendors': 'Vendor',
  'schedules': 'Jadwal',
  'tasks': 'Checklist',
  'assignments': 'Penetapan vendor',
  'extras': 'Layanan tambahan',
};
const eventStates = ['Direncanakan', 'Dikonfirmasi', 'Selesai', 'Batal'];
const recordStates = ['Aktif', 'Nonaktif'];
const demoRoles = {
  'admin': 'Admin WO',
  'c1': 'Klien Alya & Raka',
  'c2': 'Klien Nadia & Dimas',
};

class Workspace extends StatefulWidget {
  const Workspace({super.key});
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  final _demo = DemoStore();
  final _cloud = CloudStore();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _search = TextEditingController();
  RecordData _db = {};
  String? _role;
  String? _eventId;
  String? _message;
  String _tab = 'Beranda';
  String _filter = 'Semua';
  DateTime? _filterDate;
  bool _online = false;
  bool _busy = false;
  bool get _admin => _role == 'admin';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _search.dispose();
    _cloud.dispose();
    super.dispose();
  }

  Future<void> _perform(Future<void> Function() call) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await call();
    } catch (e) {
      if (mounted) {
        setState(
          () => _message = e is StateError
              ? e.message
              : 'Operasi gagal. Periksa koneksi atau ruang penyimpanan, lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _start(String role, RecordData db, bool online) => setState(() {
    _role = role;
    _db = db;
    _online = online;
    _tab = 'Beranda';
    _eventId = null;
    _password.clear();
    _search.clear();
    _filter = 'Semua';
    _filterDate = null;
  });

  Future<RecordData> _demoLoad() async => _demo.load();

  Future<void> _signIn() => _perform(() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ||
        _password.text.isEmpty) {
      throw StateError('Masukkan email dan kata sandi yang valid.');
    }
    final db = await _cloud.login(email, _password.text);
    if (mounted) _start(_cloud.admin ? 'admin' : _cloud.client!, db, true);
  });

  void _logout() {
    _cloud.logout();
    _email.clear();
    _password.clear();
    _search.clear();
    setState(() {
      _role = null;
      _db = {};
      _eventId = null;
      _message = null;
    });
  }

  Future<void> _persist(RecordData next) => _perform(() async {
    if (!_admin) throw StateError('Perubahan hanya dapat dilakukan Admin WO.');
    if (_online) {
      await _cloud.save(next);
    } else {
      await _demo.save(next);
    }
    if (!mounted) return;
    setState(() => _db = next);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Data tersimpan.')));
    if (_online) {
      try {
        final current = await _cloud.load();
        if (mounted) setState(() => _db = current);
      } catch (_) {
        if (mounted) {
          setState(
            () => _message =
                'Data tersimpan. Muat ulang sebelum perubahan berikutnya.',
          );
        }
      }
    }
  });

  Future<void> _refresh() => _perform(() async {
    final db = _online ? await _cloud.load() : await _demoLoad();
    if (mounted) setState(() => _db = db);
  });

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Konfirmasi'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _edit(
    String module, {
    RecordData? old,
    RecordData? event,
  }) async {
    if (_busy || !_admin) return;
    final row = await showDialog<RecordData>(
      context: context,
      builder: (_) =>
          RecordForm(db: _db, module: module, old: old, event: event),
    );
    if (row == null || !mounted) return;
    if (module == 'schedules' && scheduleConflict(_db, row)) {
      if (!await _confirm(
        'Benturan jadwal',
        'Waktu bertumpuk dengan kegiatan pada acara yang sama. Tetap simpan tanpa mengubah jadwal lain?',
      )) {
        return;
      }
    }
    if (old != null &&
        (module == 'events' ||
            row['status'] == 'Nonaktif' && old['status'] != 'Nonaktif')) {
      final changes = row.keys
          .where((key) => key != 'id' && row[key] != old[key])
          .map((k) => '${old[k] ?? '—'} → ${row[k] ?? '—'}')
          .join('\n');
      if (!await _confirm(
        'Tinjau perubahan',
        changes.isEmpty ? 'Simpan data ini?' : changes,
      )) {
        return;
      }
    }
    final next = {..._db};
    saveRow(next, module, row);
    await _persist(next);
  }

  Future<RecordData?> _choose(String title, List<RecordData> options) =>
      showDialog<RecordData>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(title),
          children: [
            if (options.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Tidak ada pilihan aktif.'),
              ),
            ...options.map(
              (r) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, r),
                child: Text(label(r)),
              ),
            ),
          ],
        ),
      );

  Future<void> _package(RecordData event) async {
    final selected = await _choose(
      'Pilih paket aktif',
      rows(_db, 'packages').where((r) => r['status'] == 'Aktif').toList(),
    );
    if (selected == null ||
        !mounted ||
        !await _confirm(
          'Konfirmasi paket',
          '${label(selected)} · ${rupiah(selected['price'])}\nSimpan harga kesepakatan pada acara ini?',
        )) {
      return;
    }
    try {
      final next = {..._db};
      saveRow(next, 'events', selectPackage(_db, event, selected));
      await _persist(next);
    } on StateError catch (e) {
      if (mounted) setState(() => _message = e.message);
    }
  }

  Future<void> _assign(RecordData event, {RecordData? previous}) async {
    final selected = await _choose(
      'Pilih vendor aktif',
      rows(_db, 'vendors').where((r) => r['status'] == 'Aktif').toList(),
    );
    if (selected == null || !mounted) return;
    final row = await showDialog<RecordData>(
      context: context,
      builder: (_) => RecordForm(
        db: _db,
        module: 'assignments',
        event: event,
        defaults: {
          'vendor': selected['id'],
          'name': selected['name'],
          'category': selected['category'],
        },
      ),
    );
    if (row == null ||
        !mounted ||
        (previous != null &&
            !await _confirm(
              'Ganti vendor',
              'Penetapan lama dipertahankan sebagai riwayat.',
            ))) {
      return;
    }
    final next = {..._db};
    if (previous != null) {
      saveRow(next, 'assignments', {...previous, 'status': 'Diganti'});
    }
    saveRow(next, 'assignments', row);
    await _persist(next);
  }

  void _navigate(String tab) => setState(() {
    _tab = tab;
    _eventId = null;
    _search.clear();
    _filter = 'Semua';
    _filterDate = null;
    _message = null;
  });
  void _open(String id) => setState(() {
    _eventId = id;
    _message = null;
  });
  String get today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  Widget build(BuildContext context) {
    if (_role == null) return _loginPage();
    return PopScope(
      canPop: _eventId == null,
      onPopInvokedWithResult: (p, _) {
        if (!p && _eventId != null) setState(() => _eventId = null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('WOrganice'),
          leading: _eventId == null
              ? null
              : BackButton(onPressed: () => setState(() => _eventId = null)),
          actions: [
            IconButton(
              onPressed: _busy ? null : _refresh,
              icon: const Icon(Icons.refresh),
              tooltip: 'Muat ulang',
            ),
            IconButton(
              onPressed: _busy ? null : _logout,
              icon: const Icon(Icons.logout),
              tooltip: 'Keluar',
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 7,
                ),
                color: const Color(0xfff6e7eb),
                child: Text(
                  '${_online ? 'Firebase' : 'Demo offline'}  ·  ${_admin ? 'Admin WO' : 'Klien · baca saja'}',
                ),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (_admin && _eventId == null)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      for (final tab in [
                        'Beranda',
                        'clients',
                        'events',
                        'packages',
                        'vendors',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(titles[tab] ?? tab),
                            selected: _tab == tab,
                            onSelected: _busy ? null : (_) => _navigate(tab),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: _admin ? _adminBody() : _clientBody(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loginPage() => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              _hero(
                'WOrganice',
                'Ruang kerja untuk persiapan pernikahan',
                'Klien, acara, vendor, jadwal, dan biaya dalam satu tempat.',
              ),
              const SizedBox(height: 16),
              if (CloudStore.configured) ...[
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Kata sandi'),
                  onSubmitted: (_) => _signIn(),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _busy ? null : _signIn,
                  child: const Text('Masuk ke Firebase'),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _perform(() async {
                          if (!_email.text.contains('@')) {
                            throw StateError(
                              'Masukkan email akun terlebih dahulu.',
                            );
                          }
                          await _cloud.resetPassword(_email.text.trim());
                          if (mounted) {
                            setState(
                              () => _message =
                                  'Periksa kotak masuk untuk petunjuk reset.',
                            );
                          }
                        }),
                  child: const Text('Lupa kata sandi'),
                ),
              ],
              _heading('Coba dengan data contoh'),
              for (final entry in demoRoles.entries)
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _perform(() async {
                          final db = await _demoLoad();
                          if (mounted) _start(entry.key, db, false);
                        }),
                  child: Text(entry.value),
                ),
              if (_busy) const LinearProgressIndicator(),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_message!),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _hero(String eyebrow, String title, String subtitle) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: const Color(0xff4e2944),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: Color(0xffffd6a4),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            height: 1.12,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          subtitle,
          style: const TextStyle(color: Color(0xfff4dfeb), height: 1.4),
        ),
      ],
    ),
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 10),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
  Widget _tile(
    String title,
    String description, {
    VoidCallback? onTap,
    Widget? trailing,
  }) => Card(
    child: ListTile(
      title: Text(title),
      subtitle: Text(description),
      onTap: onTap,
      trailing:
          trailing ?? (onTap != null ? const Icon(Icons.chevron_right) : null),
    ),
  );
  Widget _empty(String text) =>
      _tile(text, 'Data akan tampil di sini saat tersedia.');
  List<RecordData> _sorted(List<RecordData> input) => [...input]
    ..sort(
      (a, b) =>
          '${a['date']} ${a['start']}'.compareTo('${b['date']} ${b['start']}'),
    );
  String _when(RecordData r) => '${r['date']}  ·  ${r['start']}–${r['end']}';
  List<Widget> _adminBody() {
    if (_eventId != null) {
      final event = recordById(_db, 'events', _eventId);
      return event == null
          ? [_empty('Acara tidak ditemukan')]
          : _eventDetail(event);
    }
    if (_tab == 'Beranda') {
      final all = _sorted(rows(_db, 'events'));
      final upcoming = all
          .where(
            (r) =>
                '${r['date']}'.compareTo(today) >= 0 &&
                !['Batal', 'Selesai'].contains(r['status']),
          )
          .toList();
      return [
        _hero(
          'Dashboard Admin',
          'Acara mendatang',
          '${upcoming.length} acara terjadwal  ·  ${rows(_db, 'clients').where((r) => r['status'] == 'Aktif').length} klien aktif',
        ),
        _heading('Ringkasan acara'),
        if (upcoming.isEmpty) _empty('Belum ada acara mendatang'),
        ...upcoming.map((r) => _eventTile(r)),
        if (!_online)
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    if (await _confirm(
                      'Reset data demo',
                      'Semua perubahan lokal demo diganti dengan data awal.',
                    )) {
                      await _persist(demoData());
                    }
                  },
            child: const Text('Pulihkan data contoh'),
          ),
      ];
    }
    final data = _tab == 'events' ? _sorted(rows(_db, _tab)) : rows(_db, _tab);
    final displayed = data.where((r) {
      final query = normalize(_search.text);
      final haystack = normalize(
        '${r['name']} ${r['location'] ?? ''} ${r['category'] ?? ''} ${r['email'] ?? ''} ${label(recordById(_db, 'clients', r['client']))}',
      );
      return haystack.contains(query) &&
          (_filter == 'Semua' || r['status'] == _filter) &&
          (_tab != 'events' ||
              _filterDate == null ||
              r['date'] == _filterDate!.toIso8601String().substring(0, 10));
    });
    return [
      _heading(titles[_tab]!),
      FilledButton.icon(
        onPressed: _busy ? null : () => _edit(_tab),
        icon: const Icon(Icons.add),
        label: Text('Tambah ${titles[_tab]!.toLowerCase()}'),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Cari data',
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 6,
        children: [
          for (final status in [
            'Semua',
            ...(_tab == 'events' ? eventStates : recordStates),
          ])
            ChoiceChip(
              label: Text(status),
              selected: _filter == status,
              onSelected: (_) => setState(() => _filter = status),
            ),
        ],
      ),
      if (_tab == 'events')
        TextButton.icon(
          onPressed: () async {
            if (_filterDate != null) {
              setState(() => _filterDate = null);
              return;
            }
            final d = await showDatePicker(
              context: context,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (mounted && d != null) setState(() => _filterDate = d);
          },
          icon: const Icon(Icons.calendar_today),
          label: Text(
            _filterDate == null ? 'Filter tanggal' : 'Hapus filter tanggal',
          ),
        ),
      const SizedBox(height: 10),
      if (displayed.isEmpty) _empty('Tidak ada data yang cocok'),
      for (final row in displayed)
        if (_tab == 'events')
          _eventTile(row)
        else
          _tile(
            label(row),
            _summary(_tab, row),
            onTap: _busy ? null : () => _edit(_tab, old: row),
          ),
    ];
  }

  Widget _eventTile(RecordData r) => _tile(
    label(r),
    '${_when(r)}\n${r['status']} · ${r['location']} · ${progress(_db, r['id']) == null ? 'Belum ada tugas' : '${progress(_db, r['id'])}%'}',
    onTap: () => _open(r['id']),
  );
  String _summary(String key, RecordData r) => switch (key) {
    'clients' => '${r['email']} · ${r['status']}',
    'packages' =>
      '${rupiah(r['price'])} · ${r['status']}\n${r['services'] ?? ''}',
    'vendors' => '${r['category']} · ${r['status']}',
    'schedules' => '${_when(r)} · ${r['location']}\n${r['status']}',
    'tasks' =>
      '${r['status']} · ${r['status'] == 'Selesai' ? 100 : r['progress']}%  ·  ${r['date']}${r['status'] != 'Selesai' && r['status'] != 'Batal' && '${r['date']}'.compareTo(today) < 0 ? ' · Lewat tenggat' : ''}',
    'assignments' =>
      '${r['category']} · ${r['status']} · ${rupiah(r['price'])}',
    'extras' => '${rupiah(r['price'])} · ${r['status']}',
    _ => '${r['status']}',
  };

  List<Widget> _eventDetail(RecordData event) {
    final id = event['id'] as String;
    final p = progress(_db, id);
    return [
      _hero(
        '${event['status']}',
        label(event),
        '${_when(event)}\n${event['location']}',
      ),
      if ('${event['notes'] ?? ''}'.isNotEmpty)
        _tile('Catatan acara', '${event['notes']}'),
      _tile('Klien', label(recordById(_db, 'clients', event['client']))),
      OutlinedButton(
        onPressed: _busy ? null : () => _edit('events', old: event),
        child: const Text('Ubah informasi acara'),
      ),
      _heading('Paket dan estimasi'),
      _tile(
        '${event['packageName'] ?? 'Belum memilih paket'}',
        'Harga kesepakatan ${rupiah(event['agreed'])}\n${event['included'] ?? ''}',
      ),
      _tile('Total estimasi', rupiah(estimate(_db, event))),
      OutlinedButton(
        onPressed: _busy ? null : () => _package(event),
        child: const Text('Pilih paket'),
      ),
      _section(event, 'extras'),
      _heading('Vendor acara'),
      for (final r in related(_db, 'assignments', id))
        _tile(
          label(r),
          _summary('assignments', r),
          trailing: r['status'] == 'Diganti'
              ? null
              : TextButton(
                  onPressed: _busy ? null : () => _assign(event, previous: r),
                  child: const Text('Ganti'),
                ),
        ),
      OutlinedButton(
        onPressed: _busy ? null : () => _assign(event),
        child: const Text('Tetapkan vendor'),
      ),
      _section(event, 'schedules'),
      _heading(p == null ? 'Progres belum tersedia' : 'Progres persiapan $p%'),
      if (p != null) LinearProgressIndicator(value: p / 100),
      _section(event, 'tasks'),
    ];
  }

  Widget _section(RecordData event, String key) {
    final data = related(_db, key, event['id']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(titles[key]!),
        if (data.isEmpty) _empty('Belum ada ${titles[key]!.toLowerCase()}'),
        for (final row
            in key == 'schedules' || key == 'tasks' ? _sorted(data) : data)
          _tile(
            label(row),
            _summary(key, row),
            onTap: _busy ? null : () => _edit(key, event: event, old: row),
          ),
        OutlinedButton(
          onPressed: _busy ? null : () => _edit(key, event: event),
          child: Text('Tambah ${titles[key]!.toLowerCase()}'),
        ),
      ],
    );
  }

  List<Widget> _clientBody() {
    final view = _online ? _db : projection(_db, _role!);
    final data = _sorted(rows(view, 'events'));
    final event = recordById(view, 'events', _eventId);
    if (event == null) {
      return [
        _hero(
          'Ruang klien',
          '${view['name'] ?? 'Acara saya'}',
          'Lihat persiapan dan informasi yang dibagikan oleh Wedding Organizer.',
        ),
        _heading('Acara saya'),
        if (data.isEmpty) _empty('Belum ada acara yang terhubung'),
        for (final r in data)
          _tile(
            label(r),
            '${_when(r)} · ${r['status']}',
            onTap: () => _open(r['id']),
          ),
      ];
    }
    return [
      _hero(
        '${event['status']}',
        label(event),
        '${_when(event)}\n${event['location']}',
      ),
      _heading('Paket dan estimasi'),
      _tile(
        '${event['packageName'] ?? 'Belum ada paket'}',
        '${event['included'] ?? ''}\nTotal ${rupiah(event['estimate'])}',
      ),
      for (final r in rows(event, 'extras'))
        _tile(label(r), rupiah(r['price'])),
      _heading('Vendor'),
      if (rows(event, 'vendors').isEmpty) _empty('Belum ada vendor'),
      for (final r in rows(event, 'vendors'))
        _tile(label(r), '${r['category']} · ${r['status']}'),
      _heading('Jadwal'),
      if (rows(event, 'schedules').isEmpty)
        _empty('Belum ada jadwal yang dibagikan'),
      for (final r in _sorted(rows(event, 'schedules')))
        _tile(label(r), _summary('schedules', r)),
      _heading(
        event['progress'] == null
            ? 'Progres belum tersedia'
            : 'Progres persiapan ${event['progress']}%',
      ),
      if (event['progress'] != null)
        LinearProgressIndicator(value: amount(event['progress']) / 100),
      _heading('Checklist'),
      if (rows(event, 'tasks').isEmpty)
        _empty('Belum ada checklist yang dibagikan'),
      for (final r in _sorted(rows(event, 'tasks')))
        _tile(label(r), _summary('tasks', r)),
    ];
  }
}

class RecordForm extends StatefulWidget {
  const RecordForm({
    super.key,
    required this.db,
    required this.module,
    this.old,
    this.event,
    this.defaults,
  });
  final RecordData db;
  final String module;
  final RecordData? old, event, defaults;
  @override
  State<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<RecordForm> {
  final _controllers = <String, TextEditingController>{};
  late final RecordData _data;
  String? _error;
  String get module => widget.module;
  @override
  void initState() {
    super.initState();
    _data = {
      'id': '${module[0]}${DateTime.now().microsecondsSinceEpoch}',
      if (widget.event != null) 'event': widget.event!['id'],
      'status': _states.first,
      if (module == 'schedules' || module == 'tasks') 'visible': true,
      if (module == 'tasks') 'progress': 0,
      if (module == 'assignments') 'price': 0,
      ...?widget.defaults,
      ...?widget.old,
    };
  }

  List<String> get _states => switch (module) {
    'events' || 'schedules' => eventStates,
    'tasks' => ['Belum mulai', 'Berjalan', 'Selesai', 'Batal'],
    'extras' => ['Disetujui', 'Diusulkan', 'Batal'],
    'assignments' => ['Ditetapkan', 'Dikonfirmasi'],
    _ => recordStates,
  };
  TextEditingController _control(String key) => _controllers.putIfAbsent(
    key,
    () => TextEditingController(text: '${_data[key] ?? ''}'),
  );
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String key, String title, {TextInputType? type}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: _control(key),
      keyboardType: type,
      decoration: InputDecoration(labelText: title),
    ),
  );
  Widget _date(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: _control('date'),
      readOnly: true,
      decoration: InputDecoration(
        labelText: title,
        suffixIcon: const Icon(Icons.calendar_month),
      ),
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: DateTime.tryParse(_control('date').text),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (date != null && mounted) {
          _control('date').text = date.toIso8601String().substring(0, 10);
        }
      },
    ),
  );
  Widget _time(String key, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: _control(key),
      readOnly: true,
      decoration: InputDecoration(
        labelText: title,
        suffixIcon: const Icon(Icons.schedule),
      ),
      onTap: () async {
        final values = _control(key).text.split(':');
        final time = await showTimePicker(
          context: context,
          initialTime: values.length == 2
              ? TimeOfDay(
                  hour: int.parse(values[0]),
                  minute: int.parse(values[1]),
                )
              : const TimeOfDay(hour: 9, minute: 0),
        );
        if (time != null && mounted) {
          _control(key).text =
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        }
      },
    ),
  );
  Widget _pick(
    String key,
    String title,
    List<DropdownMenuItem<String>> items,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: DropdownButtonFormField<String>(
      initialValue: items.any((item) => item.value == _data[key])
          ? _data[key] as String
          : null,
      isExpanded: true,
      items: items,
      decoration: InputDecoration(labelText: title),
      onChanged: (v) => setState(() => _data[key] = v),
    ),
  );
  void _submit() {
    for (final e in _controllers.entries) {
      _data[e.key] = e.value.text.trim();
    }
    if (module == 'tasks' && _data['status'] == 'Selesai') {
      _data['progress'] = 100;
    }
    final error = validate(
      widget.db,
      module,
      _data,
      creating: widget.old == null,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _data);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      '${widget.old == null ? 'Tambah' : 'Ubah'} ${titles[module]!.toLowerCase()}',
    ),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (module != 'assignments')
              _field('name', module == 'clients' ? 'Nama pasangan' : 'Nama')
            else
              Text('${_data['name']} · ${_data['category']}'),
            if (module == 'clients') ...[
              _field('email', 'Email', type: TextInputType.emailAddress),
              _field('contact', 'Nomor kontak', type: TextInputType.phone),
            ],
            if (module == 'events') ...[
              if (widget.old == null)
                _pick(
                  'client',
                  'Klien aktif',
                  rows(widget.db, 'clients')
                      .where((r) => r['status'] == 'Aktif')
                      .map(
                        (r) => DropdownMenuItem(
                          value: r['id'] as String,
                          child: Text(label(r)),
                        ),
                      )
                      .toList(),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Klien ${label(recordById(widget.db, 'clients', _data['client']))}',
                  ),
                ),
            ],
            if (module == 'events' || module == 'schedules') ...[
              _date('Tanggal'),
              _time('start', 'Jam mulai'),
            ],
            if (module == 'events' || module == 'schedules') ...[
              _time('end', 'Jam selesai'),
              _field('location', 'Lokasi'),
            ],
            if (module == 'tasks') ...[
              _date('Tenggat'),
              _field('progress', 'Progres (0–100)', type: TextInputType.number),
            ],
            if (module == 'vendors') ...[
              _field('category', 'Kategori'),
              _field('contact', 'Kontak', type: TextInputType.phone),
            ],
            if (['packages', 'extras', 'assignments'].contains(module))
              _field('price', 'Nominal rupiah', type: TextInputType.number),
            if (module == 'packages')
              _field('services', 'Layanan termasuk, pisahkan dengan koma'),
            if (module != 'clients' &&
                module != 'packages' &&
                module != 'schedules')
              _field(
                'notes',
                module == 'tasks' ? 'PIC atau keterangan' : 'Catatan',
              ),
            _pick(
              'status',
              'Status',
              _states
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
            ),
            if (module == 'tasks' || module == 'schedules')
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bagikan kepada klien'),
                value: _data['visible'] == true,
                onChanged: (v) => setState(() => _data['visible'] = v),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Simpan')),
    ],
  );
}
