import 'dart:async';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import 'local_activity_session_store.dart';

/// Uploads finished local records as an idempotent backend outbox.
class ActivityWorkoutUploadService {
  static Future<void> _syncQueue = Future.value();

  ActivityWorkoutUploadService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  final ApiClient _client;

  /// Refreshes the authoritative exercise/set snapshot before opening the
  /// editor for a workout that has already reached the backend.
  Future<Map<String, dynamic>?> refreshSessionDetails(
    String? ownerUserId,
    Map<String, dynamic> session,
  ) => _exclusiveResult<Map<String, dynamic>?>(() async {
    if (ownerUserId == null || ownerUserId.isEmpty) return null;
    final remoteId = session['remoteWorkoutId'];
    final requestId = session['clientRequestId'] ?? session['sessionId'];
    final token = AuthSession.instance.accessToken;
    if (remoteId is! String ||
        remoteId.isEmpty ||
        requestId is! String ||
        requestId.isEmpty ||
        token == null ||
        token.isEmpty) {
      return null;
    }
    final store = LocalActivitySessionStore(ownerUserId);
    final rows = await store.load();
    final matches = rows.where(
      (row) =>
          row['clientRequestId'] == requestId || row['sessionId'] == requestId,
    );
    if (matches.length != 1) return null;
    final current = matches.single;
    final data = await _client.request(
      'GET',
      ApiEndpoints.workout(remoteId),
      expectedAccessToken: token,
    );
    final rawWorkout = data['workout'];
    if (rawWorkout is! Map) return null;
    final next = <String, Object?>{
      ...current,
      'workout': Map<String, dynamic>.from(rawWorkout),
      if (data['completedSets'] is int)
        'completedSets': data['completedSets'] as int,
      if (data['activityProgress'] is Map)
        'activityProgress': Map<String, dynamic>.from(
          data['activityProgress'] as Map,
        ),
      if (data['effort'] is int) 'effort': data['effort'] as int,
    };
    await store.update(current, next);
    return Map<String, dynamic>.from(next);
  });

  Future<void> syncPending(String? ownerUserId) async {
    final token = AuthSession.instance.accessToken;
    if (ownerUserId == null || ownerUserId.isEmpty || token == null) return;
    await _exclusive(() async {
      if (AuthSession.instance.accessToken != token) return;
      final store = LocalActivitySessionStore(ownerUserId);
      final sessions = await store.load();
      for (final session in sessions) {
        if (AuthSession.instance.accessToken != token) return;
        if (session['schemaVersion'] == 2 &&
            session['syncStatus'] != 'uploaded') {
          await _uploadOne(store, session, token);
        }
      }
    });
  }

  Future<void> syncOne(
    String? ownerUserId,
    Map<String, dynamic> session,
  ) async {
    final token = AuthSession.instance.accessToken;
    if (ownerUserId == null || ownerUserId.isEmpty || token == null) return;
    await _exclusive(() async {
      if (AuthSession.instance.accessToken != token) return;
      final store = LocalActivitySessionStore(ownerUserId);
      final requestId = session['clientRequestId'] ?? session['sessionId'];
      final rows = await store.load();
      final saved = rows.where(
        (row) =>
            row['clientRequestId'] == requestId ||
            row['sessionId'] == requestId,
      );
      if (saved.length == 1 &&
          saved.single['syncStatus'] != 'uploaded' &&
          AuthSession.instance.accessToken == token) {
        await _uploadOne(store, saved.single, token);
      }
    });
  }

