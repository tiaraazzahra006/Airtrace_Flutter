import 'dart:async';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const seedNodes = [
  {
    'code': 'ATR-BJB-001',
    'name': 'Banjarbaru Tengah',
    'area': 'Permukiman',
    'lat': -3.4420,
    'lng': 114.8310,
    'pm25': 18.0,
    'pm10': 30.0,
    'co': 0.7,
    'no2': 12.0,
    'so2': 5.0,
    'o3': 24.0,
    'temp': 31.0,
    'humidity': 75.0
  },
  {
    'code': 'ATR-BJM-002',
    'name': 'Banjarmasin Kota',
    'area': 'Transportasi',
    'lat': -3.3186,
    'lng': 114.5944,
    'pm25': 42.0,
    'pm10': 65.0,
    'co': 1.4,
    'no2': 28.0,
    'so2': 8.0,
    'o3': 31.0,
    'temp': 33.0,
    'humidity': 78.0
  },
  {
    'code': 'ATR-MTP-003',
    'name': 'Martapura',
    'area': 'Permukiman',
    'lat': -3.4100,
    'lng': 114.8460,
    'pm25': 12.0,
    'pm10': 22.0,
    'co': 0.4,
    'no2': 9.0,
    'so2': 3.0,
    'o3': 19.0,
    'temp': 29.0,
    'humidity': 72.0
  },
  {
    'code': 'ATR-LA-004',
    'name': 'Liang Anggang',
    'area': 'Industri / transportasi',
    'lat': -3.4450,
    'lng': 114.6900,
    'pm25': 55.0,
    'pm10': 80.0,
    'co': 1.8,
    'no2': 35.0,
    'so2': 11.0,
    'o3': 37.0,
    'temp': 34.0,
    'humidity': 80.0
  },
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AirtraceDb.instance.database;
  runApp(const AirtraceApp());
}

class AirtraceApp extends StatelessWidget {
  const AirtraceApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AIRTRACE',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xFF087E8B)),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF5F8FA)),
        home: const HomeShell(),
      );
}

