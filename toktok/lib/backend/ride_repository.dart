import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'toktok_backend.dart';

class RideRepository {
  SupabaseClient get _client => ToktokBackend.client;

  Future<void> sendPhoneOtp(String phoneE164) async {
    await _client.auth.signInWithOtp(phone: phoneE164);
  }

  Future<void> verifyPhoneOtp({
    required String phoneE164,
    required String token,
  }) async {
    await _client.auth.verifyOTP(
      phone: phoneE164,
      token: token,
      type: OtpType.sms,
    );
  }

  Future<void> completeProfile(String fullName, {String? email}) async {
    await _client.rpc(
      'complete_profile',
      params: {'p_full_name': fullName, 'p_email': email},
    );
  }

  Future<void> uploadDriverDocuments(Map<String, ({String fileName, Uint8List bytes})> documents) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Authentication required');
    const required = ['national_id_front', 'national_id_back', 'criminal_record', 'phone_ownership'];
    if (required.any((key) => !documents.containsKey(key))) {
      throw StateError('All driver verification documents are required');
    }
    final paths = <String, String>{};
    for (final type in required) {
      final file = documents[type]!;
      if (file.bytes.isEmpty || file.bytes.length > 10 * 1024 * 1024) {
        throw StateError('حجم المستند غير صالح: $type');
      }
      final extension = file.fileName.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'pdf'].contains(extension)) {
        throw StateError('صيغة المستند غير مدعومة: $type');
      }
      final contentType = extension == 'pdf' ? 'application/pdf' : (extension == 'png' ? 'image/png' : 'image/jpeg');
      final path = '$userId/$type-${DateTime.now().microsecondsSinceEpoch}.$extension';
      await _client.storage.from('driver-verification-documents').uploadBinary(
        path, file.bytes,
        fileOptions: FileOptions(contentType: contentType, upsert: false),
      );
      paths[type] = path;
    }
    await _client.from('driver_verification_documents').upsert({
      'driver_id': userId,
      'national_id_front_path': paths['national_id_front'],
      'national_id_back_path': paths['national_id_back'],
      'criminal_record_path': paths['criminal_record'],
      'phone_ownership_path': paths['phone_ownership'],
      'review_status': 'pending',
    });
  }

  Future<void> applyAsDriver() async {
    await _client.rpc(
      'apply_as_driver',
      params: {
        'p_vehicle_plate': null,
        'p_vehicle_color': null,
      },
    );
  }

  Future<Map<String, dynamic>> currentProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Authentication required');
    final row = await _client
        .from('profiles')
        .select('id, full_name, phone, role, status')
        .eq('id', userId)
        .single();
    return Map<String, dynamic>.from(row);
  }

  Future<List<Map<String, dynamic>>> serviceAreas() async {
    final result = await _client
        .from('service_areas')
        .select('id, name, city')
        .eq('is_active', true)
        .order('city')
        .order('name');
    return (result as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> quoteRide({
    required String pickupAreaId,
    required String destinationAreaId,
  }) async {
    final result = await _client.rpc(
      'quote_ride',
      params: {
        'p_pickup_area_id': pickupAreaId,
        'p_destination_area_id': destinationAreaId,
      },
    );
    if (result is! List || result.isEmpty) {
      throw StateError('لا توجد أجرة معتمدة لهذا المسار حاليًا');
    }
    return Map<String, dynamic>.from(result.first as Map);
  }

  Future<String> requestRide({
    required String pickupAreaId,
    required String destinationAreaId,
    required String pickupLabel,
    required String destinationLabel,
    double? pickupLat,
    double? pickupLng,
    double? destinationLat,
    double? destinationLng,
  }) async {
    final result = await _client.rpc(
      'request_ride',
      params: {
        'p_pickup_area_id': pickupAreaId,
        'p_destination_area_id': destinationAreaId,
        'p_pickup_label': pickupLabel,
        'p_destination_label': destinationLabel,
        'p_pickup_lat': pickupLat,
        'p_pickup_lng': pickupLng,
        'p_destination_lat': destinationLat,
        'p_destination_lng': destinationLng,
      },
    );
    return result as String;
  }

  Future<Map<String, dynamic>> driverDetails() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Authentication required');
    final row = await _client
        .from('drivers')
        .select('approval_status, availability, vehicle_plate, vehicle_color')
        .eq('profile_id', userId)
        .single();
    return Map<String, dynamic>.from(row);
  }

  Future<void> setDriverAvailability(bool online) async {
    await _client.rpc(
      'set_driver_availability',
      params: {'p_online': online},
    );
  }

  Future<void> updateDriverLocation({
    required double latitude,
    required double longitude,
  }) async {
    await _client.rpc(
      'update_driver_location',
      params: {'p_lat': latitude, 'p_lng': longitude},
    );
  }

  Future<List<Map<String, dynamic>>> availableRides() async {
    final result = await _client.rpc('list_available_rides');
    return (result as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }

  Future<void> acceptRide(String rideId) async {
    await _client.rpc(
      'accept_ride',
      params: {'p_ride_id': rideId},
    );
  }

  Future<void> advanceRide({
    required String rideId,
    required String nextStatus,
  }) async {
    await _client.rpc(
      'advance_ride',
      params: {
        'p_ride_id': rideId,
        'p_next_status': nextStatus,
      },
    );
  }

  Future<void> rateRide({
    required String rideId,
    required int score,
    String? comment,
  }) async {
    await _client.rpc(
      'submit_ride_rating',
      params: {
        'p_ride_id': rideId,
        'p_score': score,
        'p_comment': comment,
      },
    );
  }

  Stream<List<Map<String, dynamic>>> watchRide(String rideId) {
    return _client
        .from('rides')
        .stream(primaryKey: ['id'])
        .eq('id', rideId)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList(growable: false));
  }
}
