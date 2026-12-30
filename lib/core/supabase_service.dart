import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

/// Thin wrapper around Supabase. Every call must be guarded by
/// [isConfigured] so the app still works in demo mode without credentials.
class SupabaseService {
  SupabaseService._();

  static bool get isConfigured => SupabaseConfig.isConfigured;

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser =>
      isConfigured ? client.auth.currentUser : null;

  static String errorMessage(Object error) {
    if (error is AuthException) return error.message;
    if (error is PostgrestException) return error.message;
    return error.toString();
  }

  static String? get currentUserName {
    final user = currentUser;
    if (user == null) return null;
    final name = user.userMetadata?['full_name'];
    if (name is String && name.trim().isNotEmpty) return name.trim();
    return user.email?.split('@').first;
  }

  // ---------------------------------------------------------------- auth
  static Future<AuthResponse> signIn(String email, String password) {
    return client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? location,
  }) {
    return client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'phone': phone,
        'location': location,
      },
    );
  }

  static Future<void> resendConfirmation(String email) async {
    await client.auth.resend(type: OtpType.signup, email: email);
  }

  static Future<void> signOut() async {
    if (!isConfigured) return;
    await client.auth.signOut();
  }

  static Future<void> requestPasswordReset(String email) {
    return client.auth.resetPasswordForEmail(email);
  }

  static Future<void> updatePassword(String password) async {
    await client.auth.updateUser(UserAttributes(password: password));
  }

  // ------------------------------------------------------------ profiles
  static Future<Map<String, dynamic>?> fetchProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final row = await client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    return row;
  }

  static Future<void> updateProfile({
    required String fullName,
    String? phone,
    String? location,
  }) async {
    final user = currentUser;
    if (user == null) return;
    try {
      await client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': fullName,
            'phone': phone,
            'location': location,
          },
        ),
      );
    } catch (_) {
      // Profile table update below is still attempted.
    }
    await client.from('profiles').update({
      'full_name': fullName,
      'phone': phone,
      'location': location,
    }).eq('id', user.id);
  }

  // ---------------------------------------------------------- fish data
  static Future<List<Map<String, dynamic>>> fetchFishSpecies() async {
    final rows = await client
        .from('fish_species')
        .select()
        .order('id', ascending: true);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  /// Price records for the last [days] days, oldest first.
  static Future<List<Map<String, dynamic>>> fetchFishPrices({
    int days = 30,
  }) async {
    final since = DateTime.now().subtract(Duration(days: days - 1));
    final sinceStr =
        '${since.year.toString().padLeft(4, '0')}-'
        '${since.month.toString().padLeft(2, '0')}-'
        '${since.day.toString().padLeft(2, '0')}';
    final rows = await client
        .from('fish_prices')
        .select('price, recorded_on, fish_species(name)')
        .gte('recorded_on', sinceStr)
        .order('recorded_on', ascending: true);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  /// Latest recorded price per species (with direction vs. previous record).
  static Future<List<Map<String, dynamic>>> fetchLatestPrices({
    int limit = 50,
  }) async {
    final rows = await client
        .from('fish_prices')
        .select('price, recorded_on, fish_species(name)')
        .order('recorded_on', ascending: false)
        .limit(limit);
    final seen = <String, Map<String, dynamic>>{};
    final latest = <Map<String, dynamic>>[];
    for (final row in rows as List) {
      final species = row['fish_species'];
      final name = species is Map ? species['name'] as String? : null;
      if (name == null || name.isEmpty) continue;
      final price = (row['price'] as num?)?.toDouble() ?? 0;
      final existing = seen[name];
      if (existing == null) {
        final item = <String, dynamic>{
          'name': name,
          'price': price,
          'up': true,
          'trend': 'same',
          'compared': false,
          'recorded_on': row['recorded_on'],
        };
        seen[name] = item;
        latest.add(item);
      } else if (existing['compared'] == false) {
        // First older record for this species: compare latest vs previous.
        final latestPrice = existing['price'] as double;
        existing['trend'] = latestPrice > price
            ? 'up'
            : (latestPrice < price ? 'down' : 'same');
        existing['up'] = latestPrice >= price;
        existing['compared'] = true;
      }
    }
    for (final item in latest) {
      item.remove('compared');
    }
    return latest;
  }

  // --------------------------------------------------------- catch logs
  static Future<void> saveFishSpecies({
    required String name,
    String? englishName,
    double? priceMin,
    double? priceMax,
    String? habitat,
    String? peakSeason,
    String? description,
    String? imageUrl,
  }) async {
    await client.from('fish_species').upsert({
      'name': name,
      'english_name': englishName,
      'price_min': priceMin,
      'price_max': priceMax,
      'habitat': habitat,
      'peak_season': peakSeason,
      'description': description,
      'image_url': imageUrl,
    }, onConflict: 'name');
  }

  static Future<String> uploadFishImage(List<int> bytes, String fileName) async {
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = 'fish/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await client.storage.from('fish-images').uploadBinary(path, Uint8List.fromList(bytes));
    return client.storage.from('fish-images').getPublicUrl(path);
  }

  static Future<List<Map<String, dynamic>>> fetchCatchLogs({
    int limit = 20,
  }) async {
    final rows = await client
        .from('catch_logs')
        .select('fisher_name, species_name, weight_kg, place, caught_on')
        .order('caught_on', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<void> insertCatchLog({
    required String speciesName,
    required double weightKg,
    String? place,
  }) async {
    final user = currentUser;
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    await client.from('catch_logs').insert({
      'user_id': user?.id,
      'fisher_name': currentUserName ?? 'Anonymous',
      'species_name': speciesName,
      'weight_kg': weightKg,
      'place': place,
      'caught_on': today,
    });
  }

  // ------------------------------------------------------------ reports
  static Future<void> insertReport({
    required String storeName,
    required String location,
    required String item,
    required String violationType,
    num? observedPrice,
    required String referenceNo,
    String? imageUrl,
  }) async {
    final user = currentUser;
    await client.from('reports').insert({
      'user_id': user?.id,
      'reporter_name': currentUserName,
      'store_name': storeName,
      'location': location,
      'item': item,
      'violation_type': violationType,
      'observed_price': observedPrice,
      'reference_no': referenceNo,
      'status': 'Pending',
      'image_url': imageUrl,
    });
  }

  static Future<String> uploadReportImage(List<int> bytes, String fileName) async {
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = 'reports/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await client.storage.from('report-images').uploadBinary(path, Uint8List.fromList(bytes));
    return client.storage.from('report-images').getPublicUrl(path);
  }

  static Future<List<Map<String, dynamic>>> fetchMyReports() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('reports')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<List<Map<String, dynamic>>> fetchAllReports() async {
    final rows = await client
        .from('reports')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<void> updateReportStatus(int id, String status) async {
    await client.from('reports').update({'status': status}).eq('id', id);
  }

  // ------------------------------------------------------ notifications
  static Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final rows = await client
        .from('notifications')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  // --------------------------------------------------- fish submissions
  static Future<void> insertFishSubmission({
    required String name,
    String? englishName,
    double? priceMin,
    double? priceMax,
    String? description,
    String? imageUrl,
  }) async {
    final user = currentUser;
    await client.from('fish_submissions').insert({
      'user_id': user?.id,
      'submitted_by': currentUserName,
      'name': name,
      'english_name': englishName,
      'price_min': priceMin,
      'price_max': priceMax,
      'description': description,
      'image_url': imageUrl,
      'status': 'Pending',
    });
  }

  static Future<String> uploadFishSubmissionImage(
    List<int> bytes,
    String fileName,
  ) async {
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = 'fish-submissions/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await client.storage.from('report-images').uploadBinary(
      path,
      Uint8List.fromList(bytes),
    );
    return client.storage.from('report-images').getPublicUrl(path);
  }

  static Future<List<Map<String, dynamic>>> fetchMySubmissions() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('fish_submissions')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<List<Map<String, dynamic>>> fetchPendingSubmissions() async {
    final rows = await client
        .from('fish_submissions')
        .select()
        .eq('status', 'Pending')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<void> reviewFishSubmission(
    Map<String, dynamic> submission, {
    required bool approve,
  }) async {
    final id = (submission['id'] as num).toInt();
    if (approve) {
      await client.from('fish_species').upsert({
        'name': submission['name'],
        'english_name': submission['english_name'],
        'price_min': submission['price_min'],
        'price_max': submission['price_max'],
        'description': submission['description'],
        'image_url': submission['image_url'],
      }, onConflict: 'name');
    }
    await client
        .from('fish_submissions')
        .update({'status': approve ? 'Approved' : 'Rejected'})
        .eq('id', id);
  }

  // ------------------------------------------------------- price alerts
  static Future<List<String>> fetchPriceAlerts() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('price_alerts')
        .select('species_name')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    final names = <String>[];
    for (final row in rows as List) {
      final name = (row['species_name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) names.add(name);
    }
    return names;
  }

  static Future<void> addPriceAlert(String speciesName) async {
    final user = currentUser;
    if (user == null) return;
    await client.from('price_alerts').upsert({
      'user_id': user.id,
      'species_name': speciesName,
    }, onConflict: 'user_id,species_name');
  }

  static Future<void> removePriceAlert(String speciesName) async {
    final user = currentUser;
    if (user == null) return;
    await client
        .from('price_alerts')
        .delete()
        .eq('user_id', user.id)
        .eq('species_name', speciesName);
  }
}