class AirtraceDb {
  AirtraceDb._();
  static final instance = AirtraceDb._();
  Database? _db;
  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(p.join(dir, 'airtrace.db'), version: 2,
        onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await db.execute(
            "ALTER TABLE readings ADD COLUMN validation_status TEXT DEFAULT 'Belum tervalidasi'");
      }
    }, onCreate: (db, version) async {
      await db.execute(
          '''CREATE TABLE nodes(id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT UNIQUE, name TEXT, area TEXT, lat REAL, lng REAL, status TEXT, battery REAL, firmware TEXT, last_maintenance TEXT)''');
      await db.execute(
          '''CREATE TABLE readings(id INTEGER PRIMARY KEY AUTOINCREMENT, node_id INTEGER, measured_at TEXT, pm25 REAL, pm10 REAL, co REAL, no2 REAL, so2 REAL, o3 REAL, temperature REAL, humidity REAL, aqi INTEGER, quality_status TEXT, validation_status TEXT DEFAULT 'Belum tervalidasi', anomaly TEXT, source TEXT DEFAULT 'SIMULASI')''');
      await db.execute(
          '''CREATE TABLE notifications(id INTEGER PRIMARY KEY AUTOINCREMENT, node_id INTEGER, title TEXT, message TEXT, created_at TEXT, is_read INTEGER DEFAULT 0)''');
      await db.execute(
          '''CREATE TABLE reports(id INTEGER PRIMARY KEY AUTOINCREMENT, report_type TEXT, location TEXT, description TEXT, created_at TEXT, status TEXT DEFAULT 'Menunggu')''');
      await db.execute(
          '''CREATE TABLE maintenance(id INTEGER PRIMARY KEY AUTOINCREMENT, node_id INTEGER, note TEXT, maintenance_date TEXT)''');
      for (final n in seedNodes) {
        final id = await db.insert('nodes', {
          'code': n['code'],
          'name': n['name'],
          'area': n['area'],
          'lat': n['lat'],
          'lng': n['lng'],
          'status': 'Online',
          'battery': 92.0,
          'firmware': 'v1.0.0',
          'last_maintenance': '2026-12-15'
        });
        final now = DateTime.now();
        for (int i = 23; i >= 0; i--) {
          final r = Random(id * 100 + i);
          final pm = (n['pm25'] as double) + (r.nextDouble() * 12 - 6);
          await db.insert(
              'readings',
              _readingMap(id, now.subtract(Duration(hours: i)), pm,
                  (n['pm10'] as double) + (r.nextDouble() * 14 - 7), n));
        }
      }
    });
    return _db!;
  }

  static Map<String, Object?> _readingMap(
      int id, DateTime time, double pm25, double pm10, Map n) {
    final aqi = (pm25 * 2.0).round().clamp(0, 500).toInt();
    final quality = aqi <= 50
        ? 'Baik'
        : aqi <= 100
            ? 'Sedang'
            : aqi <= 150
                ? 'Tidak Sehat untuk Kelompok Sensitif'
                : 'Tidak Sehat';
    final anomaly =
        pm25 < 0 || pm25 > 500 ? 'Nilai di luar rentang simulasi' : '';
    return {
      'node_id': id,
      'measured_at': time.toIso8601String(),
      'pm25': pm25,
      'pm10': pm10,
      'co': n['co'],
      'no2': n['no2'],
      'so2': n['so2'],
      'o3': n['o3'],
      'temperature': n['temp'],
      'humidity': n['humidity'],
      'aqi': aqi,
      'quality_status': quality,
      'validation_status': 'Belum tervalidasi',
      'anomaly': anomaly,
      'source': 'SIMULASI'
    };
  }

  Future<List<Map<String, Object?>>> nodes() async => (await database).rawQuery(
      'SELECT n.*, (SELECT aqi FROM readings r WHERE r.node_id=n.id ORDER BY r.id DESC LIMIT 1) aqi, (SELECT pm25 FROM readings r WHERE r.node_id=n.id ORDER BY r.id DESC LIMIT 1) pm25, (SELECT validation_status FROM readings r WHERE r.node_id=n.id ORDER BY r.id DESC LIMIT 1) validation_status FROM nodes n ORDER BY name');
  Future<List<Map<String, Object?>>> readings(int nodeId,
          {int limit = 24}) async =>
      (await database).query('readings',
          where: 'node_id=?',
          whereArgs: [nodeId],
          orderBy: 'id DESC',
          limit: limit);
  Future<Map<String, Object?>?> latest(int nodeId) async {
    final x = await readings(nodeId, limit: 1);
    return x.isEmpty ? null : x.first;
  }

  Future<List<Map<String, Object?>>> notifications() async =>
      (await database).query('notifications', orderBy: 'id DESC');
  Future<List<Map<String, Object?>>> reports() async =>
      (await database).query('reports', orderBy: 'id DESC');
  Future<void> addReport(String type, String location, String desc) async =>
      (await database).insert('reports', {
        'report_type': type,
        'location': location,
        'description': desc,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'Menunggu'
      });
  Future<void> markRead(int id) async => (await database)
      .update('notifications', {'is_read': 1}, where: 'id=?', whereArgs: [id]);
  Future<void> validateReading(int id, String status) async =>
      (await database).update('readings', {'validation_status': status},
          where: 'id=?', whereArgs: [id]);
  Future<void> addMaintenance(int nodeId, String note) async {
    final d = await database;
    await d.insert('maintenance', {
      'node_id': nodeId,
      'note': note,
      'maintenance_date': DateTime.now().toIso8601String()
    });
    await d.update('nodes',
        {'last_maintenance': DateTime.now().toIso8601String().substring(0, 10)},
        where: 'id=?', whereArgs: [nodeId]);
  }

  Future<void> simulate() async {
    final d = await database;
    final ns = await nodes();
    for (final n in ns) {
      final prev = (await latest(n['id'] as int))!;
      final rand = Random();
      final pm = ((prev['pm25'] as num).toDouble() + rand.nextDouble() * 10 - 5)
          .clamp(3, 160)
          .toDouble();
      final pm10 =
          ((prev['pm10'] as num).toDouble() + rand.nextDouble() * 14 - 7)
              .clamp(5, 250)
              .toDouble();
      final map = _readingMap(n['id'] as int, DateTime.now(), pm, pm10, {
        'co': prev['co'],
        'no2': prev['no2'],
        'so2': prev['so2'],
        'o3': prev['o3'],
        'temp': prev['temperature'],
        'humidity': prev['humidity']
      });
      final id = await d.insert('readings', map);
      if ((map['aqi'] as int) > 100) {
        await d.insert('notifications', {
          'node_id': n['id'],
          'title': 'Kualitas udara perlu diperhatikan',
          'message':
              '${n['name']}: AQI simulasi ${map['aqi']}. Periksa kondisi dan sumber informasi resmi.',
          'created_at': DateTime.now().toIso8601String()
        });
      }
      // Keep local demo database bounded.
      await d.rawDelete(
          'DELETE FROM readings WHERE node_id=? AND id NOT IN (SELECT id FROM readings WHERE node_id=? ORDER BY id DESC LIMIT 168)',
          [n['id'], n['id']]);
    }
  }
}

String fmtTime(Object? value) {
  if (value == null) return '-';
  final d = DateTime.tryParse(value.toString())?.toLocal();
  if (d == null) return value.toString();
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

Color aqiColor(int aqi) => aqi <= 50
    ? Colors.green
    : aqi <= 100
        ? Colors.orange
        : aqi <= 150
            ? Colors.deepOrange
            : Colors.red;
String aqiLabel(int aqi) => aqi <= 50
    ? 'Baik'
    : aqi <= 100
        ? 'Sedang'
        : aqi <= 150
            ? 'Tidak Sehat untuk Kelompok Sensitif'
            : 'Tidak Sehat';

Color validationColor(String? status) => status == 'Terkalibrasi (simulasi)'
    ? Colors.green
    : status == 'Lolos pemeriksaan dasar'
        ? Colors.blue
        : Colors.amber.shade800;
Widget validationBadge(String? status) {
  final value = status ?? 'Belum tervalidasi';
  return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
          color: validationColor(value).withOpacity(.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: validationColor(value).withOpacity(.45))),
      child: Text(value,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: validationColor(value))));
}

