// Riverpod providers for dependency injection and state management
// Generated with riverpod_generator

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../core/secure_storage/secure_storage_service.dart';
import '../../services/api_service.dart';
import '../../services/navigation/navigation_service.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';

part 'app_providers.g.dart';

/// Secure storage provider - singleton
@riverpod
SecureStorageService secureStorage(Ref ref) {
  return SecureStorageService();
}

/// Navigation service provider
@riverpod
NavigationService navigationService(Ref ref) {
  return NavigationService();
}

/// API Service provider with dependency on secure storage
@riverpod
ApiService apiService(Ref ref) {
  return ApiService();
}

/// Current user provider - state management for authenticated user
@riverpod
class CurrentUser extends _$CurrentUser {
  @override
  UserModel? build() {
    // Initial state - null until authenticated
    return null;
  }

  /// Set user from login/registration
  void setUser(UserModel user) {
    state = user;
  }

  /// Update user profile
  void updateProfile({
    String? name,
    String? email,
    String? phone,
  }) {
    if (state != null) {
      state = state!.copyWith(
        name: name,
        email: email,
        phone: phone,
      );
    }
  }

  /// Clear user on logout
  void clear() {
    state = null;
  }
}

/// Vehicles provider - state management for vehicle list
@riverpod
class Vehicles extends _$Vehicles {
  @override
  List<VehicleModel> build() {
    return [];
  }

  /// Set vehicles list
  void setVehicles(List<VehicleModel> vehicles) {
    state = vehicles;
  }

  /// Add a new vehicle
  void addVehicle(VehicleModel vehicle) {
    state = [...state, vehicle];
  }

  /// Remove a vehicle
  void removeVehicle(String vehicleId) {
    final id = int.tryParse(vehicleId);
    if (id != null) {
      state = state.where((v) => v.id != id).toList();
    }
  }

  /// Update a vehicle
  void updateVehicle(VehicleModel updatedVehicle) {
    state = state
        .map((v) => v.id == updatedVehicle.id ? updatedVehicle : v)
        .toList();
  }

  /// Clear all vehicles
  void clear() {
    state = [];
  }
}

/// Loading state provider for API calls
@riverpod
class ApiLoading extends _$ApiLoading {
  @override
  Map<String, bool> build() {
    return {};
  }

  void setLoading(String key, bool isLoading) {
    state = {...state, key: isLoading};
  }

  bool isLoading(String key) {
    return state[key] ?? false;
  }

  void clear(String key) {
    final newState = Map<String, bool>.from(state);
    newState.remove(key);
    state = newState;
  }
}

/// Error state provider for API calls
@riverpod
class ApiError extends _$ApiError {
  @override
  Map<String, String?> build() {
    return {};
  }

  void setError(String key, String? error) {
    state = {...state, key: error};
  }

  String? getError(String key) {
    return state[key];
  }

  void clear(String key) {
    final newState = Map<String, String?>.from(state);
    newState.remove(key);
    state = newState;
  }
}