  /// Applies the saved-activity editor to the local outbox and, when the
  /// record already exists remotely, replaces its editable backend snapshot.
  Future<void> updateSession(
    String? ownerUserId,
    Map<String, dynamic> original,
    Map<String, Object?> next,
  ) async {
    await _exclusive(() async {
      if (ownerUserId != null && ownerUserId.isEmpty) {
        throw StateError('Activity owner is unavailable');
      }
      final store = LocalActivitySessionStore(ownerUserId);
      final requestIdValue =
          original['clientRequestId'] ?? original['sessionId'];
      if (requestIdValue is! String || requestIdValue.isEmpty) {
        throw StateError('Activity request ID is unavailable');
      }
      final requestId = requestIdValue;
      final rows = await store.load();
      final matches = rows.where(
        (row) =>
            row['clientRequestId'] == requestId ||
            row['sessionId'] == requestId,
      );
      if (matches.length != 1) {
        throw StateError('Activity record is unavailable');
      }
      final current = matches.single;
      final remoteId = current['remoteWorkoutId'];
      final token = AuthSession.instance.accessToken;
      if (remoteId is String && remoteId.isNotEmpty) {
        if (ownerUserId == null) {
          throw StateError('Activity owner is unavailable');
        }
        if (token == null || token.isEmpty) {
          throw StateError('Authentication is required');
        }
        final data = await _client.request(
          'PUT',
          ApiEndpoints.workout(remoteId),
          expectedAccessToken: token,
          body: _editableBody(next, requestId),
        );
        next.addAll(_serverComputedWorkoutFields(data));
        next['syncStatus'] = 'uploaded';
        next['remoteWorkoutId'] = remoteId;
        next['syncUpdatedAt'] = DateTime.now().toUtc().toIso8601String();
        next['syncError'] = null;
        if (data['updatedAt'] is String) {
          next['remoteUpdatedAt'] = data['updatedAt'];
        }
      } else {
        // Not uploaded yet: update the queued snapshot so the first POST
        // contains the edited data and retains the original idempotency key.
        next['syncStatus'] = current['syncStatus'] ?? 'pending';
        next['remoteWorkoutId'] = null;
      }
      await store.update(current, next);
    });
    if (ownerUserId != null && next['remoteWorkoutId'] == null) {
      await syncOne(ownerUserId, Map<String, dynamic>.from(next));
    }
  }

  /// Deletes a saved record remotely before removing its local snapshot. The
  /// upload queue is shared with sync operations so an in-flight upload cannot
  /// race and recreate a record while it is being deleted.
  Future<void> deleteSession(
    String? ownerUserId,
    Map<String, dynamic> session,
  ) => _exclusive(() async {
    if (ownerUserId != null && ownerUserId.isEmpty) {
      throw StateError('Activity owner is unavailable');
    }
    final requestId = session['clientRequestId'] ?? session['sessionId'];
    if (requestId is! String || requestId.isEmpty) {
      throw StateError('Activity request ID is unavailable');
    }
    final store = LocalActivitySessionStore(ownerUserId);
    final rows = await store.load();
    final matches = rows.where(
      (row) =>
          row['clientRequestId'] == requestId || row['sessionId'] == requestId,
    );
    if (matches.length != 1) {
      throw StateError('Activity record is unavailable or ambiguous');
    }
    var current = matches.single;
    var remoteId = current['remoteWorkoutId'];
    final attempts = current['syncAttempts'] is int
        ? current['syncAttempts'] as int
        : 0;
    if ((remoteId is! String || remoteId.isEmpty) && attempts > 0) {
      // A previous POST may have reached the server even if its response was
      // lost. Retry with the same idempotency key first so deletion can target
      // the canonical remote row instead of orphaning it.
      final token = AuthSession.instance.accessToken;
      if (token == null || token.isEmpty) {
        throw StateError('Authentication is required to resolve the upload');
      }
      await _uploadOne(store, current, token);
      final refreshedRows = await store.load();
      final refreshedMatches = refreshedRows.where(
        (row) =>
            row['clientRequestId'] == requestId ||
            row['sessionId'] == requestId,
      );
      if (refreshedMatches.length != 1) {
        throw StateError('Activity record is unavailable or ambiguous');
      }
      current = refreshedMatches.single;
      remoteId = current['remoteWorkoutId'];
      if (remoteId is! String || remoteId.isEmpty) {
        throw StateError(
          'Unable to verify the remote activity before deletion',
        );
      }
    }
    if (remoteId is String && remoteId.isNotEmpty) {
      if (ownerUserId == null) {
        throw StateError('Activity owner is unavailable');
      }
      final token = AuthSession.instance.accessToken;
      if (token == null || token.isEmpty) {
        throw StateError('Authentication is required');
      }
      await _client.request(
        'DELETE',
        ApiEndpoints.workout(remoteId),
        expectedAccessToken: token,
      );
    }
    await store.delete(current);
  });

  Future<void> _exclusive(Future<void> Function() task) {
    final result = _syncQueue.then((_) => task());
    _syncQueue = result.catchError((Object _) {});
    return result;
  }

