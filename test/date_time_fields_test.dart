import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

void main() {
  group('civil value types', () {
    test('format complete values using canonical zoneless ISO-like text', () {
      expect(Date(2026, 6, 1).toString(), '2026-06-01');
      expect(Month(2026, 1).toString(), '2026-01');
      expect(Week(2026, 1).toString(), '2026-W01');
      expect(Time(9, 15).toString(), '09:15');
      expect(Time(9, 15, 30).toString(), '09:15:30');
      expect(
        LocalDateTime(Date(2026, 6, 1), Time(9, 15)).toString(),
        '2026-06-01T09:15:00',
      );
    });

    test('reject impossible calendar values at construction', () {
      expect(() => Date(2026, 2, 29), throwsArgumentError);
      expect(Date(2028, 2, 29).day, 29);
      expect(() => Month(2026, 13), throwsArgumentError);
      expect(Week(2020, 53).week, 53);
      expect(() => Week(2021, 53), throwsArgumentError);
      expect(() => Time(24, 0), throwsArgumentError);
    });
  });

  group('DateField', () {
    test(
      'is blank standalone, types digits, and auto-advances segments',
      () async {
        await testNocterm('date segmented entry', (tester) async {
          await tester.pumpComponent(const DateField(label: 'birth date'));
          final state = tester.findState<DateFieldState>();

          expect(tester.terminalState.containsText('birth date'), isTrue);
          expect(state.answer.isBlank, isTrue);
          expect(state.answer.value, isNull);

          await tester.enterText('20260601');
          expect(state.activeSegmentIndex, 2);
          expect(state.answer.isComplete, isTrue);
          expect(state.answer.value, Date(2026, 6, 1));
        });
      },
    );

    test(
      'preserves and represents partial input without validating it away',
      () async {
        await testNocterm('date partial draft', (tester) async {
          await tester.pumpComponent(const DateField(label: 'date'));
          await tester.enterText('20260');
          final state = tester.findState<DateFieldState>();

          expect(state.answer.isBlank, isFalse);
          expect(state.answer.isComplete, isFalse);
          expect(state.answer.value, isNull);
          expect(state.answer.segments, ['2026', '0', '']);
          expect(tester.terminalState.containsText('2026-0_-__'), isTrue);
        });
      },
    );

    test(
      'represents an impossible complete date as input without a value',
      () async {
        await testNocterm('impossible date draft', (tester) async {
          await tester.pumpComponent(const DateField(label: 'date'));
          await tester.enterText('20260231');
          final state = tester.findState<DateFieldState>();

          expect(state.answer.isComplete, isTrue);
          expect(state.answer.hasValue, isFalse);
          expect(state.answer.value, isNull);
        });
      },
    );

    test('initial values seed rather than control', () async {
      await testNocterm('seeded date', (tester) async {
        await tester.pumpComponent(
          DateField(label: 'date', initialValue: Date(2026, 6, 1)),
        );
        final state = tester.findState<DateFieldState>();
        expect(state.answer.value, Date(2026, 6, 1));

        await tester.sendArrowRight();
        await tester.sendArrowRight();
        await tester.sendBackspace();
        expect(state.answer.isComplete, isFalse);
        expect(state.answer.segments, ['2026', '06', '0']);
      });
    });

    test('segment adjustment clamps at segment edges', () async {
      await testNocterm('date segment adjustment', (tester) async {
        await tester.pumpComponent(
          DateField(label: 'date', initialValue: Date(2026, 1, 1)),
        );
        final state = tester.findState<DateFieldState>();

        await tester.sendArrowRight();
        await tester.sendArrowRight();
        await tester.sendArrowDown();
        expect(state.answer.segments[2], '01');
        await tester.sendArrowUp();
        expect(state.answer.segments[2], '02');
        await tester.sendArrowLeft();
        await tester.sendArrowDown();
        expect(state.answer.segments[1], '01');
      });
    });
  });

  group('other segmented editors', () {
    test('month editor produces a Month value', () async {
      await testNocterm('month editor', (tester) async {
        await tester.pumpComponent(const MonthField(label: 'month'));
        await tester.enterText('202601');
        expect(
          tester.findState<MonthFieldState>().answer.value,
          Month(2026, 1),
        );
      });
    });

    test('week editor represents invalid ISO week input', () async {
      await testNocterm('week editor', (tester) async {
        await tester.pumpComponent(const WeekField(label: 'week'));
        await tester.enterText('202153');
        final answer = tester.findState<WeekFieldState>().answer;
        expect(answer.isComplete, isTrue);
        expect(answer.hasValue, isFalse);

        // Correct the year to 2020, which does have ISO week 53. Typing
        // into a full segment starts a replacement segment.
        await tester.sendArrowLeft();
        await tester.enterText('2020');
        expect(tester.findState<WeekFieldState>().answer.value, Week(2020, 53));
      });
    });

    test('time editor supports minute precision by default', () async {
      await testNocterm('time editor', (tester) async {
        await tester.pumpComponent(const TimeField(label: 'time'));
        await tester.enterText('0915');
        expect(tester.findState<TimeFieldState>().answer.value, Time(9, 15));
      });
    });

    test('time editor supports configurable seconds precision', () async {
      await testNocterm('time seconds editor', (tester) async {
        await tester.pumpComponent(
          const TimeField(label: 'time', includeSeconds: true),
        );
        await tester.enterText('091530');
        expect(
          tester.findState<TimeFieldState>().answer.value,
          Time(9, 15, 30),
        );
      });
    });

    test('local date-time editor produces one combined civil value', () async {
      await testNocterm('local date-time editor', (tester) async {
        await tester.pumpComponent(
          const LocalDateTimeField(label: 'starts', includeSeconds: true),
        );
        await tester.enterText('20260601091530');
        expect(
          tester.findState<LocalDateTimeFieldState>().answer.value,
          LocalDateTime(Date(2026, 6, 1), Time(9, 15, 30)),
        );
      });
    });
  });

  group('form integration', () {
    test(
      'form emission carries the segmented answer object without validation',
      () async {
        await testNocterm('date form emission', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [DateField(label: 'date')],
            ),
          );

          await tester.enterText('20260231');
          await tester.sendTab();
          await tester.sendEnter();

          final answer = submitted!['date']! as SegmentedCivilValue<Date>;
          expect(answer.isComplete, isTrue);
          expect(answer.hasValue, isFalse);
          expect(answer.segments, ['2026', '02', '31']);
        });
      },
    );

    test('partial editing state survives paginated navigation', () async {
      await testNocterm('date pagination retention', (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSubmit: (_) {},
            pages: const [
              FormPage(
                title: 'When',
                children: [DateField(label: 'date')],
              ),
              FormPage(
                title: 'Other',
                children: [TimeField(label: 'time')],
              ),
            ],
          ),
        );

        await tester.enterText('20260');
        final state = tester.findState<DateFieldState>();
        expect(state.answer.segments, ['2026', '0', '']);

        // date -> Next, activate Next.
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Other'), isTrue);

        // time -> Back, activate Back; the partial date draft is intact.
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 1/2: When'), isTrue);
        expect(state.answer.segments, ['2026', '0', '']);
        expect(tester.terminalState.containsText('2026-0_-__'), isTrue);
      });
    });
  });
}
