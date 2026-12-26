import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';
import '../domain/models.dart';
import '../domain/engine.dart';

abstract interface class Repository {
  Future<(Profile, int)?> load(String id);
  Future<void> save(String id, Profile profile, int revision);
  Future<void> delete(String id);
}

class Journal implements Repository {
  final Database db;
  final FlutterSecureStorage vault;
  final cipher = AesGcm.with256bits();
  Journal(this.db, this.vault);
  static Future<Journal> open([String name = 'mizan']) async {
    final db = await openDatabase(
      '${await getDatabasesPath()}/$name.db',
      version: 2,
      onUpgrade: (db, old, current) async {
        if (old < 1) {
          await db.execute(
            'CREATE TABLE profile(id TEXT PRIMARY KEY, payload BLOB NOT NULL)',
          );
        }
        if (old < 2) {
          await db.execute(
            'ALTER TABLE profile ADD COLUMN revision INTEGER NOT NULL DEFAULT 1',
          );
        }
      },
    );
    return Journal(db, const FlutterSecureStorage());
  }

  String key(String id) => 'mizan.$id.v1';
  @override
  Future<(Profile, int)?> load(String id) async {
    final rows = await db.query('profile', where: 'id=?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final secret = await vault.read(key: key(id));
    if (secret == null) throw StateError('Device key unavailable');
    final row = rows.single;
    final box = SecretBox.fromConcatenation(
      row['payload'] as Uint8List,
      nonceLength: cipher.nonceLength,
      macLength: 16,
    );
    final data = await cipher.decrypt(
      box,
      secretKey: SecretKey(base64Decode(secret)),
      aad: utf8.encode(id),
    );
    return (
      Profile.read(jsonDecode(utf8.decode(data))),
      row['revision'] as int,
    );
  }

  @override
  Future<void> save(String id, Profile profile, int revision) async {
    var secret = await vault.read(key: key(id));
    if (secret == null) {
      if (revision != 0) throw StateError('Missing device key');
      secret = base64Encode(await (await cipher.newSecretKey()).extractBytes());
      await vault.write(key: key(id), value: secret);
    }
    final box = await cipher.encrypt(
      utf8.encode(jsonEncode(profile)),
      secretKey: SecretKey(base64Decode(secret)),
      aad: utf8.encode(id),
    );
    await db.transaction((txn) async {
      final row = {'payload': box.concatenation(), 'revision': revision + 1};
      if (revision == 0) {
        await txn.insert('profile', {'id': id, ...row});
      } else if (await txn.update(
            'profile',
            row,
            where: 'id=? AND revision=?',
            whereArgs: [id, revision],
          ) !=
          1) {
        throw StateError('Reopen the profile');
      }
    });
  }

  @override
  Future<void> delete(String id) async {
    await db.delete('profile', where: 'id=?', whereArgs: [id]);
    await vault.delete(key: key(id));
  }
}

Uint8List backup(Profile p, String password) {
  if (password.length < 12) {
    throw const FormatException('Use at least 12 characters');
  }
  final bytes = utf8.encode(jsonEncode(p));
  final archive = Archive()..addFile(ArchiveFile.bytes('mizan-v1.json', bytes));
  return ZipEncoder(password: password).encodeBytes(archive);
}

Profile restore(List<int> data, String password, String date) {
  try {
    if (data.length > 32000000 ||
        data.length < 30 ||
        (data[6] & 1) == 0 ||
        data[8] != 99) {
      throw const FormatException();
    }
    final file = ZipDecoder()
        .decodeBytes(data, password: password)
        .files
        .single;
    if (file.name != 'mizan-v1.json' || file.size > 64000000) {
      throw const FormatException();
    }
    final body = file.content;
    if (getCrc32(body) != file.crc32) throw const FormatException();
    final p = Profile.read(jsonDecode(utf8.decode(body)));
    // Undone rows may share an ID with a later import of the same file.
    for (final ids in [
      p.active.map((e) => e.id).toList(),
      p.accounts.map((a) => a.id).toList(),
    ]) {
      if (ids.toSet().length != ids.length) throw const FormatException();
    }
    evaluate(p, date);
    return p;
  } catch (_) {
    throw const FormatException('Invalid backup or password');
  }
}
