import 'package:flutter/material.dart';
import 'package:flutter_hbb/mobile/widgets/ouverture.dart';
import 'package:flutter_test/flutter_test.dart';

final _scene = find.descendant(of: find.byType(Ouverture), matching: find.byType(ColoredBox));

Widget _app({bool calme = false, VoidCallback? appui}) => MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: calme),
          child: Stack(children: [
            Positioned.fill(child: TextButton(onPressed: appui ?? () {}, child: const Text('accueil'))),
            const Positioned.fill(child: Ouverture()),
          ]),
        ),
      ),
    );

void main() {
  setUp(Ouverture.remettre);

  testWidgets("l'accueil est monté dessous et l'ouverture se retire seule", (t) async {
    await t.pumpWidget(_app());
    expect(find.text('accueil'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1000));
    expect(_scene, findsOneWidget);
    await t.pump(const Duration(milliseconds: 1100));
    await t.pump();
    expect(_scene, findsNothing);
  });

  testWidgets('un doigt la retire sans déclencher le bouton caché dessous', (t) async {
    var appuis = 0;
    await t.pumpWidget(_app(appui: () => appuis++));
    await t.pump(const Duration(milliseconds: 300));
    await t.tapAt(const Offset(400, 300));
    await t.pump();
    expect(_scene, findsNothing);
    expect(appuis, 0);
    await t.tapAt(const Offset(400, 300));
    expect(appuis, 1);
  });

  testWidgets('une assistance en cours la retire aussitôt', (t) async {
    await t.pumpWidget(_app());
    await t.pump(const Duration(milliseconds: 100));
    Ouverture.retirer();
    await t.pump();
    expect(_scene, findsNothing);
  });

  testWidgets('une seule fois par démarrage', (t) async {
    Ouverture.retirer();
    await t.pumpWidget(_app());
    expect(_scene, findsNothing);
  });

  testWidgets('animations coupées : image fixe, plus courte', (t) async {
    await t.pumpWidget(_app(calme: true));
    await t.pump(const Duration(milliseconds: 800));
    expect(_scene, findsOneWidget);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump();
    expect(_scene, findsNothing);
  });
}
