import '../repositories/chat_repository.dart';

class SyncMessages {

  final ChatRepository repository;

  SyncMessages(this.repository);

  Future<void> call() async {
    await repository.syncMessages();
  }
}
