import '../services/background_alert_service.dart';

/// Vehicle model representing user's tracked vehicle
/// Includes copyWith for immutable updates
class VehicleModel {
  final int? id;
  final String name;
  final String plate;
  final bool isMotor;
  final String status;
  final Map<String, dynamic>? lastPosition;
  final Map<String, dynamic>? telemetry;

  int get batteryLevel => (lastPosition?['battery'] as num?)?.toInt() ?? 0;
  double get speedKmh => (telemetry?['speedKmh'] as num?)?.toDouble() ?? 0.0;
  double get maxSpeedKmh => (telemetry?['maxSpeedKmh'] as num?)?.toDouble() ?? 0.0;
  double get avgSpeedKmh => (telemetry?['avgSpeedKmh'] as num?)?.toDouble() ?? 0.0;
  double get tripDistanceM => (telemetry?['tripDistanceM'] as num?)?.toDouble() ?? 0.0;
  double get odometerKm => (telemetry?['odometerKm'] as num?)?.toDouble() ?? 0.0;
  double get oilKm => (telemetry?['oilKm'] as num?)?.toDouble() ?? 0.0;
  double get oilLimitKm => (telemetry?['oilLimitKm'] as num?)?.toDouble() ?? 2000.0;
  double get oilRemainingKm => (oilLimitKm - oilKm).clamp(0.0, oilLimitKm);
  double get oilProgress => oilLimitKm > 0 ? (oilKm / oilLimitKm).clamp(0.0, 1.0) : 0.0;
  int get satellites => (telemetry?['satellites'] as num?)?.toInt() ?? 0;
  double get hdop => (telemetry?['hdop'] as num?)?.toDouble() ?? 0.0;
  double get altitudeM => (telemetry?['altitudeM'] as num?)?.toDouble() ?? 0.0;
  bool get moving => telemetry?['moving'] == true;
  bool get oilAlert => telemetry?['oilAlert'] == true;
  bool get overspeed => telemetry?['overspeed'] == true;
  double get speedLimitKmh => (telemetry?['speedLimitKmh'] as num?)?.toDouble() ?? 110.0;
  bool get parkingMode => telemetry?['parkingMode'] == true;
  double get parkingDistM => (telemetry?['parkingDistM'] as num?)?.toDouble() ?? 0.0;
  bool get theftAlert => telemetry?['theftAlert'] == true;
  bool get moved40mAlert => theftAlert || parkingDistM >= 40.0;
  bool get mpuOk => telemetry?['mpuOk'] == true;
  bool get crashAlert => telemetry?['crashAlert'] == true;
  bool get shakeAlert {
    return BackgroundAlertService.evaluateShake(
      isOnline: telemetry?['isOnline'] == true || isGpsOnline,
      crashAlert: crashAlert,
      impactG: impactG,
      tiltDeg: tiltDeg,
      speedKmh: speedKmh,
      mpuOk: mpuOk,
      serverShakeFlag: telemetry?['shakeAlert'] == true ||
          telemetry?['vibrationAlert'] == true,
    );
  }
  double get impactG => (telemetry?['impactG'] as num?)?.toDouble() ?? 0.0;
  double get tiltDeg => (telemetry?['tiltDeg'] as num?)?.toDouble() ?? 0.0;
  bool get buzzerOn => telemetry?['buzzerOn'] == true;
  bool get buzzerSilenced => telemetry?['buzzerSilenced'] == true;
  String? get lastTelemetryAt => telemetry?['lastTelemetryAt'] as String?;
  bool get isGpsOnline => status == 'connected' || status == 'searching';
  bool get isGpsFix => status == 'connected';
  String get statusLabel {
    if (status == 'connected') return 'GPS Aktif';
    if (status == 'searching') return 'Cari Satelit';
    return 'Offline';
  }

  const VehicleModel({
    this.id,
    required this.name,
    required this.plate,
    required this.isMotor,
    this.status = 'connected',
    this.lastPosition,
    this.telemetry,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] as int?,
      name: json['name'] as String? ?? '',
      plate: json['plate'] as String? ?? '',
      isMotor: json['isMotor'] == true || json['is_motor'] == 1,
      status: json['status'] as String? ?? 'connected',
      lastPosition: json['lastPosition'] as Map<String, dynamic>?,
      telemetry: json['telemetry'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'plate': plate,
      'isMotor': isMotor,
      'status': status,
      'lastPosition': lastPosition,
      'telemetry': telemetry,
    };
  }

  /// Create a copy with updated fields
  VehicleModel copyWith({
    int? id,
    String? name,
    String? plate,
    bool? isMotor,
    String? status,
    Map<String, dynamic>? lastPosition,
    Map<String, dynamic>? telemetry,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      plate: plate ?? this.plate,
      isMotor: isMotor ?? this.isMotor,
      status: status ?? this.status,
      lastPosition: lastPosition ?? this.lastPosition,
      telemetry: telemetry ?? this.telemetry,
    );
  }

  @override
  String toString() {
    return 'VehicleModel(id: $id, name: $name, plate: $plate)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VehicleModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