  Future<T> _exclusiveResult<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    final result = _syncQueue.then((_) async {
      try {
        completer.complete(await task());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    _syncQueue = result;
    return completer.future;
  }

  /// Updates a server-only history record using the complete detail snapshot.
  /// The local outbox path remains responsible for records created on this
  /// device; this path supports records opened on a second device.
  Future<void> updateRemoteSession(
    String? ownerUserId,
    Map<String, dynamic> original,
    Map<String, Object?> next,
  ) => _exclusive(() async {
    if (ownerUserId == null || ownerUserId.isEmpty) {
      throw StateError('Activity owner is unavailable');
    }
    final remoteId = original['remoteWorkoutId'];
    final requestId = original['clientRequestId'];
    if (remoteId is! String ||
        remoteId.isEmpty ||
        requestId is! String ||
        requestId.isEmpty) {
      throw StateError('Remote activity identifiers are unavailable');
    }
    final token = AuthSession.instance.accessToken;
    if (token == null || token.isEmpty) {
      throw StateError('Authentication is required');
    }
    final data = await _client.request(
      'PUT',
      ApiEndpoints.workout(remoteId),
      expectedAccessToken: token,
      body: _editableBody(Map<String, dynamic>.from(next), requestId),
    );
    for (final key in [
      'startAt',
      'endAt',
      'activityId',
      'timezone',
      'durationMilliseconds',
      'avgHeartRate',
      'maxHeartRate',
      'minHeartRate',
      'hrSampleCount',
      'hrCoveredSeconds',
      'hrQuality',
      'gpsQuality',
      'calories',
      'distanceMeters',
      'avgPaceSecondsPerKm',
      'avgSpeedMps',
      'elevationGainMeters',
      'zoneModel',
      'hrMaxUsed',
      'hrRestingUsed',
      'zoneBoundsUsed',
      'algorithmVersion',
      'computedAt',
      'hasRoute',
      'segments',
      'effort',
      'activityProgress',
      'completedSets',
      'workout',
    ]) {
      if (data.containsKey(key)) next[key] = data[key];
    }
    next.addAll(_serverComputedWorkoutFields(data));
    if (data['startAt'] is String) next['startedAt'] = data['startAt'];
    if (data['endAt'] is String) next['endedAt'] = data['endAt'];
    next['syncStatus'] = 'uploaded';
    next['remoteWorkoutId'] = remoteId;
    next['remoteOnly'] = true;
    next['syncUpdatedAt'] = DateTime.now().toUtc().toIso8601String();
    if (data['updatedAt'] is String) {
      next['remoteUpdatedAt'] = data['updatedAt'];
    }
  });

  /// Deletes a server-only history record without requiring a local outbox row.
  Future<void> deleteRemoteSession(
    String? ownerUserId,
    Map<String, dynamic> session,
  ) => _exclusive(() async {
    if (ownerUserId == null || ownerUserId.isEmpty) {
      throw StateError('Activity owner is unavailable');
    }
    final remoteId = session['remoteWorkoutId'];
    if (remoteId is! String || remoteId.isEmpty) {
      throw StateError('Remote activity ID is unavailable');
    }
    final token = AuthSession.instance.accessToken;
    if (token == null || token.isEmpty) {
      throw StateError('Authentication is required');
    }
    await _client.request(
      'DELETE',
      ApiEndpoints.workout(remoteId),
      expectedAccessToken: token,
    );
    await LocalActivitySessionStore(ownerUserId).removeUploadedCopy(remoteId);
  });

  Future<void> _uploadOne(
    LocalActivitySessionStore store,
    Map<String, dynamic> original,
    String token,
  ) async {
    final requestId = original['clientRequestId'];
    final startAt = original['startedAt'];
    final endAt = original['endedAt'];
    final activityId = original['activityId'];
    final rawSegments = original['segments'];
    if (requestId is! String ||
        startAt is! String ||
        endAt is! String ||
        activityId is! String ||
        rawSegments is! List ||
        rawSegments.isEmpty) {
      await _markFailed(store, original, 'Workout record is incomplete.');
      return;
    }

    final attempts = original['syncAttempts'] is int
        ? original['syncAttempts'] as int
        : 0;
    final uploading = <String, Object?>{
      ...original,
      'syncStatus': 'uploading',
      'syncAttempts': attempts + 1,
      'syncUpdatedAt': DateTime.now().toUtc().toIso8601String(),
      'syncError': null,
    };
    await store.update(original, uploading);
    try {
      final segments = rawSegments
          .whereType<Map>()
          .map(
            (segment) => <String, Object?>{
              'index': segment['index'],
              'startAt': segment['startAt'],
              'endAt': segment['endAt'],
              'startReason': segment['startReason'],
              'endReason': segment['endReason'],
            },
          )
          .toList();
      final routePoints = _routePoints(original['routeSegments'], segments);
      final rawDistance = original['distanceMeters'];
      final distance = rawDistance is num ? rawDistance.round() : null;
      final effort = original['effort'];
      final completedSets = original['completedSets'];
      final deviceSerialValue = original['heartRateDeviceSerial'];
      final deviceSerial =
          deviceSerialValue is String && deviceSerialValue.trim().isNotEmpty
          ? deviceSerialValue.trim()
          : null;
      final heartRateSamples = deviceSerial == null
          ? const <Map<String, Object?>>[]
          : _heartRateSamples(original['heartRateSamples']);
      final data = await _client.request(
        'POST',
        ApiEndpoints.workouts,
        expectedAccessToken: token,
        body: {
          'schemaVersion': 2,
          'clientRequestId': requestId,
          'activityId': activityId,
          'startAt': startAt,
          'endAt': endAt,
          'durationMilliseconds': original['durationMilliseconds'],
          'timezone': original['timezone'],
          'source': original['source'] == 'manual' ? 'manual' : 'app',
          'distanceMeters': ?distance,
          if (distance != null) 'distanceSource': _distanceSource(original),
          if (effort is int) 'effort': effort,
          if (completedSets is int) 'completedSets': completedSets,
          if (original['workout'] is Map) 'workout': original['workout'],
          if (original['activityProgress'] is Map)
            'activityProgress': original['activityProgress'],
          if (heartRateSamples.isNotEmpty) 'samples': heartRateSamples,
          if (heartRateSamples.isNotEmpty) 'deviceSerial': deviceSerial,
          'segments': segments,
          'routePoints': routePoints,
        },
      );
      final uploaded = <String, Object?>{
        ...uploading,
        ..._serverComputedWorkoutFields(data),
        'syncStatus': 'uploaded',
        'remoteWorkoutId': data['id'],
        'syncUpdatedAt': DateTime.now().toUtc().toIso8601String(),
        'syncError': null,
      };
      await store.update(uploading, uploaded);
    } catch (error) {
      await _markFailed(store, uploading, '$error');
    }
  }

  /// Keep server-computed metrics in the local snapshot shown by history.
  /// The local outbox remains the source for the exercise list, while derived
  /// values such as strength volume and activity load come from the API.
  Map<String, Object?> _serverComputedWorkoutFields(Map<String, dynamic> data) {
    const fields = <String>[
      'durationSeconds',
      'elapsedSeconds',
      'activeSeconds',
      'pausedSeconds',
      'timingQuality',
      'load',
      'calories',
      'calorieSource',
      'distanceMeters',
      'distanceSource',
      'steps',
      'avgPaceSecondsPerKm',
      'avgSpeedMps',
      'elevationGainMeters',
      'avgHeartRate',
      'maxHeartRate',
      'minHeartRate',
      'hrSampleCount',
      'heartRatePreview',
      'hasRoute',
      'hrCoveredSeconds',
      'hrQuality',
      'zones',
      'gpsQuality',
      'dataQuality',
      'completedSets',
      'strengthVolumeKgReps',
      'effort',
    ];
    return <String, Object?>{
      for (final field in fields)
        if (data.containsKey(field)) field: data[field],
      if (data['hrSampleCount'] == 0) 'heartRatePreview': null,
    };
  }

  Map<String, Object?> _editableBody(
    Map<String, Object?> session,
    String requestId,
  ) {
    final rawSegments = session['segments'];
    if (rawSegments is! List || rawSegments.isEmpty) {
      throw StateError('Workout record is missing active segments');
    }
    final segments = rawSegments
        .whereType<Map>()
        .map(
          (segment) => <String, Object?>{
            'index': segment['index'],
            'startAt': segment['startAt'],
            'endAt': segment['endAt'],
            'startReason': segment['startReason'],
            'endReason': segment['endReason'],
          },
        )
        .toList();
    final distance = session['distanceMeters'];
    final rawDistance = distance is num ? distance.round() : null;
    final deviceSerialValue = session['heartRateDeviceSerial'];
    final deviceSerial =
        deviceSerialValue is String && deviceSerialValue.trim().isNotEmpty
        ? deviceSerialValue.trim()
        : null;
    final rawSamples = session['heartRateSamples'];
    final heartRateSamples = deviceSerial == null
        ? const <Map<String, Object?>>[]
        : _heartRateSamples(rawSamples);
    return {
      'schemaVersion': 2,
      'clientRequestId': requestId,
      'activityId': session['activityId'],
      'startAt': session['startedAt'],
      'endAt': session['endedAt'],
      'timezone': session['timezone'],
      'durationMilliseconds': session['durationMilliseconds'],
      'distanceMeters': ?rawDistance,
      if (rawDistance != null) 'distanceSource': _distanceSource(session),
      if (session['effort'] is int) 'effort': session['effort'],
      if (session['completedSets'] is int)
        'completedSets': session['completedSets'],
      if (session['workout'] is Map) 'workout': session['workout'],
      if (session['activityProgress'] is Map)
        'activityProgress': session['activityProgress'],
      // An empty array explicitly deletes stored samples. Never send a partial replacement.
      if (rawSamples is List && rawSamples.length == heartRateSamples.length)
        'samples': heartRateSamples,
      if (heartRateSamples.isNotEmpty) 'deviceSerial': deviceSerial,
      'segments': segments,
      'routePoints': _routePoints(session['routeSegments'], segments),
    };
  }

  List<Map<String, Object?>> _heartRateSamples(Object? value) {
    if (value is! List) return const [];
    final samples = <Map<String, Object?>>[];
    for (final item in value.whereType<Map>()) {
      final measuredAt = item['measuredAt'];
      final bpm = item['bpm'];
      if (measuredAt is! String ||
          DateTime.tryParse(measuredAt) == null ||
          bpm is! num ||
          !bpm.isFinite ||
          bpm < 20 ||
          bpm > 250) {
        continue;
      }
      samples.add({'measuredAt': measuredAt, 'bpm': bpm.round()});
    }
    return samples;
  }

  String _distanceSource(Map<String, dynamic> session) =>
      session['source'] == 'manual' || session['distanceSource'] == 'manual'
      ? 'manual'
      : 'gps';

  List<Map<String, Object?>> _routePoints(
    Object? rawRouteSegments,
    List<Map<String, Object?>> timingSegments,
  ) {
    if (rawRouteSegments is! List) return const [];
    final points = <Map<String, Object?>>[];
    for (var partIndex = 0; partIndex < rawRouteSegments.length; partIndex++) {
      final part = rawRouteSegments[partIndex];
      if (part is! List) continue;
      for (final raw in part) {
        if (raw is! Map) continue;
        final timestamp = raw['timestamp'];
        if (timestamp is! String) continue;
        final at = DateTime.tryParse(timestamp)?.toUtc();
        if (at == null) continue;
        final owner = timingSegments.indexWhere((segment) {
          final start = DateTime.tryParse('${segment['startAt']}')?.toUtc();
          final end = DateTime.tryParse('${segment['endAt']}')?.toUtc();
          return start != null &&
              end != null &&
              !at.isBefore(start) &&
              at.isBefore(end);
        });
        if (owner < 0) continue;
        points.add({
          'seq': points.length,
          'segmentIndex': owner,
          'routePartIndex': partIndex,
          'recordedAt': timestamp,
          'latitude': raw['latitude'],
          'longitude': raw['longitude'],
          if (raw['accuracyMeters'] is num)
            'accuracyMeters': raw['accuracyMeters'],
          if (raw['altitudeMeters'] is num)
            'altitudeMeters': raw['altitudeMeters'],
          if (raw['speedMetersPerSecond'] is num)
            'speedMps': raw['speedMetersPerSecond'],
        });
      }
    }
    return points;
  }

  Future<void> _markFailed(
    LocalActivitySessionStore store,
    Map<String, dynamic> current,
    String message,
  ) async {
    await store.update(current, {
      ...current,
      'syncStatus': 'failed',
      'syncUpdatedAt': DateTime.now().toUtc().toIso8601String(),
      'syncError': message,
    });
  }
}
