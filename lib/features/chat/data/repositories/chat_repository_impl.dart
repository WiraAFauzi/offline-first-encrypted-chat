import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/encryption/encryption_service.dart';
import '../../domain/entities/message.dart' as domain;
import '../../domain/repositories/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  final AppDatabase db;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  ChatRepositoryImpl(this.db);

  // ============================================================
  // CRDT RESOLUTION (LWW + deterministic tie-break)
  // ============================================================

  domain.Message resolveConflict(
    domain.Message local,
    domain.Message remote,
  ) {
    if (remote.logicalClock > local.logicalClock) {
      return remote;
    }

    if (remote.logicalClock < local.logicalClock) {
      return local;
    }

    if (remote.deviceId.compareTo(local.deviceId) > 0) {
      return remote;
    }

    return local;
  }

  // ============================================================
  // INSERT OR MERGE
  // ============================================================

  @override
  Future<void> sendMessage(domain.Message incoming) async {
    final existing = await (db.select(db.messages)
          ..where((tbl) => tbl.id.equals(incoming.id)))
        .getSingleOrNull();

    if (existing != null) {
      final decrypted =
          await EncryptionService.decryptText(existing.encryptedContent);

      final local = domain.Message(
        id: existing.id,
        chatId: existing.chatId,
        senderId: existing.senderId,
        content: decrypted,
        logicalClock: existing.logicalClock,
        deviceId: existing.deviceId,
        localTimestamp: existing.localTimestamp,
        serverTimestamp: existing.serverTimestamp,
        synced: existing.synced,
        status: existing.status,
      );

      final winner = resolveConflict(local, incoming);

      if (winner.content == local.content &&
          winner.logicalClock == local.logicalClock &&
          winner.deviceId == local.deviceId) {
        return;
      }

      final encrypted =
          await EncryptionService.encryptText(winner.content);

      await (db.update(db.messages)
            ..where((tbl) => tbl.id.equals(winner.id)))
          .write(MessagesCompanion(
        encryptedContent: Value(encrypted),
        logicalClock: Value(winner.logicalClock),
        deviceId: Value(winner.deviceId),
        localTimestamp: Value(winner.localTimestamp),
        synced: const Value(false),
        status: const Value("pending"),
      ));

      return;
    }

    final encryptedText =
        await EncryptionService.encryptText(incoming.content);

    final companion = MessagesCompanion.insert(
      id: incoming.id,
      chatId: incoming.chatId,
      senderId: incoming.senderId,
      encryptedContent: encryptedText,
      logicalClock: incoming.logicalClock,
      deviceId: incoming.deviceId,
      localTimestamp: incoming.localTimestamp,
      serverTimestamp: const Value.absent(),
      synced: const Value(false),
      status: const Value("pending"),
    );

    await db.into(db.messages).insert(companion);
  }

  // ============================================================
  // WATCH
  // ============================================================

  @override
  Stream<List<domain.Message>> watchMessages(String chatId) {
    final query = db.select(db.messages)
      ..where((tbl) => tbl.chatId.equals(chatId))
      ..orderBy([
        (tbl) => OrderingTerm(
              expression: tbl.localTimestamp,
              mode: OrderingMode.asc,
            )
      ]);

    return query.watch().asyncMap((rows) async {
      final result = <domain.Message>[];

      for (final row in rows) {
        final decrypted =
            await EncryptionService.decryptText(row.encryptedContent);

        result.add(domain.Message(
          id: row.id,
          chatId: row.chatId,
          senderId: row.senderId,
          content: decrypted,
          logicalClock: row.logicalClock,
          deviceId: row.deviceId,
          localTimestamp: row.localTimestamp,
          serverTimestamp: row.serverTimestamp,
          synced: row.synced,
          status: row.status,
        ));
      }

      return result;
    });
  }

  // ============================================================
  // SYNC LOCAL → FIRESTORE
  // ============================================================

  @override
  Future<void> syncMessages() async {
    final unsynced = await (db.select(db.messages)
          ..where((tbl) => tbl.synced.equals(false)))
        .get();

    for (final row in unsynced) {
      // 🔥 Upload to Firestore and force cloud status = sent
      await firestore.collection('messages').doc(row.id).set({
        'id': row.id,
        'chatId': row.chatId,
        'senderId': row.senderId,
        'encryptedContent': row.encryptedContent,
        'logicalClock': row.logicalClock,
        'deviceId': row.deviceId,
        'localTimestamp': row.localTimestamp.toIso8601String(),
        'serverTimestamp': FieldValue.serverTimestamp(),
        'status': 'sent', // 🔥 cloud reflects delivery
      }, SetOptions(merge: true));

      // 🔥 Update local DB to sent
      await (db.update(db.messages)
            ..where((tbl) => tbl.id.equals(row.id)))
          .write(const MessagesCompanion(
        synced: Value(true),
        status: Value("sent"),
      ));
    }
  }

  // ============================================================
  // FIRESTORE → LOCAL
  // ============================================================

  Future<void> fetchRemoteMessages() async {
    final snapshot = await firestore.collection('messages').get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final decrypted =
          await EncryptionService.decryptText(data['encryptedContent']);

      final remote = domain.Message(
        id: data['id'],
        chatId: data['chatId'],
        senderId: data['senderId'],
        content: decrypted,
        logicalClock: data['logicalClock'],
        deviceId: data['deviceId'],
        localTimestamp: DateTime.parse(data['localTimestamp']),
        serverTimestamp: null,
        synced: true,
        status: data['status'],
      );

      await sendMessage(remote);
    }
  }

  Future<void> clearAllMessages() async {
    await db.delete(db.messages).go();
  }
}