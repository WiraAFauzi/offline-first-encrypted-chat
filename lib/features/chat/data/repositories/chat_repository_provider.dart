import '../../../../core/database/database_provider.dart';
import '../../domain/repositories/chat_repository.dart';
import 'chat_repository_impl.dart';

class ChatRepositoryProvider {

  static ChatRepository create() {

    final db = DatabaseProvider().database;

    return ChatRepositoryImpl(db);

  }

}
