import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpaths/app.dart';
import 'package:pawpaths/core/di/injection.dart';

import 'helpers.dart';

void main() {
  late FakeLocationSource source;

  setUp(() {
    mockHydratedStorage();
    source = FakeLocationSource();
    setupDependencies(locationOverride: source, showMapTiles: false);
  });

  Future<void> pumpApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PawPathsApp());
    await tester.pumpAndSettle();
  }

  testWidgets('phone layout: map page with three tabs', (tester) async {
    await pumpApp(tester, const Size(400, 860));

    expect(find.text('Track'), findsOneWidget);
    expect(find.text('Pets'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.byKey(const Key('start-tracking')), findsOneWidget);
    expect(find.text('LIVE GEOFENCE MONITOR'), findsNothing);
  });

  testWidgets('start then stop tracking subscribes to the source', (
    tester,
  ) async {
    await pumpApp(tester, const Size(400, 860));

    await tester.tap(find.byKey(const Key('start-tracking')));
    await tester.pump();
    expect(source.watchCalls, 1);

    source.emit(fixAt(20, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('stop-tracking')), findsOneWidget);

    await tester.tap(find.byKey(const Key('stop-tracking')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-tracking')), findsOneWidget);
  });

  testWidgets('pets page lists seed pets and adds a new one', (tester) async {
    await pumpApp(tester, const Size(400, 860));

    await tester.tap(find.text('Pets'));
    await tester.pumpAndSettle();
    expect(find.text('Kuma'), findsOneWidget);
    expect(find.text('Pepper'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-pet')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pet-name')), 'Nori');
    await tester.enterText(find.byKey(const Key('pet-age')), '2');
    await tester.tap(find.byKey(const Key('pet-save')));
    await tester.pumpAndSettle();

    expect(find.text('Nori'), findsOneWidget);
  });

  testWidgets('pet form rejects an empty name', (tester) async {
    await pumpApp(tester, const Size(400, 860));

    await tester.tap(find.text('Pets'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-pet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pet-save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pet-save')), findsOneWidget);
  });

  testWidgets('activity page shows the empty state', (tester) async {
    await pumpApp(tester, const Size(400, 860));

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Go to map'), findsOneWidget);
  });

  testWidgets('desktop layout frames the phone between two panels', (
    tester,
  ) async {
    await pumpApp(tester, const Size(1440, 900));

    expect(find.text('LIVE GEOFENCE MONITOR'), findsOneWidget);
    expect(find.text('B.SC. RESEARCH · REBUILT IN FLUTTER'), findsOneWidget);
    expect(find.byKey(const Key('start-tracking')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet layout keeps the phone and one column', (tester) async {
    await pumpApp(tester, const Size(1100, 900));

    expect(find.text('LIVE GEOFENCE MONITOR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop quick scenarios trigger escape, radius, and speed', (
    tester,
  ) async {
    await pumpApp(tester, const Size(1440, 900));

    // Cycle playback speed from the monitor badge (x4 -> x10)
    expect(find.text('×4 speed'), findsOneWidget);
    await tester.tap(find.byKey(const Key('monitor-playback-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('×10 speed'), findsOneWidget);

    // Quick zone radius preset (200 m -> 500 m)
    await tester.tap(find.byKey(const Key('scenario-radius-500')));
    await tester.pumpAndSettle();
    expect(find.text('Zone 500 m'), findsOneWidget);

    // 1-click Trigger Geofence Escape starts tracking and asks source to escape
    await tester.tap(find.byKey(const Key('scenario-escape')));
    await tester.pump();
    expect(source.watchCalls, 1);
    expect(source.escape, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
