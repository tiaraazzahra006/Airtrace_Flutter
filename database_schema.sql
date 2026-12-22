-- Referensi struktur database SQLite AIRTRACE.
-- Aplikasi membuat tabel-tabel ini otomatis pada peluncuran pertama.
CREATE TABLE nodes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT UNIQUE,
  name TEXT,
  area TEXT,
  lat REAL,
  lng REAL,
  status TEXT,
  battery REAL,
  firmware TEXT,
  last_maintenance TEXT
);
CREATE TABLE readings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  node_id INTEGER,
  measured_at TEXT,
  pm25 REAL,
  pm10 REAL,
  co REAL,
  no2 REAL,
  so2 REAL,
  o3 REAL,
  temperature REAL,
  humidity REAL,
  aqi INTEGER,
  quality_status TEXT,
  validation_status TEXT DEFAULT 'Belum tervalidasi',
  anomaly TEXT,
  source TEXT DEFAULT 'SIMULASI'
);
CREATE TABLE notifications (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  node_id INTEGER,
  title TEXT,
  message TEXT,
  created_at TEXT,
  is_read INTEGER DEFAULT 0
);
CREATE TABLE reports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  report_type TEXT,
  location TEXT,
  description TEXT,
  created_at TEXT,
  status TEXT DEFAULT 'Menunggu'
);
CREATE TABLE maintenance (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  node_id INTEGER,
  note TEXT,
  maintenance_date TEXT
);
