import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

class DBHelper {
  static Database? _database;

  static final List<Map<String, dynamic>> _fakeTable = <Map<String, dynamic>>[];
  static int _fakeIdCounter = 0;

  static const int dbVersion = 3;

  static Future<Database> get database async {
    _database ??= await _initDb();
    return _database!;
  }

  static Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'alki_laundry.db');

    return openDatabase(
      path,
      version: dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
        CREATE TABLE transaksi (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama TEXT,
          hp TEXT,
          layanan TEXT,
          berat TEXT,
          harga TEXT,
          deskripsi TEXT,
          total INTEGER,
          status TEXT,
          tanggal TEXT
        )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute("ALTER TABLE transaksi ADD COLUMN deskripsi TEXT;");
        }
      },
    );
  }

  static Future<int> insertTransaksi(Map<String, dynamic> data) async {
    if (kIsWeb) {
      _fakeIdCounter++;
      final entry = Map<String, dynamic>.from(data);
      entry["id"] = _fakeIdCounter;
      _fakeTable.insert(0, entry);
      return _fakeIdCounter;
    }

    final db = await database;
    return db.insert('transaksi', data);
  }

  static Future<int> updateTransaksi(int id, Map<String, dynamic> data) async {
    if (kIsWeb) {
      final index = _fakeTable.indexWhere((e) => e['id'] == id);
      if (index == -1) return 0;

      final newEntry = Map<String, dynamic>.from(data);
      newEntry['id'] = id;
      _fakeTable[index] = newEntry;
      return 1;
    }

    final db = await database;
    return db.update('transaksi', data, where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Map<String, dynamic>>> getAllTransaksi() async {
    if (kIsWeb) {
      return List<Map<String, dynamic>>.from(_fakeTable);
    }

    final db = await database;
    return db.query('transaksi', orderBy: 'tanggal DESC');
  }

  static Future<int> deleteTransaksi(int id) async {
    if (kIsWeb) {
      _fakeTable.removeWhere((e) => e['id'] == id);
      return 1;
    }

    final db = await database;
    return db.delete('transaksi', where: 'id = ?', whereArgs: [id]);
  }
}