enum AppRole { public, technician }

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  Timer? timer;
  AppRole role = AppRole.public;
  List<String> get titles => role == AppRole.public
      ? ['Beranda', 'Peta Pemantauan', 'Riwayat', 'Notifikasi', 'Lainnya']
      : ['Peta Pemantauan', 'Riwayat', 'Lainnya'];
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 20), (_) {
      AirtraceDb.instance.simulate().then((_) {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void changeRole(AppRole r) {
    setState(() {
      role = r;
      index = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPublic = role == AppRole.public;
    final pages = isPublic
        ? <Widget>[
            DashboardPage(onOpenMap: () => setState(() => index = 1)),
            const MapPage(),
            const HistoryPage(),
            const NotificationsPage(),
            MorePage(role: role, onRoleChanged: changeRole)
          ]
        : <Widget>[
            const MapPage(),
            const HistoryPage(),
            MorePage(role: role, onRoleChanged: changeRole)
          ];
    final destinations = isPublic
        ? const [
            NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Beranda'),
            NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map),
                label: 'Peta'),
            NavigationDestination(
                icon: Icon(Icons.show_chart), label: 'Riwayat'),
            NavigationDestination(
                icon: Icon(Icons.notifications_outlined), label: 'Notifikasi'),
            NavigationDestination(
                icon: Icon(Icons.more_horiz), label: 'Lainnya')
          ]
        : const [
            NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map),
                label: 'Peta'),
            NavigationDestination(
                icon: Icon(Icons.show_chart), label: 'Riwayat'),
            NavigationDestination(
                icon: Icon(Icons.more_horiz), label: 'Lainnya')
          ];
    return Scaffold(
        appBar: AppBar(
            title: Text(titles[index],
                style: const TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                      child: Chip(
                          label:
                              Text(isPublic ? 'MODE PUBLIK' : 'MODE TEKNISI'),
                          avatar: Icon(
                              isPublic ? Icons.public : Icons.engineering,
                              size: 17)))),
              IconButton(
                  tooltip: 'Simulasikan pembacaan baru',
                  onPressed: () async {
                    await AirtraceDb.instance.simulate();
                    if (mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Data simulasi baru disimpan.')));
                    }
                  },
                  icon: const Icon(Icons.sync))
            ]),
        body: pages[index],
        bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (v) => setState(() => index = v),
            destinations: destinations));
  }
}

class DashboardPage extends StatefulWidget {
  final VoidCallback onOpenMap;
  const DashboardPage({super.key, required this.onOpenMap});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<Map<String, Object?>> data = [];
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    data = await AirtraceDb.instance.nodes();
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final avg = data.isEmpty
        ? 0
        : (data
                    .map((e) => (e['aqi'] as num?)?.toInt() ?? 0)
                    .reduce((a, b) => a + b) /
                data.length)
            .round();
    return RefreshIndicator(
        onRefresh: load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: const Color(0xFF087E8B),
                  borderRadius: BorderRadius.circular(20)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('AIRTRACE',
                        style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2)),
                    const SizedBox(height: 8),
                    const Text('Pantau udara di sekitar Anda',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 18),
                    Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('$avg',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold)),
                            Text('Rata-rata AQI simulasi • ${aqiLabel(avg)}',
                                style: const TextStyle(color: Colors.white))
                          ])),
                      const Icon(Icons.air, size: 58, color: Colors.white70)
                    ]),
                    const SizedBox(height: 8),
                    const Text('Data demonstrasi, bukan pengukuran aktual.',
                        style: TextStyle(color: Colors.white70, fontSize: 11))
                  ])),
          const SizedBox(height: 16),
          Row(children: [
            _stat('Node terdaftar', '${data.length}', Icons.sensors),
            const SizedBox(width: 10),
            _stat(
                'Node online',
                '${data.where((e) => e['status'] == 'Online').length}',
                Icons.wifi),
            const SizedBox(width: 10),
            _stat('Update', '20 detik', Icons.update)
          ]),
          const SizedBox(height: 20),
          SectionTitle('Pemantauan node',
              action: 'Lihat peta', onTap: widget.onOpenMap),
          ...data.map((n) => NodeTile(
              node: n,
              onTap: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => NodeDetailPage(node: n)));
                load();
              })),
          const SizedBox(height: 12),
          const InfoBanner(
              text:
                  'Nilai AQI pada prototipe ini dihitung secara sederhana dari PM2.5 untuk kebutuhan demonstrasi. Nilai ini bukan AQI resmi dan tidak menggantikan informasi instansi berwenang.')
        ]));
  }

  Widget _stat(String label, String value, IconData icon) => Expanded(
      child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: const Color(0xFF087E8B)),
            const SizedBox(height: 8),
            Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.black54))
          ])));
}

