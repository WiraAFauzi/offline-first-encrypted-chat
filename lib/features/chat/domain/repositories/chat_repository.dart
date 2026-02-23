import '../entities/message.dart';

abstract class ChatRepository {

  Future<void> sendMessage(Message message);

  Stream<List<Message>> watchMessages(String chatId);

  Future<void> syncMessages();
}
