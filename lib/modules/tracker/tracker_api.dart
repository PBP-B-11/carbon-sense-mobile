import '../../core/api_client.dart';
import 'tracker_models.dart';

/// Endpoint Carbon Tracker di bawah `/api/v1/tracker/`.
class TrackerApi {
  TrackerApi(this.api);

  final ApiClient api;

  Future<TrackerDashboard> dashboard(TrackerPeriod period) => _parse(
    api.request('GET', 'tracker/dashboard/', query: {'period': period.value}),
    TrackerDashboard.fromJson,
  );

  Future<ActivityPage> activities({int page = 1}) => _parse(
    api.request('GET', 'tracker/activities/', query: {'page': '$page'}),
    ActivityPage.fromJson,
  );

  /// Estimasi emisi dalam kg CO₂e tanpa menyimpan aktivitas.
  Future<double> estimate(ActivityInput input) => _parse(
    api.request('POST', 'tracker/estimate/', body: input.toJson()),
    (data) => ((data['estimate'] as Map)['co2e'] as num).toDouble(),
  );

  Future<Activity> create(ActivityInput input) => _parse(
    api.request('POST', 'tracker/activities/', body: input.toJson()),
    Activity.fromJson,
  );

  Future<Activity> update(int id, ActivityInput input) => _parse(
    api.request('PUT', 'tracker/activities/$id/', body: input.toJson()),
    Activity.fromJson,
  );

  Future<void> delete(int id) async {
    await api.request('DELETE', 'tracker/activities/$id/');
  }

  // Respons yang bentuknya tidak sesuai ditampilkan sebagai galat biasa.
  Future<T> _parse<T>(
    Future<Map<String, dynamic>> response,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final data = await response;
    try {
      return parse(data);
    } on Object catch (error) {
      if (error is! TypeError && error is! FormatException) rethrow;
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }
}
