// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Secure storage provider - singleton

@ProviderFor(secureStorage)
final secureStorageProvider = SecureStorageProvider._();

/// Secure storage provider - singleton

final class SecureStorageProvider
    extends
        $FunctionalProvider<
          SecureStorageService,
          SecureStorageService,
          SecureStorageService
        >
    with $Provider<SecureStorageService> {
  /// Secure storage provider - singleton
  SecureStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secureStorageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secureStorageHash();

  @$internal
  @override
  $ProviderElement<SecureStorageService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SecureStorageService create(Ref ref) {
    return secureStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecureStorageService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecureStorageService>(value),
    );
  }
}

String _$secureStorageHash() => r'c032f21d630c1eab845b23a171feca7df6b2844c';

/// Navigation service provider

@ProviderFor(navigationService)
final navigationServiceProvider = NavigationServiceProvider._();

/// Navigation service provider

final class NavigationServiceProvider
    extends
        $FunctionalProvider<
          NavigationService,
          NavigationService,
          NavigationService
        >
    with $Provider<NavigationService> {
  /// Navigation service provider
  NavigationServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'navigationServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$navigationServiceHash();

  @$internal
  @override
  $ProviderElement<NavigationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NavigationService create(Ref ref) {
    return navigationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NavigationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NavigationService>(value),
    );
  }
}

String _$navigationServiceHash() => r'7aa3a928ff02a6149ab847e3fe985a33abd8b01d';

/// API Service provider with dependency on secure storage

@ProviderFor(apiService)
final apiServiceProvider = ApiServiceProvider._();

/// API Service provider with dependency on secure storage

final class ApiServiceProvider
    extends $FunctionalProvider<ApiService, ApiService, ApiService>
    with $Provider<ApiService> {
  /// API Service provider with dependency on secure storage
  ApiServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiServiceHash();

  @$internal
  @override
  $ProviderElement<ApiService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ApiService create(Ref ref) {
    return apiService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApiService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ApiService>(value),
    );
  }
}

String _$apiServiceHash() => r'd76dea2a3d4afd840c19952cd59fe889ce36151d';

/// Current user provider - state management for authenticated user

@ProviderFor(CurrentUser)
final currentUserProvider = CurrentUserProvider._();

/// Current user provider - state management for authenticated user
final class CurrentUserProvider
    extends $NotifierProvider<CurrentUser, UserModel?> {
  /// Current user provider - state management for authenticated user
  CurrentUserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentUserProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentUserHash();

  @$internal
  @override
  CurrentUser create() => CurrentUser();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UserModel? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UserModel?>(value),
    );
  }
}

String _$currentUserHash() => r'088b4d1cbd6b6fe1b2ec913e99e64fa700922d70';

/// Current user provider - state management for authenticated user

abstract class _$CurrentUser extends $Notifier<UserModel?> {
  UserModel? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UserModel?, UserModel?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UserModel?, UserModel?>,
              UserModel?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Vehicles provider - state management for vehicle list

@ProviderFor(Vehicles)
final vehiclesProvider = VehiclesProvider._();

/// Vehicles provider - state management for vehicle list
final class VehiclesProvider
    extends $NotifierProvider<Vehicles, List<VehicleModel>> {
  /// Vehicles provider - state management for vehicle list
  VehiclesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vehiclesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vehiclesHash();

  @$internal
  @override
  Vehicles create() => Vehicles();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VehicleModel> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VehicleModel>>(value),
    );
  }
}

String _$vehiclesHash() => r'60de3bb546ae5a898df97ca60c5c208b1080cbf7';

/// Vehicles provider - state management for vehicle list

abstract class _$Vehicles extends $Notifier<List<VehicleModel>> {
  List<VehicleModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<VehicleModel>, List<VehicleModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VehicleModel>, List<VehicleModel>>,
              List<VehicleModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Loading state provider for API calls

@ProviderFor(ApiLoading)
final apiLoadingProvider = ApiLoadingProvider._();

/// Loading state provider for API calls
final class ApiLoadingProvider
    extends $NotifierProvider<ApiLoading, Map<String, bool>> {
  /// Loading state provider for API calls
  ApiLoadingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiLoadingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiLoadingHash();

  @$internal
  @override
  ApiLoading create() => ApiLoading();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, bool> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, bool>>(value),
    );
  }
}

String _$apiLoadingHash() => r'ca0feffc7a958a8a0f281bfa339c4a9434110c60';

/// Loading state provider for API calls

abstract class _$ApiLoading extends $Notifier<Map<String, bool>> {
  Map<String, bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, bool>, Map<String, bool>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, bool>, Map<String, bool>>,
              Map<String, bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Error state provider for API calls

@ProviderFor(ApiError)
final apiErrorProvider = ApiErrorProvider._();

/// Error state provider for API calls
final class ApiErrorProvider
    extends $NotifierProvider<ApiError, Map<String, String?>> {
  /// Error state provider for API calls
  ApiErrorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiErrorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiErrorHash();

  @$internal
  @override
  ApiError create() => ApiError();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String?>>(value),
    );
  }
}

String _$apiErrorHash() => r'270f31fa6cf606dc50d604d7e3c73504b945e8f6';

/// Error state provider for API calls

abstract class _$ApiError extends $Notifier<Map<String, String?>> {
  Map<String, String?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String?>, Map<String, String?>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String?>, Map<String, String?>>,
              Map<String, String?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
