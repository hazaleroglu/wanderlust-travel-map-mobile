import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/app.dart';
import 'package:wanderlust_mobile/core/telemetry/app_telemetry.dart';

void main() {
  final telemetry = HttpAppTelemetry();
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        unawaited(
          telemetry.capture(
            details.exception,
            details.stack ?? StackTrace.current,
          ),
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        unawaited(telemetry.capture(error, stack));
        return true;
      };
      runApp(const ProviderScope(child: WanderlustApp()));
    },
    (error, stack) => unawaited(telemetry.capture(error, stack)),
  );
}
