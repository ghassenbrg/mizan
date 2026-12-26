import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:mizan/main.dart';
import 'package:mizan/controller.dart';
import 'package:mizan/data/store.dart';
import 'package:mizan/domain/models.dart';
import 'package:mizan/domain/values.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  testWidgets(
    'Offline first run, manual prices, payment, restart and second anniversary',
    (tester) async {
      final name = 'test-${uid()}';
      final db = await Journal.open(name);
      final c = Controller(db, Profile(), frozen: '2026-12-26');
      await c.open(name);
      await tester.pumpWidget(Mizan(c));
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        for (int i = 0; i < 120 && find.text(text).evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          find.text(text),
          findsWidgets,
          reason: 'Waiting for $text after secure storage',
        );
        // A real keyboard may still be sliding in and would cover the button.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 700));
        final finder = find.text(text).last;
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pump();
        for (int i = 0; i < 120 && c.busy; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpAndSettle();
      }

      await tap('Use recommended settings');
      await tap('Add account');
      await tester.enterText(find.byType(TextField).first, 'Example');
      await tester.enterText(find.byType(TextField).last, '2500000');
      await tap('Save');
      await tap('Add a price');
      await tester.enterText(find.byType(TextField).first, '20000');
      await tap('Save');
      await tap('Review calculation');
      await tap('Save');
      expect(c.p.ready, isTrue);
      expect(c.result.now.net, q('2500000'));
      final first = c.result.next!;
      final next = Controller(db, Profile(), frozen: first);
      await next.open(name);
      final draft = next.p.copy();
      draft.prices.add(draft.prices.first.edit({'date': first, 'id': 'next'}));
      draft.events.add(
        Entry(id: 'verified', date: first, period: c.date, type: 'Confirm'),
      );
      await next.save(draft, 'Review');
      final a = next.result.assessments.single;
      expect(a.amount, '62500');
      await next.payment(
        Entry(
          id: 'payment',
          date: first,
          type: 'Zakat payment',
          amount: '50000',
          unit: 'JPY',
          link: a.id,
          credit: '50000',
        ),
        next.revision,
      );
      final second = next.result.next!;
      await tester.pumpWidget(const SizedBox.shrink());
      await db.db.close();
      final reopened = await Journal.open(name);
      final last = Controller(reopened, Profile(), frozen: second);
      await last.open(name);
      final updated = last.p.copy();
      updated.prices.add(
        updated.prices.first.edit({'date': second, 'id': 'second'}),
      );
      updated.events.add(
        Entry(id: 'verified2', date: second, period: first, type: 'Confirm'),
      );
      await last.save(updated, 'Review');
      expect(last.result.assessments.length, 2);
      expect(last.result.outstanding('JPY'), q('75000'));
      await reopened.delete(name);
      await reopened.db.close();
    },
  );
}
