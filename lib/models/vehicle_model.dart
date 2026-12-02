/// Vehicle model representing user's tracked vehicle
/// Includes copyWith for immutable updates
class VehicleModel {
  final int? id;
  final String name;
  final String plate;
  final bool isMotor;
  final String status;
  final Map<String, dynamic>? lastPosition;

  int get batteryLevel => (lastPosition?['battery'] as num?)?.toInt() ?? 92;

  const VehicleModel({
    this.id,
    required this.name,
    required this.plate,
    required this.isMotor,
    this.status = 'connected',
    this.lastPosition,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] as int?,
      name: json['name'] as String? ?? '',
      plate: json['plate'] as String? ?? '',
      isMotor: json['isMotor'] == true || json['is_motor'] == 1,
      status: json['status'] as String? ?? 'connected',
      lastPosition: json['lastPosition'] as Map<String, dynamic>?,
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
  }) {
    return VehicleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      plate: plate ?? this.plate,
      isMotor: isMotor ?? this.isMotor,
      status: status ?? this.status,
      lastPosition: lastPosition ?? this.lastPosition,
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
