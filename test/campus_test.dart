import 'package:campus_life/main.dart';
import 'package:campus_life/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('preserves original dates, extension history and archived data', () {
    final p = Planner.sample();
    final a = p.active.items.first;
    a.extensions.add((day(DateTime.now(), 10), 'second extension'));
    p.terms.insert(0, Term('Next', DateTime.now(), day(DateTime.now(), 90)));
    final copy = Planner.decode(p.encode());
    expect(copy.active.courses, isEmpty);
    final archived = copy.terms.last.items.first;
    expect(archived.original, a.original);
    expect(archived.due, a.due);
    expect(archived.checked, 2);
    expect(archived.extensions.length, 2);
    expect(copy.encode(), p.encode());
  });
  test('completed work is never overdue', () {
    final a = Activity('test', Kind.assignment, day(DateTime.now(), -1));
    expect(a.late, isTrue);
    a.done = true;
    expect(a.late, isFalse);
    expect(a.progress, 1);
  });
  test('invalid import fails before replacing data', () {
    final broken = Planner.sample()..active.courses.clear();
    expect(() => Planner.decode(broken.encode()), throwsFormatException);
    expect(
      () => Planner.decode('{"version":1,"terms":[]}'),
      throwsFormatException,
    );
  });
  test('identical task names in different phases retain independent states',
      () {
    final project = Activity('Project', Kind.project, DateTime.now())
      ..steps = {'A / Review': true, 'B / Review': false};
    expect(project.phases.keys, ['A', 'B']);
    expect(project.phases['B']!.single.value, isFalse);
    expect(project.progress, .5);
  });
  Future<void> start(WidgetTester tester, Planner p, double width) async {
    tester.view.physicalSize = Size(width, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('campus/offline'),
      (call) async => null,
    );
    await tester.pumpWidget(Campus(p, splash: false));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await t.ensureVisible(target.first);
    await t.tap(target.first);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  for (final width in [320.0, 412.0, 760.0]) {
    testWidgets('RTL navigation, theme and locale at $width', (t) async {
      final p = Planner.sample();
      await start(t, p, width);
      await tap(t, find.text('ورود بدون تنظیمات'));
      for (final label in ['برنامه', 'دروس', 'تقویم', 'پروفایل']) {
        await tap(t, find.text(label));
      }
      await tap(t, find.byType(Switch));
      expect(p.dark, isTrue);
      await tap(t, find.text('زبان و تقویم'));
      expect(p.en, isTrue);
      for (final label in [
        'Home',
        'Schedule',
        'Courses',
        'Calendar',
        'Profile',
      ]) {
        await tap(t, find.text(label));
      }
    });
  }
  testWidgets('checklist updates and new course is saved', (t) async {
    final p = Planner.sample()..welcome = false;
    await start(t, p, 412);
    await tap(t, find.text('دروس'));
    await tap(t, find.text('ساختمان داده‌ها'));
    await tap(t, find.text('تمرین‌ها'));
    await tap(t, find.text('چرخش‌های چپ و راست AVL'));
    expect(p.active.items.first.done, isTrue);
    await tap(t, find.text('دروس'));
    await tap(t, find.byIcon(Icons.add));
    for (final (i, value) in ['Math', 'M1', 'Tutor'].indexed) {
      final fields = find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(TextFormField));
      await t.enterText(fields.at(i), value);
    }
    await tap(t, find.text('ذخیره'));
    expect(p.active.courses.last.title, 'Math');
  });
  testWidgets('extend a deadline and archive a semester', (t) async {
    final p = Planner.sample()
      ..en = true
      ..welcome = false;
    await start(t, p, 360);
    final old = p.active;
    final deadline = old.items.first.due;
    await tap(t, find.text('Courses'));
    await tap(t, find.text(old.courses.first.title));
    await tap(t, find.text('Tasks'));
    await tap(t, find.text('Extend deadline'));
    await tap(t, find.text('Save'));
    expect(old.items.first.due.isAfter(deadline), isTrue);
    await tap(t, find.text('Profile'));
    await tap(t, find.text('Semesters'));
    await tap(t, find.text('Archive and start a term'));
    await tap(t, find.text('Confirm'));
    await t.enterText(find.byType(TextFormField).first, 'Spring');
    await tap(t, find.text('Save'));
    expect(p.active.courses, isEmpty);
    expect(p.terms.last, old);
    await tap(t, find.text(old.title));
    expect(find.text(old.courses.first.title), findsOneWidget);
  });
  testWidgets('create, edit and delete a calendar event', (t) async {
    final p = Planner.sample()
      ..en = true
      ..welcome = false;
    await start(t, p, 360);
    await tap(t, find.text('Calendar'));
    await tap(t, find.byIcon(Icons.add));
    await t.enterText(find.byType(TextFormField).first, 'Study group');
    await tap(t, find.text('Save'));
    expect(p.active.items.last.title, 'Study group');
    await tap(t, find.text('Study group'));
    await t.enterText(find.byType(TextFormField).first, 'Meeting');
    await tap(t, find.text('Save'));
    await tap(t, find.text('Meeting'));
    await tap(t, find.byIcon(Icons.delete_outline));
    await tap(t, find.text('Confirm'));
    expect(p.active.items.any((a) => a.title == 'Meeting'), isFalse);
  });
  testWidgets('add a weekly class and find it on the timetable', (t) async {
    final p = Planner.sample()
      ..en = true
      ..welcome = false;
    await start(t, p, 360);
    await tap(t, find.text('Schedule'));
    await tap(t, find.byIcon(Icons.add));
    await t.enterText(find.byType(TextFormField).first, 'Lab 7');
    await tap(t, find.text('Save'));
    expect(p.active.courses.first.sessions.last.room, 'Lab 7');
    expect(find.textContaining('Lab 7'), findsOneWidget);
  });
}
