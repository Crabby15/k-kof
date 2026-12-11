import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/logging/app_logger.dart';
import '../../booking/domain/booking_request.dart';
import '../domain/service_item.dart';

abstract interface class ServiceRepository {
  Future<List<ServiceItem>> fetchServices();
  Future<void> createBooking(BookingRequest request);
  Future<List<BookingRequest>> fetchBookings();
  Future<void> updateBooking(BookingRequest request);
  Future<void> deleteBooking(String id);
}

/// Supabase-backed repository for the `services` and `bookings` tables.
class SupabaseServiceRepository implements ServiceRepository {
  SupabaseServiceRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ServiceItem>> fetchServices() async {
    final rows = await _client
        .from('services')
        .select('id, category, title, price_label, rating, distance_label')
        .eq('is_active', true)
        .order('title');
    return rows
        .map((row) => ServiceItem(
              id: row['id'] as String,
              category: row['category'] as String,
              title: row['title'] as String,
              priceLabel: row['price_label'] as String,
              rating: (row['rating'] as num).toDouble(),
              distance: row['distance_label'] as String,
            ))
        .toList(growable: false);
  }

  @override
  Future<void> createBooking(BookingRequest request) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Login diperlukan untuk membuat booking.');
    }
    await _client.from('bookings').insert({
      'id': request.id,
      'service_id': request.serviceId,
      'customer_id': user.id,
      'customer_name': request.customerName,
      'scheduled_at': request.scheduledAt.toUtc().toIso8601String(),
      'note': request.note,
      'status': request.status,
      'created_at': request.createdAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<List<BookingRequest>> fetchBookings() async {
    final rows = await _client
        .from('bookings')
        .select(
            'id, service_id, customer_name, scheduled_at, note, status, created_at')
        .order('created_at', ascending: false);
    return rows
        .map((row) => BookingRequest(
              id: row['id'] as String,
              serviceId: row['service_id'] as String,
              customerName: row['customer_name'] as String,
              scheduledAt: DateTime.parse(row['scheduled_at'] as String),
              note: row['note'] as String,
              status: row['status'] as String,
              createdAt: DateTime.parse(row['created_at'] as String),
            ))
        .toList(growable: false);
  }

  @override
  Future<void> updateBooking(BookingRequest request) async {
    await _client.from('bookings').update({
      'scheduled_at': request.scheduledAt.toUtc().toIso8601String(),
      'note': request.note,
      'status': request.status,
    }).eq('id', request.id);
  }

  @override
  Future<void> deleteBooking(String id) async {
    await _client.from('bookings').delete().eq('id', id);
  }
}

/// Local demo repository. Replace with Supabase implementation when configured.
class DemoServiceRepository implements ServiceRepository {
  DemoServiceRepository(
      {List<ServiceItem>? services, SharedPreferences? preferences})
      : _services = services ?? demoServices,
        _preferences = preferences;

  final List<ServiceItem> _services;
  final SharedPreferences? _preferences;
  static const _bookingsKey = 'jasa_dekat.bookings.v1';

  Future<SharedPreferences> get _store async =>
      _preferences ?? await SharedPreferences.getInstance();

  @override
  Future<List<BookingRequest>> fetchBookings() async {
    try {
      final raw = (await _store).getString(_bookingsKey);
      if (raw == null) return [];
      final rows = jsonDecode(raw) as List<dynamic>;
      final bookings = rows
          .map((row) => BookingRequest.fromJson(row as Map<String, dynamic>))
          .toList();
      AppLogger.info('Bookings loaded: ${bookings.length}', name: 'storage');
      return bookings;
    } catch (error, stackTrace) {
      AppLogger.error('Failed to load bookings',
          name: 'storage', error: error, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> _save(List<BookingRequest> rows) async =>
      (await _store).setString(_bookingsKey, encodeBookings(rows));

  @override
  Future<List<ServiceItem>> fetchServices() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    AppLogger.info('Services loaded: ${_services.length}', name: 'services');
    return List.unmodifiable(_services);
  }

  @override
  Future<void> createBooking(BookingRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final rows = await fetchBookings();
    await _save([...rows, request]);
  }

  @override
  Future<void> updateBooking(BookingRequest request) async {
    final rows = await fetchBookings();
    final index = rows.indexWhere((row) => row.id == request.id);
    if (index < 0) throw StateError('Booking tidak ditemukan');
    rows[index] = request;
    await _save(rows);
  }

  @override
  Future<void> deleteBooking(String id) async {
    final rows = await fetchBookings();
    await _save(rows.where((row) => row.id != id).toList());
  }
}

const demoServices = <ServiceItem>[
  ServiceItem(
    id: 'service-laptop',
    category: 'Teknologi',
    title: 'Servis laptop',
    priceLabel: 'Mulai Rp50.000',
    rating: 4.9,
    distance: '2.1 km',
  ),
  ServiceItem(
    id: 'service-tutor',
    category: 'Pendidikan',
    title: 'Guru les privat',
    priceLabel: 'Mulai Rp75.000',
    rating: 4.8,
    distance: '1.4 km',
  ),
  ServiceItem(
    id: 'service-design',
    category: 'Desain',
    title: 'Desain grafis',
    priceLabel: 'Mulai Rp100.000',
    rating: 5.0,
    distance: '3.0 km',
  ),
];
