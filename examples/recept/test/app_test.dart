import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recept/app.dart';
import 'package:recept/content/amounts.dart';
import 'package:recept/content/basket.dart';
import 'package:recept/content/guides.dart';
import 'package:recept/content/recipes.dart';
import 'package:recept/content/types.dart';
import 'package:recept/content/wares.dart';
import 'package:recept/design/components.dart';
import 'package:recept/design/tokens.dart';

/// Starts the app on a screen of [size], and gives its shopping list.
Future<Basket> start(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final basket = Basket();
  await tester.pumpWidget(ReceptApp(basket: basket));
  return basket;
}

Future<void> tapOn(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Finder tab(String name) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(name));

void main() {
  test('amounts are written as in a Swedish recipe', () {
    expect(
      [
        0.25,
        0.5,
        1.0,
        2.5,
        0.99,
        3.75,
        0.3,
        0.05,
        1.125,
        19.5,
        125.4,
      ].map(amountText),
      ['¼', '½', '1', '2½', '1', '3¾', '0,3', '0,05', '1,1', '19½', '125'],
    );
    expect(measure(null, Unit.dl), '');
    expect(measure(2, Unit.piece), '2');
    expect([5, 60, 90, 810].map(timeText), [
      '5 min',
      '1 tim',
      '1 tim 30 min',
      '13 tim 30 min',
    ]);
  });

  test('the shopping list adds up what is the same', () {
    final basket = Basket();
    final buns = recipes['cinnamon_buns']!;
    basket.add(buns, buns.portions * 2);
    final dairy = basket.inAisle(Aisle.dairy);
    final butter = dairy.singleWhere((need) => need.ware == wares['butter']);
    expect(butter.amount, 300); // in the dough and in the filling, twice

    basket.toggle(butter);
    basket.add(recipes['sticky_cake']!, 8);
    expect(
      (butter.amount, butter.bought),
      (100, false),
    ); // the first 300 are at home

    basket.clear();
    expect(basket.isEmpty, isTrue);
  });

  testWidgets('a recipe follows how many will eat', (tester) async {
    await start(tester);
    await tapOn(tester, find.text('Pannkakor'));
    expect(find.text('4 portioner'), findsOneWidget);
    expect(find.text('2½ dl'), findsOneWidget);
    for (var k = 0; k < 4; k++) {
      await tapOn(tester, find.bySemanticsLabel('Fler'));
    }
    expect(find.text('8 portioner'), findsOneWidget);
    expect(find.text('5 dl'), findsOneWidget);
  });

  testWidgets('a step leads to the page that shows how, and back to a recipe', (
    tester,
  ) async {
    await start(tester);
    await tapOn(tester, find.text('Köttbullar'));
    await tapOn(tester, find.text('Så hackar du lök'));
    expect(find.textContaining('fingertopparna'), findsOneWidget);
    await tapOn(tester, find.text('Ärtsoppa'));
    expect(find.text('13 tim 50 min'), findsOneWidget);
  });

  testWidgets('what a recipe needs goes on the shopping list', (tester) async {
    await start(tester);
    await tester.tap(tab('Inköp'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Listan är tom'), findsOneWidget);

    await tester.tap(tab('Recept'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Ärtsoppa'));
    await tapOn(tester, find.text('Lägg på inköpslistan'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(tab('Inköp'));
    await tester.pumpAndSettle();
    expect(find.text('gula lökar'), findsOneWidget);
    expect(find.text('Kött och chark'), findsOneWidget);
    expect(find.text('Mejeri'), findsNothing);
  });

  testWidgets('recipes can be chosen by course', (tester) async {
    await start(tester);
    await tapOn(tester, find.text('Fika'));
    expect(find.text('Kladdkaka'), findsOneWidget);
    expect(find.text('Köttbullar'), findsNothing);
  });

  for (final size in const [Size(320, 568), Size(834, 1194)]) {
    testWidgets(
      'everything has room at ${size.width.round()} points, also with large text',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final basket = await start(tester, size: size);
        basket.add(recipes['cinnamon_buns']!, 20);
        for (final name in ['Så gör du', 'Inköp', 'Formspråk', 'Recept']) {
          await tester.tap(tab(name));
          await tester.pumpAndSettle();
        }
        for (final article in [...recipes.values, ...guides.values]) {
          await tester.tap(tab(article is Recipe ? 'Recept' : 'Så gör du'));
          await tester.pumpAndSettle();
          await tapOn(tester, find.text(article.title).first);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
      },
    );
  }

  for (final (name, colors) in [
    ('light', AppColors.light),
    ('dark', AppColors.dark),
  ]) {
    test('text can be read on what it is on, in the $name mode', () {
      for (final (ink, ground, what) in [
        (colors.ink, colors.paper, 'ink on paper'),
        (colors.ink, colors.raised, 'ink on raised'),
        (colors.soft, colors.paper, 'soft on paper'),
        (colors.soft, colors.raised, 'soft on raised'),
        ...usedTogether(colors),
      ]) {
        final light = [ink.computeLuminance(), ground.computeLuminance()]
          ..sort();
        final contrast = (light[1] + 0.05) / (light[0] + 0.05);
        expect(
          contrast,
          greaterThanOrEqualTo(4.5),
          reason: '$what has ${contrast.toStringAsFixed(1)}',
        );
      }
    });
  }
}
