import 'package:flutter/material.dart';

/// Navigation service for centralized routing
/// Provides clean separation between UI push/pop and navigation logic
/// @author Developer mobile
/// @category services routing
class NavigationService {
  NavigationService._();

  static final NavigationService _instance = NavigationService._();

  /// Singleton instance
  factory NavigationService() => _instance;

  /// Build service for GoRouter or similar router
  /// Example usage:
  /// ```dart
  /// NavigationService().pushReplacementNamed('home');
  /// NavigationService().pushNamed('detail', arg: item);
  /// NavigationService().pop(result);
  /// ```

  /// Navigate to a fresh top of stack (clear history)
  Future<T?> pushReplacement<T>({
    required BuildContext context,
    required Widget page,
  }) async {
    return Navigator.of(context).pushAndRemoveUntil<T>(
      MaterialPageRoute<T>(builder: (_) => page),
      (route) => false,
    );
  }

  /// Navigate to a new route with optional parameters
  Future<T?> pushNamed<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) async {
    return Navigator.of(context).pushNamed<T>(
      routeName,
      arguments: arguments,
    );
  }

  /// Simple page navigation
  Future<T?> push<T>({
    required BuildContext context,
    required Widget destination,
  }) async {
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(
        builder: (context) => destination,
      ),
    );
  }

  /// Navigate back with optional result
  void pop<T>(BuildContext context, [T? result]) {
    Navigator.of(context).pop(result);
  }

  /// Navigate back up N steps in stack
  void popN(BuildContext context, int count) {
    Navigator.of(context).popUntil(
      (route) => count-- <= 0,
    );
  }

  /// Validate that navigation can be performed safely
  bool canPop(BuildContext context) {
    return Navigator.of(context).canPop();
  }
}