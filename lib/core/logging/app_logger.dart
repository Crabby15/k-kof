import 'dart:developer' as developer;

/// Structured runtime logging. Never pass passwords, tokens, or user content.
abstract final class AppLogger {
  static const _name = 'JasaDekat';

  static void info(String message, {String name = 'app'}) =>
      developer.log(message, name: '$_name.$name', level: 800);

  static void warning(String message,
          {String name = 'app', Object? error, StackTrace? stackTrace}) =>
      developer.log(message,
          name: '$_name.$name',
          level: 900,
          error: error,
          stackTrace: stackTrace);

  static void error(String message,
          {String name = 'app', Object? error, StackTrace? stackTrace}) =>
      developer.log(message,
          name: '$_name.$name',
          level: 1000,
          error: error,
          stackTrace: stackTrace);
}
