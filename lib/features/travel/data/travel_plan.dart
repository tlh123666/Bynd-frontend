import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as zone_data;
import 'package:timezone/timezone.dart' as zone;

class TravelAirport {
  const TravelAirport(this.code, this.city, this.country, this.location);
  final String code, city, country;
  final zone.Location location;

  static Future<List<TravelAirport>>? _catalog;

  static Future<List<TravelAirport>> load() => _catalog ??= _load();

  static Future<List<TravelAirport>> _load() async {
    zone_data.initializeTimeZones();
    final rows =
        jsonDecode(
              await rootBundle.loadString('assets/data/travel-airports.json'),
            )
            as List;
    return [
      for (final (List row) in rows)
        TravelAirport(
          row[0] as String,
          row[1] as String,
          row[2] as String,
          zone.getLocation(row[3] as String),
        ),
    ];
  }

  zone.TZDateTime at(DateTime local) => zone.TZDateTime(
    location,
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
  );
}

class TravelPlan {
  const TravelPlan({
    required this.from,
    required this.to,
    required this.departure,
    required this.arrival,
    required this.returnDeparture,
    required this.returnArrival,
    this.completed = const {},
  });

  final TravelAirport from, to;
  // Each timestamp represents the clock time at its own airport.
  final DateTime departure, arrival;
  final DateTime? returnDeparture, returnArrival;
  final Set<String> completed;

  Duration get timezoneDifference {
    final outbound = from.at(departure);
    final destination = zone.TZDateTime.from(outbound, to.location);
    return destination.timeZoneOffset - outbound.timeZoneOffset;
  }

  Duration get flightTime => to.at(arrival).difference(from.at(departure));

  /// Calendar days until departure. Zero also covers a trip in progress.
  int? homeNoticeDays(DateTime now) {
    final start = from.at(departure);
    if (!now.isBefore(start)) {
      if (returnArrival case final end?) {
        return now.isBefore(from.at(end)) ? 0 : null;
      }
      final end = to.at(arrival);
      final destinationNow = zone.TZDateTime.from(now, to.location);
      return day(destinationNow).isAfter(day(end)) ? null : 0;
    }
    final originNow = zone.TZDateTime.from(now, from.location);
    final days = day(start).difference(day(originNow)).inDays;
    return days <= 3 ? days : null;
  }

  static DateTime day(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  int? get nights => returnDeparture == null
      ? null
      : day(returnDeparture!).difference(day(arrival)).inDays;

  TravelPlan withCompleted(Set<String> value) => TravelPlan(
    from: from,
    to: to,
    departure: departure,
    arrival: arrival,
    returnDeparture: returnDeparture,
    returnArrival: returnArrival,
    completed: value,
  );

  Map<String, Object?> toJson() => {
    'from': from.code,
    'to': to.code,
    'departure': departure.toIso8601String(),
    'arrival': arrival.toIso8601String(),
    'returnDeparture': returnDeparture?.toIso8601String(),
    'returnArrival': returnArrival?.toIso8601String(),
    'completed': completed.toList(),
  };

  factory TravelPlan.fromJson(
    Map<String, dynamic> json,
    List<TravelAirport> airports,
  ) {
    TravelAirport airport(String key) =>
        airports.firstWhere((a) => a.code == json[key]);
    DateTime? date(String key) => DateTime.tryParse(json[key] as String? ?? '');
    return TravelPlan(
      from: airport('from'),
      to: airport('to'),
      departure: date('departure')!,
      arrival: date('arrival')!,
      returnDeparture: date('returnDeparture'),
      returnArrival: date('returnArrival'),
      completed: Set<String>.from(json['completed'] as List? ?? const []),
    );
  }
}

class TravelPlanStore {
  TravelPlanStore(String? userId)
    : _key =
          'travel.plan.v1.${base64Url.encode(utf8.encode(userId == null ? 'guest:' : 'user:$userId'))}';

  final String _key;
  static final revision = ValueNotifier<int>(0);

  Future<TravelPlan?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key);
    if (raw == null) return null;
    final airports = await TravelAirport.load();
    return TravelPlan.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
      airports,
    );
  }

  Future<void> save(TravelPlan? plan) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = plan == null
        ? await preferences.remove(_key)
        : await preferences.setString(_key, jsonEncode(plan.toJson()));
    if (!saved) throw StateError('Unable to save travel plan');
    revision.value++;
  }
}
