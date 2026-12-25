import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appDbProvider = Provider<AppDb>((ref) {
  final db = AppDb();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

enum OfflineCollection { cache, drafts, syncQueue, reviews }

class AppDb extends GeneratedDatabase {
  AppDb([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'inso_forge',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.base.resolve('/sqlite3.wasm'),
                driftWorker: Uri.base.resolve('/drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) => customStatement('''
      CREATE TABLE offline_documents (
        account TEXT NOT NULL,
        collection TEXT NOT NULL,
        document_key TEXT NOT NULL,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (account, collection, document_key)
      ) STRICT
    '''),
  );

  Future<void> put({
    required String account,
    required OfflineCollection collection,
    required String key,
    required Map<String, Object?> payload,
  }) => customStatement(
    '''
        INSERT INTO offline_documents VALUES (?, ?, ?, ?, ?)
        ON CONFLICT(account, collection, document_key) DO UPDATE SET
          payload = excluded.payload, updated_at = excluded.updated_at
      ''',
    [
      account,
      collection.name,
      key,
      jsonEncode(payload),
      DateTime.now().millisecondsSinceEpoch,
    ],
  );

  Future<Map<String, Object?>?> get({
    required String account,
    required OfflineCollection collection,
    required String key,
  }) async {
    final row = await customSelect(
      'SELECT payload FROM offline_documents WHERE account = ? AND collection = ? AND document_key = ?',
      variables: [Variable(account), Variable(collection.name), Variable(key)],
    ).getSingleOrNull();
    return row == null
        ? null
        : (jsonDecode(row.read<String>('payload')) as Map)
              .cast<String, Object?>();
  }

  Future<void> clearAccount(String account) => customStatement(
    'DELETE FROM offline_documents WHERE account = ?',
    [account],
  );
}
