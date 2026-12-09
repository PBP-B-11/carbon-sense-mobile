import '../utils/format.dart';
import '../utils/parse.dart';
import 'activity_type.dart';

/// Isian form aktivitas sebelum disimpan. Dipakai untuk estimasi, tambah,
/// dan ubah.
class ActivityInput {
  const ActivityInput({
    required this.type,
    required this.quantity,
    required this.date,
    this.description = '',
  });

  final ActivityType type;
  final double quantity;
  final DateTime date;
  final String description;

  Map<String, Object> toJson() => {
    'activity_type': type.value,
    // Server menyimpan kuantitas dengan dua angka desimal.
    'quantity': quantity.toStringAsFixed(2),
    'date': formatApiDate(date),
    'description': description.trim(),
  };
}

/// Aktivitas tersimpan milik pengguna.
class Activity {
  const Activity({
    required this.id,
    required this.type,
    required this.quantity,
    required this.emissionKg,
    required this.date,
    this.description = '',
  });

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
    id: json['id'] as int,
    type: ActivityType.fromValue(json['activity_type'] as String),
    description: json['description'] as String? ?? '',
    quantity: parseJsonNumber(json['quantity']),
    emissionKg: parseJsonNumber(json['emission_kg']),
    date: parseJsonDate(json['date']),
  );

  final int id;
  final ActivityType type;
  final double quantity;
  final double emissionKg;
  final DateTime date;
  final String description;

  /// Isian yang sama, dipakai untuk mencatat ulang aktivitas yang dihapus.
  ActivityInput toInput() => ActivityInput(
    type: type,
    quantity: quantity,
    date: date,
    description: description,
  );
}

/// Satu halaman riwayat aktivitas (`?page=`), 20 aktivitas per halaman.
class ActivityPage {
  const ActivityPage({
    required this.count,
    required this.hasMore,
    required this.results,
  });

  factory ActivityPage.fromJson(Map<String, dynamic> json) => ActivityPage(
    count: json['count'] as int,
    hasMore: json['next'] != null,
    results: [
      for (final item in json['results'] as List)
        Activity.fromJson(item as Map<String, dynamic>),
    ],
  );

  /// Jumlah semua aktivitas pengguna, bukan hanya di halaman ini.
  final int count;
  final bool hasMore;
  final List<Activity> results;
}