class NodeTile extends StatelessWidget {
  final Map<String, Object?> node;
  final VoidCallback onTap;
  const NodeTile({super.key, required this.node, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final a = (node['aqi'] as num?)?.toInt() ?? 0;
    return Card(
        color: Colors.white,
        elevation: 0,
        child: ListTile(
            onTap: onTap,
            leading: CircleAvatar(
                backgroundColor: aqiColor(a).withOpacity(.12),
                child: Icon(Icons.sensors, color: aqiColor(a))),
            title: Text(node['name'].toString(),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${node['code']} • ${node['area']}'),
              validationBadge(node['validation_status']?.toString())
            ]),
            trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('AQI $a',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: aqiColor(a))),
                  Text(aqiLabel(a), style: const TextStyle(fontSize: 10))
                ])));
  }
}

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  List<Map<String, Object?>> nodes = [];
  @override
  void initState() {
    super.initState();
    AirtraceDb.instance.nodes().then((v) {
      if (mounted) setState(() => nodes = v);
    });
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        const Padding(
            padding: EdgeInsets.all(12),
            child: InfoBanner(
                text:
                    'Titik pada peta adalah lokasi node simulasi. Peta dasar memerlukan koneksi internet; data sensor tetap tersimpan lokal.')),
        Expanded(
            child: FlutterMap(
                options: const MapOptions(
                    initialCenter: LatLng(-3.40, 114.76), initialZoom: 10.5),
                children: [
              TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.airtrace_mobile'),
              MarkerLayer(
                  markers: nodes.map((n) {
                final a = (n['aqi'] as num?)?.toInt() ?? 0;
                return Marker(
                    point: LatLng((n['lat'] as num).toDouble(),
                        (n['lng'] as num).toDouble()),
                    width: 48,
                    height: 48,
                    child: GestureDetector(
                        onTap: () => showModalBottomSheet(
                            context: context,
                            builder: (_) => Padding(
                                padding: const EdgeInsets.all(20),
                                child: NodeTile(
                                    node: n,
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  NodeDetailPage(node: n)));
                                    }))),
                        child: Icon(Icons.location_on,
                            size: 42, color: aqiColor(a))));
              }).toList())
            ]))
      ]);
}

class NodeDetailPage extends StatefulWidget {
  final Map<String, Object?> node;
  const NodeDetailPage({super.key, required this.node});
  @override
  State<NodeDetailPage> createState() => _NodeDetailPageState();
}

