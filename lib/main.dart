import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'dart:ui';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/logging/app_logger.dart';
import 'core/supabase/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (isSupabaseConfigured) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
    AppLogger.info('Supabase initialized', name: 'startup');
  } else {
    AppLogger.warning(
      'Supabase keys are missing; using local demo data',
      name: 'startup',
    );
  }
  AppLogger.info('Application startup', name: 'lifecycle');
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.error(
      'Unhandled Flutter framework error',
      error: details.exception,
      stackTrace: details.stack,
      name: 'framework',
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error(
      'Unhandled platform error',
      error: error,
      stackTrace: stackTrace,
      name: 'runtime',
    );
    return true;
  };
  runZonedGuarded(
    () => runApp(
        const _RuntimeLogging(child: ProviderScope(child: JasaDekatApp()))),
    (error, stackTrace) => AppLogger.error(
      'Unhandled asynchronous error',
      error: error,
      stackTrace: stackTrace,
      name: 'runtime',
    ),
  );
}

class _RuntimeLogging extends StatefulWidget {
  const _RuntimeLogging({required this.child});

  final Widget child;

  @override
  State<_RuntimeLogging> createState() => _RuntimeLoggingState();
}

class _RuntimeLoggingState extends State<_RuntimeLogging>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AppLogger.info('Application lifecycle changed: ${state.name}',
        name: 'lifecycle');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
