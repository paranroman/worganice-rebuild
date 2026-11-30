import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'domain.dart';
import 'rose.dart';
import 'storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const WOrganice());
}

class WOrganice extends StatelessWidget {
  const WOrganice({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WOrganice',
    debugShowCheckedModeBanner: false,
    theme: roseTheme(),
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
  String _clientSection = 'Acara';
  String _eventSection = 'overview';
  bool _showFilters = false;
  String _filter = 'Semua';
  String? _category;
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
    _clientSection = 'Acara';
    _eventSection = 'overview';
    _showFilters = false;
    _eventId = null;
    _password.clear();
    _search.clear();
    _filter = 'Semua';
    _filterDate = null;
    _category = null;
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
    final row = await Navigator.of(context).push<RecordData>(
      MaterialPageRoute(
        builder: (_) => RecordForm(
          db: _db,
          module: module,
          old: old,
          event: event,
          onNavigate: _adminSelect,
        ),
      ),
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
    final row = await Navigator.of(context).push<RecordData>(
      MaterialPageRoute(
        builder: (_) => RecordForm(
          db: _db,
          module: 'assignments',
          event: event,
          onNavigate: _adminSelect,
          defaults: {
            'vendor': selected['id'],
            'name': selected['name'],
            'category': selected['category'],
          },
        ),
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
    _eventSection = 'overview';
    _search.clear();
    _filter = 'Semua';
    _filterDate = null;
    _category = null;
    _showFilters = false;
    _message = null;
  });

  void _open(String id, [String section = 'overview']) => setState(() {
    _eventId = id;
    _eventSection = section;
    _message = null;
  });

  void _clientPage(String page) => setState(() => _clientSection = page);
  String get today => DateTime.now().toIso8601String().substring(0, 10);

  int get _adminNav => switch (_tab) {
    'clients' || 'events' => 1,
    'packages' => 2,
    'vendors' => 3,
    'schedules' => 4,
    _ => _eventId == null ? 0 : 1,
  };

  void _adminSelect(int index) {
    _navigate(
      ['Beranda', 'clients', 'packages', 'vendors', 'schedules'][index],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_role == null) return _loginPage();
    final role = _admin ? 'RUANG ADMIN WO' : 'RUANG KLIEN · BACA SAJA';
    final back = _admin ? _eventId != null : _clientSection != 'Acara';
    void goBack() {
      if (_admin) {
        setState(() {
          if (_eventSection == 'overview') {
            _eventId = null;
          } else {
            _eventSection = 'overview';
          }
        });
      } else {
        _clientPage('Acara');
      }
    }

    return PopScope(
      canPop: !back,
      onPopInvokedWithResult: (p, _) {
        if (!p && back) goBack();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              RoseHeader(
                subtitle: role,
                onBack: back ? goBack : null,
                onRefresh: _busy ? null : _refresh,
                onLogout: _busy ? null : _logout,
              ),
              if (_busy) const LinearProgressIndicator(minHeight: 2),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: RoseInfo(_message!),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: ListView(
                      key: ValueKey(
                        '$_tab:$_eventId:$_eventSection:$_clientSection',
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                      children: _admin ? _adminBody() : _clientBody(),
                    ),
                  ),
                ),
              ),
              if (_admin)
                RoseNav(
                  labels: const [
                    'Beranda',
                    'Klien',
                    'Paket',
                    'Vendor',
                    'Jadwal',
                  ],
                  active: _adminNav,
                  onSelect: _adminSelect,
                )
              else
                RoseNav(
                  labels: const ['Acara', 'Paket', 'Persiapan', 'Vendor'],
                  active: _clientSection == 'Bantuan'
                      ? 0
                      : [
                          'Acara',
                          'Paket',
                          'Persiapan',
                          'Vendor',
                        ].indexOf(_clientSection),
                  onSelect: (i) =>
                      _clientPage(['Acara', 'Paket', 'Persiapan', 'Vendor'][i]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _enterDemo(String role) => _perform(() async {
    final db = await _demoLoad();
    if (mounted) _start(role, db, false);
  });

  Future<void> _chooseDemoClient() async {
    final result = await _choose('Pilih klien demo', [
      {'id': 'c1', 'name': demoRoles['c1']},
      {'id': 'c2', 'name': demoRoles['c2']},
    ]);
    if (mounted && result != null) await _enterDemo(result['id']);
  }

  Widget _loginPage() => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const RoseHeader(subtitle: 'WEDDING MANAGEMENT'),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                  children: [
                    const RoseTitle(
                      'Selamat datang',
                      subtitle: 'Hari istimewa, direncanakan dengan hati.',
                    ),
                    const RoseFlower(),
                    const Text('Email', style: roseLabel),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _email,
                      enabled: CloudStore.configured,
                      keyboardType: TextInputType.emailAddress,
                      style: roseBody.copyWith(color: roseInk),
                      decoration: const InputDecoration(
                        hintText: 'nama@email.com',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Kata sandi', style: roseLabel),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _password,
                      enabled: CloudStore.configured,
                      obscureText: true,
                      style: roseBody.copyWith(color: roseInk),
                      decoration: const InputDecoration(hintText: '••••••••••'),
                      onSubmitted: (_) => _signIn(),
                    ),
                    const SizedBox(height: 16),
                    RoseAction(
                      'Masuk sebagai Admin • demo',
                      primary: true,
                      onPressed: _busy ? null : () => _enterDemo('admin'),
                    ),
                    RoseAction(
                      'Masuk sebagai Klien • demo',
                      onPressed: _busy ? null : _chooseDemoClient,
                    ),
                    const Text(
                      'Akun diberikan oleh WO. Hubungi WO jika perlu bantuan.',
                      style: roseBody,
                    ),
                    const SizedBox(height: 16),
                    if (CloudStore.configured) ...[
                      RoseAction(
                        'Masuk ke Firebase',
                        onPressed: _busy ? null : _signIn,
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
                    ] else
                      RoseAction(
                        'Lihat contoh kondisi login',
                        onPressed: () => _confirm(
                          'Mode demo offline',
                          'Gunakan tombol Admin atau Klien untuk membuka data contoh. Masuk dengan email tersedia pada APK Firebase.',
                        ),
                      ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_message != null) RoseInfo(_message!),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _card(
    String title,
    String detail, {
    String? status,
    VoidCallback? onTap,
    Widget? more,
    String action = 'Lihat detail →',
  }) => RoseCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: roseSubheading),
        if (detail.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(detail, style: roseBody),
        ],
        if (status != null) ...[
          const SizedBox(height: 10),
          Text(
            status == 'Baca saja'
                ? status
                : '${status == 'Selesai' || status == 'Aktif' ? '✓' : '●'} $status',
            style: roseLabel.copyWith(
              color: status == 'Batal' || status == 'Nonaktif'
                  ? roseMuted
                  : roseSage,
            ),
          ),
        ],
        if (onTap != null) ...[
          const SizedBox(height: 8),
          Text(action, style: roseLabel.copyWith(color: rosePrimary)),
        ],
        if (more != null) ...[const SizedBox(height: 10), more],
      ],
    ),
  );

  Widget _empty(String title) =>
      _card(title, 'Data akan tampil di sini saat tersedia.');
  List<RecordData> _sorted(List<RecordData> input) => [...input]
    ..sort(
      (a, b) =>
          '${a['date']} ${a['start']}'.compareTo('${b['date']} ${b['start']}'),
    );
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  static const _fullMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  String _date(Object? value, {bool full = false}) {
    final parsed = DateTime.tryParse('$value');
    return parsed == null
        ? '—'
        : '${parsed.day} ${(full ? _fullMonths : _months)[parsed.month - 1]} ${parsed.year}';
  }

  String _countdown(Object? value) {
    final date = DateTime.tryParse('$value');
    if (date == null) return '';
    final days = date.difference(DateTime.parse(today)).inDays;
    return days > 0
        ? ' · $days hari lagi'
        : days == 0
        ? ' · Hari ini'
        : '';
  }

  String _hours(RecordData r) =>
      '${'${r['start']}'.replaceAll(':', '.')}–${'${r['end']}'.replaceAll(':', '.')} WIB';
  String _clientName(RecordData r) =>
      label(recordById(_db, 'clients', r['client']));
  String _eventStatus(RecordData r) =>
      r['status'] == 'Dikonfirmasi' ? 'Persiapan' : '${r['status']}';
  String _context(RecordData? r) => r == null
      ? 'Kelola data Wedding Organizer.'
      : '${_clientName(r)} · ${'${r['id']}'.toUpperCase()}';
  RecordData? get _firstEvent {
    final events = _sorted(rows(_db, 'events'));
    return events.isEmpty ? null : events.first;
  }

  Widget _progress(int? percent, int complete, int count) => RoseCard(
    tint: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          percent == null ? 'Persiapan' : 'Persiapan $percent%',
          style: roseSubheading.copyWith(fontSize: 22, color: rosePrimary),
        ),
        const SizedBox(height: 9),
        LinearProgressIndicator(
          value: (percent ?? 0) / 100,
          minHeight: 8,
          borderRadius: BorderRadius.circular(12),
          color: rosePrimary,
          backgroundColor: roseLine,
        ),
        const SizedBox(height: 8),
        Text(
          count == 0
              ? 'Belum ada tugas'
              : '$complete dari $count tugas selesai',
          style: roseBody,
        ),
      ],
    ),
  );

  Widget _eventProgress(RecordData r) {
    final tasks = related(
      _db,
      'tasks',
      r['id'],
    ).where((x) => x['status'] != 'Batal').toList();
    return _progress(
      progress(_db, r['id']),
      tasks.where((x) => x['status'] == 'Selesai').length,
      tasks.length,
    );
  }

  List<Widget> _adminBody() {
    final selected = recordById(_db, 'events', _eventId);
    if (selected != null) return _eventDetail(selected);
    if (_tab == 'Beranda') return _dashboard();
    if (_tab == 'schedules') {
      final first = _firstEvent;
      return first == null
          ? [const RoseTitle('Jadwal acara'), _empty('Belum ada acara')]
          : _schedulePage(first);
    }
    return _catalogue();
  }

  List<Widget> _dashboard() {
    final events = _sorted(rows(_db, 'events'));
    final active = events
        .where((r) => !['Batal', 'Selesai'].contains(r['status']))
        .toList();
    final upcoming = active
        .where((r) => '${r['date']}'.compareTo(today) >= 0)
        .toList();
    final month = active
        .where((r) => '${r['date']}'.startsWith(today.substring(0, 7)))
        .length;
    final urgent = rows(_db, 'tasks')
        .where(
          (t) =>
              !['Selesai', 'Batal'].contains(t['status']) &&
              '${t['date']}'.compareTo(today) <= 0,
        )
        .length;
    return [
      const RoseTitle(
        'Hari istimewa, tertata\nrapi.',
        subtitle: 'Selamat datang · Admin WO',
      ),
      RoseCard(
        tint: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Row(
            children: [
              for (final (value, label) in [
                (active.length, 'Acara aktif'),
                (month, 'Bulan ini'),
                (urgent, 'Mendesak'),
              ])
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$value'.padLeft(2, '0'),
                        style: roseHeading.copyWith(color: rosePrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(label, style: roseCaption),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      RoseAction(
        'Cari & filter acara',
        onPressed: () {
          _navigate('events');
          setState(() => _showFilters = true);
        },
      ),
      if (upcoming.isEmpty) _empty('Belum ada acara mendatang'),
      for (final r in upcoming) _eventCard(r),
      RoseAction(
        '+ Tambah acara',
        primary: true,
        onPressed: _busy ? null : () => _edit('events'),
      ),
      if (!_online)
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  if (await _confirm(
                    'Pulihkan data contoh',
                    'Semua perubahan lokal demo diganti dengan data awal.',
                  )) {
                    await _persist(demoData());
                  }
                },
          child: const Text('Pulihkan data contoh'),
        ),
    ];
  }

  Widget _eventCard(RecordData r) {
    final value = progress(_db, r['id']);
    return _card(
      _clientName(r),
      '${_date(r['date'])} · ${r['location']}\n${value == null ? 'Belum ada tugas' : 'Persiapan $value%'}',
      status: _eventStatus(r),
      onTap: () => _open(r['id']),
    );
  }

  List<Widget> _catalogue() {
    final title = switch (_tab) {
      'clients' || 'events' => 'Klien & acara',
      'packages' => 'Paket pernikahan',
      _ => 'Partner hari istimewa',
    };
    final records = _tab == 'events'
        ? _sorted(rows(_db, _tab))
        : rows(_db, _tab);
    final filterDay = _filterDate?.toIso8601String().substring(0, 10);
    final clientIdsOnDate = filterDay == null
        ? <Object?>{}
        : {
            for (final event in rows(_db, 'events'))
              if (event['date'] == filterDay) event['client'],
          };
    final data = records.where((r) {
      final text = normalize(
        '${r['name']} ${r['location'] ?? ''} ${r['category'] ?? ''} ${r['email'] ?? ''} ${r['contact'] ?? ''} ${_clientName(r)}',
      );
      return text.contains(normalize(_search.text)) &&
          (_filter == 'Semua' || r['status'] == _filter) &&
          (_tab != 'vendors' ||
              _category == null ||
              r['category'] == _category) &&
          (filterDay == null ||
              (_tab == 'events'
                  ? r['date'] == filterDay
                  : clientIdsOnDate.contains(r['id'])));
    });
    final searchLabel = _tab == 'vendors' ? 'Cari vendor' : 'Cari klien';
    return [
      RoseTitle(title, subtitle: _context(_firstEvent)),
      if (_tab != 'packages') ...[
        Text(searchLabel, style: roseLabel),
        const SizedBox(height: 8),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: _tab == 'vendors'
                ? 'Nama vendor'
                : 'Nama pasangan atau kontak',
          ),
        ),
        const SizedBox(height: 16),
        RoseAction(
          _tab == 'vendors'
              ? 'Filter kategori & status'
              : 'Filter tanggal & status',
          onPressed: () => setState(() => _showFilters = !_showFilters),
        ),
      ],
      if (_showFilters) ...[
        Wrap(
          spacing: 6,
          children: [
            for (final s in [
              'Semua',
              ...(_tab == 'events' ? eventStates : recordStates),
            ])
              ChoiceChip(
                label: Text(s),
                selected: _filter == s,
                onSelected: (_) => setState(() => _filter = s),
              ),
          ],
        ),
        if (_tab == 'vendors')
          Wrap(
            spacing: 6,
            children: [
              for (final category in {
                null,
                ...records.map((r) => r['category'] as String?),
              })
                ChoiceChip(
                  label: Text(category ?? 'Semua kategori'),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
        if (_tab == 'events' || _tab == 'clients')
          TextButton(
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
            child: Text(
              _filterDate == null ? 'Pilih tanggal' : 'Hapus filter tanggal',
            ),
          ),
        if (_tab == 'clients')
          TextButton(
            onPressed: () => _navigate('events'),
            child: const Text('Lihat daftar acara'),
          ),
        const SizedBox(height: 12),
      ],
      if (data.isEmpty) _empty('Tidak ada data yang cocok'),
      for (final r in data)
        if (_tab == 'events')
          _eventCard(r)
        else
          _card(
            label(r),
            switch (_tab) {
              'packages' => '${rupiah(r['price'])}\n${r['services'] ?? ''}',
              'vendors' => '${r['category']}\n${r['contact']}',
              _ => '${r['email']}\n${_clientEventDate(r['id'])}',
            },
            status: '${r['status']}',
            onTap: _busy ? null : () => _edit(_tab, old: r),
          ),
      RoseAction(
        '+ Tambah ${titles[_tab]!.toLowerCase()}',
        primary: true,
        onPressed: _busy ? null : () => _edit(_tab),
      ),
      if (_tab == 'clients')
        RoseAction('Lihat daftar acara', onPressed: () => _navigate('events')),
      if (_tab == 'events')
        RoseAction('Lihat daftar klien', onPressed: () => _navigate('clients')),
    ];
  }

  String _clientEventDate(String id) {
    final list = _sorted(
      rows(_db, 'events').where((r) => r['client'] == id).toList(),
    );
    return list.isEmpty ? 'Belum ada acara' : _date(list.first['date']);
  }

  List<Widget> _eventDetail(RecordData e) {
    final id = e['id'] as String;
    return switch (_eventSection) {
      'estimate' => [
        RoseTitle('Paket & estimasi', subtitle: _context(e)),
        const RoseInfo('Estimasi biaya, bukan pembayaran.'),
        _card(
          '${e['packageName'] ?? 'Belum memilih paket'}',
          'Harga disepakati ${rupiah(e['agreed'])}\n${e['included'] ?? ''}',
        ),
        for (final x in related(_db, 'extras', id))
          _card(
            label(x),
            rupiah(x['price']),
            status: '${x['status']}',
            onTap: () => _edit('extras', old: x, event: e),
          ),
        _card('Total estimasi', rupiah(estimate(_db, e))),
        RoseAction(
          '+ Tambah layanan',
          primary: true,
          onPressed: _busy ? null : () => _edit('extras', event: e),
        ),
        RoseAction('Ubah paket', onPressed: _busy ? null : () => _package(e)),
      ],
      'vendors' => [
        RoseTitle('Vendor acara', subtitle: _context(e)),
        for (final r in related(_db, 'assignments', id))
          _card(
            label(r),
            '${r['category']}\n${rupiah(r['price'])}',
            status: '${r['status']}',
            more: r['status'] == 'Diganti'
                ? null
                : TextButton(
                    onPressed: _busy ? null : () => _assign(e, previous: r),
                    child: const Text('Ganti vendor'),
                  ),
          ),
        RoseAction(
          '+ Tetapkan vendor',
          primary: true,
          onPressed: _busy ? null : () => _assign(e),
        ),
      ],
      'schedules' => _schedulePage(e),
      'tasks' => [
        RoseTitle('Checklist persiapan', subtitle: _context(e)),
        _eventProgress(e),
        for (final r in _sorted(related(_db, 'tasks', id)))
          _card(
            label(r),
            '${r['notes'] ?? ''} · ${_date(r['date'])}\nProgres ${r['status'] == 'Selesai' ? 100 : r['progress']}%',
            status: '${r['status']}',
            onTap: () => _edit('tasks', event: e, old: r),
          ),
        RoseAction(
          '+ Tambah tugas',
          primary: true,
          onPressed: _busy ? null : () => _edit('tasks', event: e),
        ),
      ],
      _ => [
        RoseTitle(
          _clientName(e),
          subtitle: '${_date(e['date'])} · ${_hours(e)}',
        ),
        _card(
          '${e['location']}',
          '${e['notes'] ?? ''}',
          status: _eventStatus(e),
        ),
        _eventProgress(e),
        _card(
          '${e['packageName'] ?? 'Paket pernikahan'}',
          'Estimasi ${rupiah(estimate(_db, e))}',
          onTap: () => _open(id, 'estimate'),
          action: 'Lihat rincian →',
        ),
        _card(
          'Vendor acara',
          '${related(_db, 'assignments', id).where((r) => r['status'] != 'Diganti').length} partner terhubung',
          onTap: () => _open(id, 'vendors'),
        ),
        _card(
          'Jadwal acara',
          '${related(_db, 'schedules', id).length} kegiatan',
          onTap: () => _open(id, 'schedules'),
        ),
        _card(
          'Checklist persiapan',
          'Lihat dan perbarui tugas persiapan.',
          onTap: () => _open(id, 'tasks'),
        ),
        RoseAction(
          'Ubah informasi acara',
          onPressed: _busy ? null : () => _edit('events', old: e),
        ),
      ],
    };
  }

  List<Widget> _schedulePage(RecordData e) => [
    RoseTitle('Jadwal acara', subtitle: _context(e)),
    RoseAction('Lihat checklist', onPressed: () => _open(e['id'], 'tasks')),
    for (final r in _sorted(related(_db, 'schedules', e['id'])))
      _card(
        label(r),
        '${_date(r['date'])} · ${_hours(r)}\n${r['location']}',
        status: '${r['status']}',
        onTap: () => _edit('schedules', old: r, event: e),
      ),
    if (related(_db, 'schedules', e['id']).isEmpty) _empty('Belum ada jadwal'),
    RoseAction(
      '+ Tambah kegiatan',
      primary: true,
      onPressed: _busy ? null : () => _edit('schedules', event: e),
    ),
    RoseAction(
      'Pilih acara lain',
      onPressed: () async {
        final selected = await _choose(
          'Pilih acara',
          _sorted(rows(_db, 'events')),
        );
        if (mounted && selected != null) _open(selected['id'], 'schedules');
      },
    ),
  ];

  List<Widget> _clientBody() {
    final view = _online ? _db : projection(_db, _role!);
    final choices = _sorted(rows(view, 'events'));
    final event =
        recordById(view, 'events', _eventId) ??
        (choices.isEmpty ? null : choices.first);
    final name = '${view['name'] ?? 'Acara saya'}';
    if (_clientSection == 'Bantuan') {
      return [
        const RoseTitle(
          'Hubungi Wedding Organizer',
          subtitle: 'Bantuan untuk acara kalian',
        ),
        _card(
          'WOrganice Studio',
          'Sampaikan pertanyaan melalui kanal WO yang diberikan saat pendaftaran.',
        ),
        RoseAction('Kembali ke acara', onPressed: () => _clientPage('Acara')),
      ];
    }
    if (event == null) {
      return [
        const RoseTitle('Acara belum terhubung'),
        const RoseFlower(),
        _empty('Wedding Organizer akan menautkan acara ke akun'),
        RoseAction('Hubungi WO', onPressed: () => _clientPage('Bantuan')),
      ];
    }
    final context = '$name · ${'${event['id']}'.toUpperCase()}';
    final tasks = rows(
      event,
      'tasks',
    ).where((r) => r['status'] != 'Batal').toList();
    final bar = _progress(
      event['progress'] as int?,
      amount(
        event['taskComplete'] ??
            tasks.where((r) => r['status'] == 'Selesai').length,
      ),
      amount(event['taskCount'] ?? tasks.length),
    );
    final help = RoseAction(
      'Hubungi WO',
      onPressed: () => _clientPage('Bantuan'),
    );
    return switch (_clientSection) {
      'Paket' => [
        RoseTitle('Paket pilihan kalian', subtitle: context),
        const RoseInfo('Baca saja · Estimasi, bukan pembayaran.'),
        _card(
          '${event['packageName'] ?? 'Belum ada paket'}',
          '${'${event['included'] ?? ''}'.replaceAll(', ', '\n')}\nHarga disepakati ${rupiah(event['agreed'])}',
        ),
        _card(
          'Layanan tambahan',
          rows(event, 'extras').isEmpty
              ? 'Belum ada tambahan'
              : rows(
                  event,
                  'extras',
                ).map((r) => '${label(r)} ${rupiah(r['price'])}').join('\n'),
        ),
        _card('Total estimasi', rupiah(event['estimate'])),
        const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: Text('Hubungi WO untuk membahas perubahan.', style: roseBody),
        ),
        help,
      ],
      'Persiapan' => [
        RoseTitle('Persiapan hari bahagia', subtitle: context),
        const RoseInfo('Baca saja · Diperbarui oleh Wedding Organizer.'),
        bar,
        _card(
          'Jadwal terdekat',
          rows(event, 'schedules').isEmpty
              ? 'Belum ada jadwal yang dibagikan'
              : _sorted(rows(event, 'schedules'))
                    .map(
                      (r) =>
                          '${_date(r['date'])} · ${_hours(r)}\n${label(r)} · ${r['location']}',
                    )
                    .join('\n\n'),
        ),
        for (final r in _sorted(rows(event, 'tasks')))
          _card(
            label(r),
            'Tenggat ${_date(r['date'])} · Progres ${r['status'] == 'Selesai' ? 100 : r['progress']}%',
            status: '${r['status']}',
          ),
      ],
      'Vendor' => [
        RoseTitle('Partner hari kalian', subtitle: context),
        for (final r in rows(event, 'vendors'))
          _card(label(r), '${r['category']}', status: '${r['status']}'),
        if (rows(event, 'vendors').isEmpty) _empty('Belum ada vendor'),
        help,
      ],
      _ => [
        RoseTitle('Menuju hari bahagia', subtitle: 'Selamat datang, $name'),
        const RoseFlower(),
        _card(
          name,
          '${_date(event['date'], full: true)}${_countdown(event['date'])}\n${event['location']}\n${_hours(event)}',
          status: 'Baca saja',
        ),
        bar,
        RoseAction(
          'Lihat paket & estimasi',
          onPressed: () => _clientPage('Paket'),
        ),
        RoseAction(
          'Lihat partner acara',
          onPressed: () => _clientPage('Vendor'),
        ),
        RoseAction(
          'Lihat persiapan',
          onPressed: () => _clientPage('Persiapan'),
        ),
        if (choices.length > 1)
          RoseAction(
            'Pilih acara lain',
            onPressed: () async {
              final choice = await _choose('Acara saya', choices);
              if (mounted && choice != null) _open(choice['id']);
            },
          ),
        help,
      ],
    };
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
    required this.onNavigate,
  });
  final RecordData db;
  final String module;
  final RecordData? old, event, defaults;
  final ValueChanged<int> onNavigate;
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
    if (module == 'clients') {
      final parts = '${_data['name'] ?? ''}'.split(' & ');
      _data['first'] ??= parts.first;
      _data['second'] ??= parts.length > 1 ? parts.sublist(1).join(' & ') : '';
    }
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
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: roseLabel),
        const SizedBox(height: 8),
        TextField(
          controller: _control(key),
          keyboardType: type,
          style: roseBody.copyWith(color: roseInk),
          decoration: InputDecoration(hintText: title.replaceAll(' *', '')),
        ),
      ],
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
    if (module == 'clients') {
      if ('${_data['first']}'.isEmpty || '${_data['second']}'.isEmpty) {
        setState(() => _error = 'Isi kedua nama pasangan.');
        return;
      }
      _data['name'] = '${_data['first']} & ${_data['second']}';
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
  Widget build(BuildContext context) {
    final title = switch (module) {
      'clients' => 'Profil pasangan',
      'events' => 'Detail acara pernikahan',
      'packages' => 'Rincian paket',
      'vendors' => 'Profil vendor',
      'schedules' => 'Atur kegiatan',
      'tasks' => 'Rincian tugas',
      'assignments' => 'Tetapkan vendor',
      _ => 'Tambah layanan',
    };
    final tab = switch (module) {
      'packages' || 'extras' => 2,
      'vendors' || 'assignments' => 3,
      'schedules' || 'tasks' => 4,
      _ => 1,
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            RoseHeader(
              subtitle: 'RUANG ADMIN WO',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                    children: [
                      RoseTitle(
                        title,
                        subtitle: module == 'clients'
                            ? 'Kolom * wajib diisi'
                            : widget.event?['name'] as String?,
                      ),
                      if (module == 'clients') ...[
                        _field('first', 'Nama pasangan 1 *'),
                        _field('second', 'Nama pasangan 2 *'),
                      ] else if (module != 'assignments')
                        _field('name', switch (module) {
                          'schedules' => 'Judul *',
                          'tasks' => 'Nama tugas *',
                          'extras' => 'Layanan *',
                          'vendors' => 'Nama vendor *',
                          'packages' => 'Nama paket *',
                          _ => 'Nama acara *',
                        })
                      else
                        RoseInfo('${_data['name']} · ${_data['category']}'),
                      if (module == 'clients') ...[
                        _field(
                          'email',
                          'Email kontak *',
                          type: TextInputType.emailAddress,
                        ),
                        _field(
                          'contact',
                          'Nomor telepon *',
                          type: TextInputType.phone,
                        ),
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
                        _field(
                          'progress',
                          'Progres (0–100)',
                          type: TextInputType.number,
                        ),
                      ],
                      if (module == 'vendors') ...[
                        _field('category', 'Kategori'),
                        _field('contact', 'Kontak', type: TextInputType.phone),
                      ],
                      if ([
                        'packages',
                        'extras',
                        'assignments',
                      ].contains(module))
                        _field(
                          'price',
                          'Nominal rupiah',
                          type: TextInputType.number,
                        ),
                      if (module == 'packages')
                        _field(
                          'services',
                          'Layanan termasuk, pisahkan dengan koma',
                        ),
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
                            .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)),
                            )
                            .toList(),
                      ),
                      if (module == 'tasks' || module == 'schedules')
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Bagikan kepada klien'),
                          value: _data['visible'] == true,
                          onChanged: (v) =>
                              setState(() => _data['visible'] = v),
                        ),
                      if (_error != null) RoseInfo(_error!),
                      RoseAction(
                        switch (module) {
                          'clients' => 'Simpan profil',
                          'events' => 'Simpan acara',
                          'packages' => 'Simpan paket',
                          'vendors' => 'Simpan vendor',
                          'schedules' => 'Simpan kegiatan',
                          'tasks' => 'Simpan tugas',
                          'assignments' => 'Tetapkan vendor',
                          _ => 'Simpan layanan',
                        },
                        primary: true,
                        onPressed: _submit,
                      ),
                      RoseAction(
                        'Batal',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            RoseNav(
              labels: const ['Beranda', 'Klien', 'Paket', 'Vendor', 'Jadwal'],
              active: tab,
              onSelect: (index) {
                Navigator.pop(context);
                widget.onNavigate(index);
              },
            ),
          ],
        ),
      ),
    );
  }
}
