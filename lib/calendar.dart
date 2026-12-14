part of 'main.dart';

extension CalendarViews on _CampusState {
  Screen timetable() {
    final now = DateTime.now();
    final slots = term.slots(weekday);
    final pos = slots.indexWhere((s) => s.$2.start > minutes(now));
    return (
      tr('برنامه هفتگی', 'Weekly schedule'),
      term.title,
      [
        Row(
          children: [
            for (final d in week)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: box(
                    Center(
                      child: FittedBox(
                        child: txt(
                          tr(
                            [
                              '۲شنبه',
                              '۳شنبه',
                              '۴شنبه',
                              '۵شنبه',
                              'جمعه',
                              'شنبه',
                              '۱شنبه',
                            ][d - 1],
                            dow(d),
                          ),
                          11,
                          bold: true,
                          color: d == weekday ? Colors.white : muted,
                        ),
                      ),
                    ),
                    pad: 3,
                    height: 42,
                    radius: 10,
                    fill: d == weekday ? const Color(0xff2563eb) : bg,
                    tap: () => update(() => weekday = d),
                  ),
                ),
              ),
          ],
        ),
        gap,
        for (int i = 0; i <= slots.length; i++) ...[
          if (now.weekday == weekday && i == (pos < 0 ? slots.length : pos))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  txt(
                    '${tr('زمان جاری', 'Now')}  ${clock(minutes(now))}',
                    11,
                    color: Colors.red,
                  ),
                  space,
                  const Expanded(
                    child: Divider(color: Colors.red, thickness: 2),
                  ),
                ],
              ),
            ),
          if (i < slots.length) slotCard(slots[i]),
        ],
        if (slots.isEmpty) empty(),
      ],
      add(
        () => term.courses.isEmpty
            ? editCourse()
            : editSession(term.courses.first),
      ),
    );
  }

  Widget slotCard((Course, Session) pair) {
    final (c, s) = pair;
    return rowCard(
      c.title,
      '${s.room} • ${c.teacher}',
      '${clock(s.start)} – ${clock(s.end)}',
      c.color,
      () => editSession(c, s),
      height: 80,
      extra: s.topic,
    );
  }

  DateTime monthStart(DateTime d, [int delta = 0]) {
    if (p.en) return DateTime(d.year, d.month + delta);
    final j = Jalali.fromDateTime(d);
    return Jalali(j.year, j.month).addMonths(delta).toDateTime();
  }

  List<(Course, Session)> onDate(DateTime d) =>
      d.isBefore(day(term.start)) || d.isAfter(day(term.end))
          ? []
          : term.slots(d.weekday);
  Widget monthGrid(
    DateTime current,
    ValueChanged<DateTime> change, {
    bool picker = false,
  }) {
    final first = monthStart(current);
    final offset = week.indexOf(first.weekday);
    final days = day(monthStart(first, 1), -1);
    final count = p.en ? days.day : Jalali.fromDateTime(days).day;
    final dates = term.items.map((a) => day(a.due)).toSet();
    return box(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => change(monthStart(first, -1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: txt(
                    fmt(first, month: true, year: true),
                    14,
                    bold: true,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => change(monthStart(first, 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (final d in week)
                Expanded(
                  child: Center(
                    child: txt(
                      p.en ? dow(d) : dow(d)[0],
                      11,
                      bold: true,
                      color: muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (int r = 0; r < (offset + count + 6) ~/ 7; r++)
            Row(
              children: [
                for (int k = 0; k < 7; k++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final n = r * 7 + k - offset + 1;
                        if (n < 1 || n > count)
                          return const SizedBox(height: 40);
                        final value = day(first, n - 1);
                        final selected = same(current, value);
                        final color = selected ? Colors.white : accent();
                        return InkWell(
                          onTap: () => change(value),
                          child: Container(
                            height: 40,
                            margin: const EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: selected ? const Color(0xff2563eb) : null,
                              borderRadius: BorderRadius.circular(8),
                              border: same(value, DateTime.now())
                                  ? Border.all(color: accent())
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                txt(
                                  '$n',
                                  12,
                                  bold: selected,
                                  color: selected ? Colors.white : ink,
                                ),
                                SizedBox(
                                  height: 5,
                                  child: !picker &&
                                          (dates.contains(value) ||
                                              onDate(value).isNotEmpty)
                                      ? CircleAvatar(
                                          radius: 2,
                                          backgroundColor: color,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
      radius: 16,
      pad: 8,
    );
  }

  Screen calendar() {
    final entries = <(int, Widget)>[
      for (final (c, s) in onDate(date))
        (
          s.start,
          rowCard(
            '${tr('کلاس', 'Class')} ${c.title}',
            s.room,
            clock(s.start),
            c.color,
            () => go(2, course: c),
            height: 60,
          ),
        ),
      for (final a in term.items.where((a) => same(a.due, date)))
        (
          minutes(a.due),
          rowCard(
            a.title,
            kind(a.kind),
            clock(minutes(a.due)),
            term.course(a.course)?.color ?? 3,
            () => editActivity(term.course(a.course), a),
            height: 60,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return (
      tr('تقویم دانشگاهی', 'Calendar'),
      fmt(date, year: true, month: true),
      [
        monthGrid(date, (d) => update(() => date = d)),
        section(
          '${tr('رویدادهای', 'Agenda')} ${dow(date.weekday)} ${fmt(date)}',
          link: tr('امروز', 'Today'),
          tap: () => update(() => date = day(DateTime.now())),
        ),
        if (entries.isEmpty) empty(),
        for (final e in entries) e.$2,
      ],
      add(() => editActivity(null, null)),
    );
  }

  Future<DateTime?> chooseDate(DateTime start) async {
    var d = start;
    return showDialog<DateTime>(
      context: ui,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                monthGrid(d, (v) => refresh(() => d = v), picker: true),
                primary(
                  tr('انتخاب تاریخ', 'Select date'),
                  () => Navigator.pop(ctx, day(d, 0, start.hour, start.minute)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<int?> chooseTime(int start) async {
    final time = await showTimePicker(
      context: ui,
      initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return time == null ? null : time.hour * 60 + time.minute;
  }
}
