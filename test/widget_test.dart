import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kave_cosmic/core/controller/cosmic_controller.dart';
import 'package:kave_cosmic/core/models/cosmic_state.dart';
import 'package:kave_cosmic/main.dart';

void main() {
  testWidgets('Touch controls and sampling rate toggle update state', (
    tester,
  ) async {
    final controller = CosmicController();
    await tester.pumpWidget(
      KaveCosmicApp(controller: controller, enableTelemetryPolling: false),
    );

    // App opens directly on Thermal tab; switch to Touch tab
    expect(find.text('KAVE-THERMALIZED'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Touch'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOUCH ENGINE'), findsOneWidget);
    expect(find.text('Touch Sampling Rate'), findsOneWidget);
    expect(controller.touch.samplingRate, TouchSamplingRate.hz240);

    // Tap 500 Hz selector
    await tester.tap(find.text('500 Hz').first);
    await tester.pumpAndSettle();
    expect(controller.touch.samplingRate, TouchSamplingRate.hz500);

    // Toggle Double Tap to Wake off
    expect(controller.touch.doubleTapToWake, isTrue);
    await tester.tap(find.text('Double Tap to Wake'));
    await tester.pumpAndSettle();
    expect(controller.touch.doubleTapToWake, isFalse);

    // Scroll down to Touch Game and toggle it on
    await tester.ensureVisible(find.text('Touch Game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Touch Game'));
    await tester.pumpAndSettle();
    expect(controller.touch.touchGameEnabled, isTrue);
  });

  testWidgets('Thermal and System tabs render and switch profiles', (
    tester,
  ) async {
    final controller = CosmicController();
    await tester.pumpWidget(
      KaveCosmicApp(controller: controller, enableTelemetryPolling: false),
    );

    // App already opens on Thermal tab
    expect(find.text('Kave Cosmic'), findsWidgets);
    expect(find.text('KAVE-THERMALIZED'), findsOneWidget);

    // Select Pro Gamer profile
    await tester.ensureVisible(find.text('Pro Gamer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pro Gamer'));
    await tester.pumpAndSettle();
    expect(controller.profiler.profile, PerformanceProfile.proGamer);
    expect(controller.profiler.cpuBoostEnabled, isTrue);
    expect(controller.profiler.gpuFreqLockEnabled, isTrue);
    expect(controller.touch.samplingRate, TouchSamplingRate.hz500);

    // Switch to System tab and reset defaults
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('System'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('QUICK PRESETS'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('made by hoshikv · MIT License'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('vendor.hoshikv.cosmic.ICosmic/default'), findsOneWidget);
    expect(find.text('@hoshikv'), findsOneWidget);

    await tester.tap(find.text('Reset All Controls to Defaults'));
    await tester.pumpAndSettle();
    expect(controller.profiler.profile, PerformanceProfile.balanced);
    expect(controller.touch.samplingRate, TouchSamplingRate.hz240);
  });
}