class _NodeDetailPageState extends State<NodeDetailPage> {
  Map<String, Object?>? r;
  List<Map<String, Object?>> history = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    r = await AirtraceDb.instance.latest(widget.node['id'] as int);
    history = await AirtraceDb.instance.readings(widget.node['id'] as int);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.node;
    final a = (r?['aqi'] as num?)?.toInt() ?? 0;
    return Scaffold(
        appBar: AppBar(title: Text(n['code'].toString())),
        body: r == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                Card(
                    color: Colors.white,
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n['name'].toString(),
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              Text('${n['area']} • ${n['lat']}, ${n['lng']}'),
                              const SizedBox(height: 16),
                              Row(children: [
                                Text('$a',
                                    style: TextStyle(
                                        fontSize: 52,
                                        fontWeight: FontWeight.bold,
                                        color: aqiColor(a))),
                                const SizedBox(width: 12),
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(aqiLabel(a),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      const Text('AQI simulasi'),
                                      validationBadge(
                                          r!['validation_status']?.toString())
                                    ])
                              ])
                            ]))),
                const SectionTitle('Parameter terbaru'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _metric('PM2.5', r!['pm25'], 'µg/m³'),
                  _metric('PM10', r!['pm10'], 'µg/m³'),
                  _metric('CO', r!['co'], 'ppm'),
                  _metric('NO₂', r!['no2'], 'µg/m³'),
                  _metric('SO₂', r!['so2'], 'µg/m³'),
                  _metric('O₃', r!['o3'], 'µg/m³'),
                  _metric('Suhu', r!['temperature'], '°C'),
                  _metric('Kelembapan', r!['humidity'], '%')
                ]),
                const SizedBox(height: 18),
                const SectionTitle('Informasi perangkat'),
                Card(
                    color: Colors.white,
                    child: Column(children: [
                      ListTile(
                          leading: const Icon(Icons.wifi),
                          title: const Text('Status koneksi'),
                          trailing: Text(n['status'].toString())),
                      ListTile(
                          leading: const Icon(Icons.battery_std),
                          title: const Text('Daya simulasi'),
                          trailing: Text('${n['battery']}%')),
                      ListTile(
                          leading: const Icon(Icons.memory),
                          title: const Text('Firmware'),
                          trailing: Text(n['firmware'].toString())),
                      ListTile(
                          leading: const Icon(Icons.build),
                          title: const Text('Pemeliharaan terakhir'),
                          trailing: Text(n['last_maintenance'].toString())),
                      ListTile(
                          leading: const Icon(Icons.verified_outlined),
                          title: const Text('Kategori kualitas udara'),
                          trailing: Text(r!['quality_status'].toString())),
                      ListTile(
                          leading: const Icon(Icons.schedule),
                          title: const Text('Waktu pembaruan'),
                          trailing: Text(fmtTime(r!['measured_at'])))
                    ])),
                const InfoBanner(
                    text:
                        'Status koneksi, daya, firmware, dan data sensor pada aplikasi ini merupakan data simulasi.'),
                const SizedBox(height: 10),
                const SectionTitle('Riwayat PM2.5'),
                SizedBox(
                    height: 210,
                    child: ReadingChart(readings: history.reversed.toList()))
              ]));
  }

  Widget _metric(String label, Object? value, String unit) => Container(
      width: MediaQuery.of(context).size.width / 2 - 24,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.black54)),
        Text('${(value as num?)?.toStringAsFixed(1) ?? '-'} $unit',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))
      ]));
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, Object?>> nodes = [];
  int? selected;
  List<Map<String, Object?>> rows = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    nodes = await AirtraceDb.instance.nodes();
    selected ??= nodes.isNotEmpty ? nodes.first['id'] as int : null;
    if (selected != null)
      rows = await AirtraceDb.instance.readings(selected!, limit: 48);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Grafik riwayat pembacaan sensor',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 6),
        const Text('Data simulasi yang tersimpan di SQLite.'),
        const SizedBox(height: 14),
        DropdownButtonFormField<int>(
            value: selected,
            decoration: const InputDecoration(
                labelText: 'Pilih node', border: OutlineInputBorder()),
            items: nodes
                .map((n) => DropdownMenuItem(
                    value: n['id'] as int, child: Text(n['name'].toString())))
                .toList(),
            onChanged: (v) async {
              selected = v;
              if (v != null)
                rows = await AirtraceDb.instance.readings(v, limit: 48);
              setState(() {});
            }),
        const SizedBox(height: 16),
        Card(
            color: Colors.white,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PM2.5 (µg/m³)',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(
                          height: 230,
                          child: ReadingChart(readings: rows.reversed.toList()))
                    ]))),
        const SizedBox(height: 12),
        const SectionTitle('Status validasi pembacaan'),
        ...rows.take(10).map((r) => Card(
            color: Colors.white,
            child: ListTile(
                dense: true,
                title: Text(
                    'PM2.5 ${(r['pm25'] as num).toStringAsFixed(1)} µg/m³'),
                subtitle: Text(fmtTime(r['measured_at'])),
                trailing:
                    validationBadge(r['validation_status']?.toString())))),
        const InfoBanner(
            text:
                'Label validasi menunjukkan tahapan pemeriksaan data pada prototipe. Label terkalibrasi pada aplikasi ini adalah simulasi, bukan bukti kalibrasi instrumen.'),
        const Text(
            'Catatan: data historis dibatasi maksimal 168 catatan per node untuk menjaga ukuran database demo.')
      ]);
}

class ReadingChart extends StatelessWidget {
  final List<Map<String, Object?>> readings;
  const ReadingChart({super.key, required this.readings});
  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) return const Center(child: Text('Belum ada data'));
    final points = readings
        .asMap()
        .entries
        .map((e) =>
            FlSpot(e.key.toDouble(), (e.value['pm25'] as num).toDouble()))
        .toList();
    return LineChart(LineChartData(
        minY: 0,
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles:
                AxisTitles(sideTitles: SideTitles(showTitles: false))),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
              spots: points,
              isCurved: true,
              color: const Color(0xFF087E8B),
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData:
                  BarAreaData(show: true, color: const Color(0x33087E8B)))
        ]));
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, Object?>> rows = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    rows = await AirtraceDb.instance.notifications();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => rows.isEmpty
      ? const Center(child: Text('Belum ada notifikasi.'))
      : ListView(padding: const EdgeInsets.all(12), children: [
          const InfoBanner(
              text:
                  'Peringatan dihasilkan dari aturan simulasi dan bukan peringatan resmi.'),
          ...rows.map((n) => Card(
              color: Colors.white,
              child: ListTile(
                  leading: Icon(Icons.warning_amber,
                      color: (n['is_read'] as int) == 1
                          ? Colors.grey
                          : Colors.deepOrange),
                  title: Text(n['title'].toString()),
                  subtitle:
                      Text('${n['message']}\n${fmtTime(n['created_at'])}'),
                  isThreeLine: true,
                  trailing: (n['is_read'] as int) == 0
                      ? TextButton(
                          onPressed: () async {
                            await AirtraceDb.instance.markRead(n['id'] as int);
                            load();
                          },
                          child: const Text('Baca'))
                      : const Icon(Icons.done, color: Colors.green))))
        ]);
}

