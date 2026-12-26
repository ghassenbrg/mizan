import 'dart:convert';
import 'dart:math';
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

/// The saved journal exists but this device no longer holds its key, as after
/// moving to a new phone without an encrypted backup.
class Unreadable implements Exception {
  const Unreadable();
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
    return Journal(db, vaultStorage);
  }

  /// Android must never erase the key by itself after a failed read.
  static const vaultStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );

  /// Removes an unreadable journal so that a new one can be started.
  static Future<void> reset([String name = 'mizan']) async {
    await deleteDatabase('${await getDatabasesPath()}/$name.db');
    for (final id in ['personal', 'demo']) {
      try {
        await vaultStorage.delete(key: 'mizan.$id.v1');
      } catch (_) {
        // The key may already be gone.
      }
    }
  }

  String key(String id) => 'mizan.$id.v1';
  @override
  Future<(Profile, int)?> load(String id) async {
    final rows = await db.query('profile', where: 'id=?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final secret = await vault.read(key: key(id));
    if (secret == null) throw const Unreadable();
    final row = rows.single;
    final List<int> data;
    try {
      data = await cipher.decrypt(
        SecretBox.fromConcatenation(
          row['payload'] as Uint8List,
          nonceLength: cipher.nonceLength,
          macLength: 16,
        ),
        secretKey: SecretKey(base64Decode(secret)),
        aad: utf8.encode(id),
      );
    } on SecretBoxAuthenticationError {
      throw const Unreadable();
    } on FormatException {
      throw const Unreadable();
    }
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

/// Backup file layout: "MIZAN2\n", the PBKDF2 round count (4 bytes), a
/// 16-byte salt, then the AES-256-GCM box (nonce, ciphertext, tag) of the
/// gzipped journal. The header is authenticated as associated data.
const _magic = [0x4d, 0x49, 0x5a, 0x41, 0x4e, 0x32, 0x0a];
const _header = 27;

Future<SecretKey> _stretch(String password, List<int> salt, int rounds) =>
    Pbkdf2.hmacSha256(
      iterations: rounds,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);

/// Slow by design. Run it away from the UI isolate.
Future<Uint8List> backup(
  Profile p,
  String password, {
  int rounds = 600000,
}) async {
  if (password.length < 12) {
    throw const FormatException('Use at least 12 characters');
  }
  final random = Random.secure();
  final header = [
    ..._magic,
    rounds >> 24 & 255,
    rounds >> 16 & 255,
    rounds >> 8 & 255,
    rounds & 255,
    for (int i = 0; i < 16; i++) random.nextInt(256),
  ];
  final box = await AesGcm.with256bits().encrypt(
    const GZipEncoder().encodeBytes(utf8.encode(jsonEncode(p))),
    secretKey: await _stretch(password, header.sublist(11), rounds),
    aad: header,
  );
  return Uint8List.fromList([...header, ...box.concatenation()]);
}

bool _current(List<int> data) =>
    data.length > _header + 28 &&
    Iterable<int>.generate(_magic.length).every((i) => data[i] == _magic[i]);

Future<Profile> restore(List<int> data, String password, String date) async {
  try {
    if (data.length > 32000000 || data.length < 30) {
      throw const FormatException();
    }
    final List<int> body;
    if (_current(data)) {
      final rounds = data[7] << 24 | data[8] << 16 | data[9] << 8 | data[10];
      if (rounds < 1000 || rounds > 5000000) throw const FormatException();
      final cipher = AesGcm.with256bits();
      final packed = await cipher.decrypt(
        SecretBox.fromConcatenation(
          data.sublist(_header),
          nonceLength: cipher.nonceLength,
          macLength: 16,
        ),
        secretKey: await _stretch(password, data.sublist(11, _header), rounds),
        aad: data.sublist(0, _header),
      );
      body = const GZipDecoder().decodeBytes(packed);
      if (body.length > 64000000) throw const FormatException();
    } else {
      // Backups written before version 1.0 are password-protected ZIP files.
      if ((data[6] & 1) == 0 || data[8] != 99) throw const FormatException();
      final file = ZipDecoder()
          .decodeBytes(data, password: password)
          .files
          .single;
      if (file.name != 'mizan-v1.json' || file.size > 64000000) {
        throw const FormatException();
      }
      body = file.content;
      if (getCrc32(body) != file.crc32) throw const FormatException();
    }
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

/// The format written before version 1.0, kept so old files can be tested.
Uint8List legacyBackup(Profile p, String password) {
  final bytes = utf8.encode(jsonEncode(p));
  final archive = Archive()..addFile(ArchiveFile.bytes('mizan-v1.json', bytes));
  return ZipEncoder(password: password).encodeBytes(archive);
}
