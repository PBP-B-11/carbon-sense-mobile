import '../../../core/api_client.dart';
import '../models/activity.dart';
import '../models/dashboard.dart';

/// Endpoint Carbon Tracker di bawah `/api/v1/tracker/`.
///
/// Semua permintaan memakai token dari [ApiClient]. Galat jaringan, sesi
/// berakhir, dan respons yang tidak terbaca dilempar sebagai [ApiException].
class TrackerApi {
  TrackerApi(this.api);

  final ApiClient api;

  /// Ringkasan emisi untuk [period].
  Future<TrackerDashboard> dashboard(TrackerPeriod period) => _parse(
    api.request('GET', 'tracker/dashboard/', query: {'period': period.value}),
    TrackerDashboard.fromJson,
  );

  /// Riwayat aktivitas, terbaru dulu. [page] dimulai dari 1.
  Future<ActivityPage> activities({int page = 1}) => _parse(
    api.request('GET', 'tracker/activities/', query: {'page': '$page'}),
    ActivityPage.fromJson,
  );

  /// Perkiraan emisi dalam kg CO₂e tanpa menyimpan aktivitas.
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

  /// Menjalankan [parse] pada respons. Respons yang bentuknya tidak sesuai
  /// ditampilkan sebagai galat biasa, bukan membuat aplikasi berhenti.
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
