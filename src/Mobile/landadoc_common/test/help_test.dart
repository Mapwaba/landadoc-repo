import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> openHelp(WidgetTester tester, List<HelpTopic> topics) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: L10n(),
    child: MaterialApp(home: HelpScreen(topics: topics, website: 'https://example.org')),
  ));
}

void main() {
  testWidgets('shows every topic, in French by default', (tester) async {
    await openHelp(tester, patientHelp);
    expect(find.text('Aide'), findsOneWidget);
    expect(find.text('Trouver un médecin'), findsOneWidget);
    expect(find.text('Prendre rendez-vous'), findsOneWidget);
  });

  testWidgets('search ignores accents and opens the matching topics', (tester) async {
    await openHelp(tester, patientHelp);
    await tester.enterText(find.byType(TextField), 'medecin');
    await tester.pumpAndSettle();
    expect(find.text('Trouver un médecin'), findsOneWidget);
    expect(find.text('Votre compte et la sécurité'), findsNothing);
    // opened, so its steps show
    expect(find.textContaining('cherchez par nom, spécialité ou ville'), findsOneWidget);
  });

  testWidgets('says so when nothing matches', (tester) async {
    await openHelp(tester, doctorHelp);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text("Rien dans l'aide ne correspond à votre recherche."), findsOneWidget);
  });
}
