import '../core/api_client.dart';
import '../models/meta.dart';

class MetaService {
  final ApiClient api;
  MetaService(this.api);

  Future<Meta> fetch() async => Meta.fromJson((await api.get('meta.php')).map);
}
