import 'dart:async';
import 'dart:convert';

import 'package:astros/app.dart';
import 'package:astros/providers/astros_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const people = [
  {'craft': 'ISS', 'name': 'Sunita Williams'},
  {'craft': 'Tiangong', 'name': 'Li Cong'},
  {'craft': 'ISS', 'name': 'Zoë Ångström'},
];

http.Response answer(List<Map<String, String>> people) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'message': 'success',
      'number': people.length,
      'people': people,
    }),
  ),
  200,
);

Future<void> start(
  WidgetTester tester,
  Future<http.Response> Function() respond,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) =>
          AstrosProvider(client: MockClient((_) => respond()))..load(),
      child: const AstrosApp(),
    ),
  );
}

void main() {
  testWidgets('waits, then lists the people and opens one', (tester) async {
    final response = Completer<http.Response>();
    await start(tester, () => response.future);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    response.complete(answer(people));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Zoë Ångström'), findsOneWidget);

    await tester.tap(find.text('Li Cong'));
    await tester.pumpAndSettle();
    expect(find.text('Astronaut'), findsOneWidget);
    expect(find.text('Spacecraft'), findsOneWidget);
    expect(find.text('Tiangong'), findsOneWidget);
  });

  testWidgets('groups the people by spacecraft', (tester) async {
    await start(tester, () async => answer(people));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spacecraft'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Sunita Williams'), findsNothing);

    final picture = tester.widget<Image>(find.byType(Image)).image;
    await tester.runAsync(
      () => precacheImage(picture, tester.element(find.byType(Image))),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('ISS'));
    await tester.pumpAndSettle();
    expect(find.text('Sunita Williams'), findsOneWidget);
    expect(find.text('Li Cong'), findsNothing);
  });

  testWidgets('says when it fails and can try again', (tester) async {
    var works = false;
    await start(
      tester,
      () async => works ? answer(people) : http.Response('no', 500),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't get the list"), findsOneWidget);

    works = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Li Cong'), findsOneWidget);

    // What is there stays when a later try fails.
    works = false;
    await tester.drag(find.text('Li Cong'), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Li Cong'), findsOneWidget);
    expect(find.textContaining("Couldn't refresh"), findsOneWidget);
  });

  testWidgets('says when nobody is there', (tester) async {
    await start(tester, () async => answer([]));
    await tester.pumpAndSettle();
    expect(find.text('Nobody is in space right now.'), findsOneWidget);
  });
}
