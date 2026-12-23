import '../core/api_client.dart';
import '../models/dashboard.dart';

class DashboardService {
  final ApiClient api;
  DashboardService(this.api);

  Future<Dashboard> fetch() async =>
      Dashboard.fromJson((await api.get('dashboard.php')).map);
}