class MorePage extends StatelessWidget {
  final AppRole role;
  final ValueChanged<AppRole> onRoleChanged;

  const MorePage({
    super.key,
    required this.role,
    required this.onRoleChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pub = role == AppRole.public;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          pub ? 'Layanan Informasi Publik' : 'Pemeliharaan & Validasi',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          pub
              ? 'Informasi kualitas udara untuk masyarakat.'
              : 'Fitur operasional demo untuk pengelola dan teknisi.',
        ),
        const SizedBox(height: 12),
        if (pub) ...[
          _item(context, Icons.insights, 'Analisis & prediksi',
              'Ringkasan tren dan estimasi sederhana', const PredictionPage()),
          _item(context, Icons.report_problem_outlined, 'Partisipasi publik',
              'Kirim laporan kerusakan atau usulan lokasi', const ReportPage()),
          _item(context, Icons.menu_book, 'Edukasi kualitas udara',
              'Parameter dan arti label validasi', const EducationPage()),
          _item(context, Icons.info_outline, 'Tentang AIRTRACE',
              'Informasi prototipe dan sumber data', const AboutPage()),
        ] else ...[
          _item(context, Icons.fact_check, 'Validasi & mutu data',
              'Periksa dan ubah label mutu pembacaan', const ValidationPage()),
          _item(context, Icons.build_circle_outlined, 'Pemeliharaan node',
              'Catat aktivitas pemeliharaan simulasi', const MaintenancePage()),
          _item(
              context,
              Icons.inbox_outlined,
              'Laporan masyarakat',
              'Tinjau laporan dan usulan yang masuk',
              const PublicReportsPage()),
        ],
        const Divider(height: 28),
        const Text(
          'Simulasi hak akses',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        Card(
          color: Colors.white,
          child: SwitchListTile(
            value: !pub,
            title: Text(pub ? 'Mode Publik' : 'Mode Pengelola/Teknisi'),
            subtitle: Text(
              pub
                  ? 'Menu operasional disembunyikan.'
                  : 'Menu validasi dan pemeliharaan tersedia.',
            ),
            secondary: Icon(pub ? Icons.public : Icons.engineering),
            onChanged: (v) {
              if (v && pub) {
                _askPin(context);
              } else if (!v) {
                onRoleChanged(AppRole.public);
              }
            },
          ),
        ),
      ],
    );
  }

  void _askPin(BuildContext context) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Masuk Mode Pengelola/Teknisi'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'PIN demo',
            hintText: '1234',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (c.text == '1234') {
                Navigator.pop(d);
                onRoleChanged(AppRole.technician);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN demo salah.')),
                );
              }
            },
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext c,
    IconData i,
    String t,
    String s,
    Widget page,
  ) =>
      Card(
        color: Colors.white,
        elevation: 0,
        child: ListTile(
          leading: Icon(i, color: const Color(0xFF087E8B)),
          title: Text(t),
          subtitle: Text(s),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            c,
            MaterialPageRoute(builder: (_) => page),
          ),
        ),
      );
}

class PublicReportsPage extends StatefulWidget {
  const PublicReportsPage({super.key});

  @override
  State<PublicReportsPage> createState() => _PublicReportsPageState();
}

