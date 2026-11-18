import 'package:gymapp/models.dart';
import 'package:gymapp/storage.dart';
import 'package:gymapp/notifications.dart';

class MemoryRepository implements AppRepository {
  AppData? saved;
  @override
  Future<AppData> load() async => saved ?? AppData.seed();
  @override
  Future<void> save(AppData data) async {
    saved = AppData.fromJson(data.toJson());
  }

  @override
  Future<void> close() async {}
}

class FakeAlerts implements RestAlerts {
  DateTime? scheduled;
  @override
  Future<String?> schedule(DateTime deadline) async {
    scheduled = deadline;
    return null;
  }

  @override
  Future<void> cancel() async {
    scheduled = null;
  }
}