class _PublicReportsPageState extends State<PublicReportsPage> {
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    rows = await AirtraceDb.instance.reports();
    if (mounted) setState(() {});
  }

  Future<void> update(int id, String status) async {
    final db = await AirtraceDb.instance.database;
    await db.update(
      'reports',
      {'status': status},
      where: 'id=?',
      whereArgs: [id],
    );
    await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Laporan masyarakat')),
        body: rows.isEmpty
            ? const Center(child: Text('Belum ada laporan masyarakat.'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const InfoBanner(
                    text:
                        'Halaman ini hanya tersedia pada Mode Pengelola/Teknisi. Perubahan status tersimpan lokal pada database demo.',
                  ),
                  ...rows.map(
                    (r) => Card(
                      color: Colors.white,
                      child: ListTile(
                        isThreeLine: true,
                        title: Text(r['report_type'].toString()),
                        subtitle: Text(
                          '${r['location']} - ${r['description']}\n${fmtTime(r['created_at'])}',
                        ),
                        trailing: PopupMenuButton<String>(
                          initialValue: r['status'].toString(),
                          onSelected: (v) => update(r['id'] as int, v),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'Menunggu',
                              child: Text('Menunggu'),
                            ),
                            PopupMenuItem(
                              value: 'Diproses',
                              child: Text('Diproses'),
                            ),
                            PopupMenuItem(
                              value: 'Selesai',
                              child: Text('Selesai'),
                            ),
                          ],
                          child: Chip(
                            label: Text(r['status'].toString()),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      );
}

class ValidationPage extends StatefulWidget {
  const ValidationPage({super.key});

  @override
  State<ValidationPage> createState() => _ValidationPageState();
}

class _ValidationPageState extends State<ValidationPage> {
  List<Map<String, Object?>> nodes = [];
  int? id;
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    nodes = await AirtraceDb.instance.nodes();
    id ??= nodes.isNotEmpty ? nodes.first['id'] as int : null;
    if (id != null) {
      rows = await AirtraceDb.instance.readings(id!, limit: 12);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Validasi & mutu data')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const InfoBanner(
              text:
                  'Validasi di sini hanya demonstrasi label. Kalibrasi sungguhan memerlukan pembandingan dengan instrumen referensi dan prosedur terdokumentasi.',
            ),
            DropdownButtonFormField<int>(
              initialValue: id,
              decoration: const InputDecoration(
                labelText: 'Node',
                border: OutlineInputBorder(),
              ),
              items: nodes
                  .map(
                    (n) => DropdownMenuItem(
                      value: n['id'] as int,
                      child: Text(n['name'].toString()),
                    ),
                  )
                  .toList(),
              onChanged: (v) async {
                id = v;
                if (v != null) {
                  rows = await AirtraceDb.instance.readings(v, limit: 12);
                }
                setState(() {});
              },
            ),
            ...rows.map(
              (r) => Card(
                color: Colors.white,
                child: ListTile(
                  title: Text(
                    'PM2.5 ${(r['pm25'] as num).toStringAsFixed(1)} µg/m³',
                  ),
                  subtitle: Text(
                    '${fmtTime(r['measured_at'])}\nStatus: ${r['validation_status']}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      await AirtraceDb.instance.validateReading(
                        r['id'] as int,
                        v,
                      );
                      load();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'Belum tervalidasi',
                        child: Text('Belum tervalidasi'),
                      ),
                      PopupMenuItem(
                        value: 'Lolos pemeriksaan dasar',
                        child: Text('Lolos pemeriksaan dasar'),
                      ),
                      PopupMenuItem(
                        value: 'Terkalibrasi (simulasi)',
                        child: Text('Terkalibrasi (simulasi)'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class PredictionPage extends StatefulWidget {
  const PredictionPage({super.key});

  @override
  State<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends State<PredictionPage> {
  List<Map<String, Object?>> nodes = [];

  @override
  void initState() {
    super.initState();
    AirtraceDb.instance.nodes().then((v) {
      if (mounted) setState(() => nodes = v);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Analisis & prediksi')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const InfoBanner(
              text:
                  'Estimasi demo menggunakan tren sederhana dari data simulasi terakhir. Bukan model prediksi tervalidasi.',
            ),
            ...nodes.map(
              (n) => FutureBuilder<List<Map<String, Object?>>>(
                future: AirtraceDb.instance.readings(n['id'] as int, limit: 6),
                builder: (c, s) {
                  if (!s.hasData) return const LinearProgressIndicator();
                  final vals = s.data!
                      .map((e) => (e['pm25'] as num).toDouble())
                      .toList();
                  final avg = vals.isEmpty
                      ? 0.0
                      : vals.reduce((a, b) => a + b) / vals.length;
                  final last = vals.isEmpty ? 0.0 : vals.first;
                  final estimate = (last + (last - avg) * 0.2).clamp(0, 500);
                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(Icons.trending_up),
                      title: Text(n['name'].toString()),
                      subtitle: Text(
                        'Rata-rata 6 pembacaan: ${avg.toStringAsFixed(1)} µg/m³\n'
                        'Estimasi demo berikutnya: ${estimate.toStringAsFixed(1)} µg/m³',
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final form = GlobalKey<FormState>();
  final location = TextEditingController();
  final desc = TextEditingController();
  String type = 'Kerusakan perangkat';
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    rows = await AirtraceDb.instance.reports();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    location.dispose();
    desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Partisipasi publik')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Kirim laporan atau usulan pemantauan.'),
            const SizedBox(height: 12),
            Form(
              key: form,
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(
                      labelText: 'Jenis laporan',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Kerusakan perangkat',
                        child: Text('Kerusakan perangkat'),
                      ),
                      DropdownMenuItem(
                        value: 'Usulan lokasi pemantauan',
                        child: Text('Usulan lokasi pemantauan'),
                      ),
                      DropdownMenuItem(
                        value: 'Masukan data',
                        child: Text('Masukan data'),
                      ),
                    ],
                    onChanged: (v) => setState(() => type = v!),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: location,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Lokasi wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: desc,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Deskripsi wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      if (!form.currentState!.validate()) return;
                      await AirtraceDb.instance.addReport(
                        type,
                        location.text.trim(),
                        desc.text.trim(),
                      );
                      location.clear();
                      desc.clear();
                      await load();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Laporan disimpan di perangkat.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Kirim laporan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionTitle('Laporan tersimpan'),
            ...rows.map(
              (r) => Card(
                color: Colors.white,
                child: ListTile(
                  title: Text(r['report_type'].toString()),
                  subtitle: Text(
                    '${r['location']} - ${r['description']}\n${fmtTime(r['created_at'])}',
                  ),
                  isThreeLine: true,
                  trailing: Text(r['status'].toString()),
                ),
              ),
            ),
          ],
        ),
      );
}

class MaintenancePage extends StatefulWidget {
  const MaintenancePage({super.key});

  @override
  State<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends State<MaintenancePage> {
  List<Map<String, Object?>> nodes = [];
  int? id;
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    nodes = await AirtraceDb.instance.nodes();
    id ??= nodes.isNotEmpty ? nodes.first['id'] as int : null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Pemeliharaan node')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const InfoBanner(
              text:
                  'Pencatatan pemeliharaan merupakan simulasi administrasi, bukan pemeriksaan perangkat fisik.',
            ),
            DropdownButtonFormField<int>(
              initialValue: id,
              decoration: const InputDecoration(
                labelText: 'Pilih node',
                border: OutlineInputBorder(),
              ),
              items: nodes
                  .map(
                    (n) => DropdownMenuItem(
                      value: n['id'] as int,
                      child: Text(n['name'].toString()),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => id = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan pemeliharaan',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: id == null
                  ? null
                  : () async {
                      await AirtraceDb.instance.addMaintenance(
                        id!,
                        note.text.trim().isEmpty
                            ? 'Pemeriksaan rutin (simulasi)'
                            : note.text.trim(),
                      );
                      note.clear();
                      await load();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Catatan pemeliharaan disimpan.'),
                          ),
                        );
                      }
                    },
              child: const Text('Simpan catatan'),
            ),
            const SizedBox(height: 16),
            ...nodes.map(
              (n) => Card(
                color: Colors.white,
                child: ListTile(
                  title: Text(n['name'].toString()),
                  subtitle: Text(
                    'Pemeliharaan terakhir: ${n['last_maintenance']}',
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class EducationPage extends StatelessWidget {
  const EducationPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edukasi kualitas udara')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            InfoBanner(
              text:
                  'Informasi edukasi umum. Untuk keputusan kesehatan, ikuti arahan tenaga kesehatan dan otoritas resmi.',
            ),
            _Edu(
              'PM2.5',
              'Partikel halus berdiameter aerodinamis hingga 2,5 mikrometer. Partikel dapat masuk jauh ke saluran pernapasan.',
            ),
            _Edu(
              'PM10',
              'Partikel dengan diameter aerodinamis hingga 10 mikrometer.',
            ),
            _Edu(
              'CO',
              'Karbon monoksida, gas yang dapat terbentuk dari pembakaran tidak sempurna.',
            ),
            _Edu(
              'NO₂',
              'Nitrogen dioksida, gas yang antara lain berkaitan dengan proses pembakaran.',
            ),
            _Edu(
              'SO₂',
              'Sulfur dioksida, gas yang dapat dihasilkan dari pembakaran bahan bakar yang mengandung sulfur.',
            ),
            _Edu(
              'O₃',
              'Ozon permukaan tanah merupakan polutan sekunder yang dapat terbentuk melalui reaksi fotokimia.',
            ),
            _Edu(
              'Keterbatasan data',
              'Sensor berbiaya rendah dipengaruhi suhu, kelembapan, interferensi, lokasi pemasangan, dan drift.',
            ),
          ],
        ),
      );
}

class _Edu extends StatelessWidget {
  final String title, body;
  const _Edu(this.title, this.body);
  @override
  Widget build(BuildContext context) => Card(
      color: Colors.white,
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 5),
            Text(body)
          ])));
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tentang AIRTRACE')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Text(
              'AIRTRACE',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
            ),
            Text('Air Quality Tracking and Reporting Ecosystem'),
            SizedBox(height: 12),
            Text(
              'Prototipe aplikasi mobile untuk gagasan ekosistem pemantauan kualitas udara terdistribusi berbasis IoT.',
            ),
            SizedBox(height: 12),
            InfoBanner(
              text:
                  'Seluruh pembacaan sensor, status perangkat, label validasi, dan estimasi pada versi UAS ini merupakan data simulasi lokal.',
            ),
            SizedBox(height: 12),
            Text(
              'Data disimpan pada SQLite di perangkat Android. Peta dasar menggunakan OpenStreetMap dan memerlukan internet.',
            ),
          ],
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onTap;
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 17))),
        if (action != null) TextButton(onPressed: onTap, child: Text(action!))
      ]));
}

class InfoBanner extends StatelessWidget {
  final String text;
  const InfoBanner({super.key, required this.text});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: const Color(0xFFE5F3F4),
          borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.info_outline, color: Color(0xFF087E8B)),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12, color: Color(0xFF24565A))))
      ]));
}
