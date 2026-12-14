part of 'main.dart';

extension Academic on _CampusState {
  String get totals =>
      '${term.courses.length} ${tr('درس', 'courses')} • ${term.credits} ${tr('واحد', 'credits')}';
  void openActivity(Activity a) {
    final c = term.course(a.course);
    if (c == null) {
      editActivity(null, a);
    } else {
      go(2, course: c, section: a.kind.index < 2 ? a.kind.index + 1 : 3);
    }
  }

  Widget activityCard(Activity a) {
    final c = term.course(a.course);
    final exam = [Kind.exam, Kind.quiz].contains(a.kind);
    if (exam)
      return box(
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  txt(
                    a.title,
                    13,
                    bold: true,
                    color: p.dark ? ink : const Color(0xff5b21b6),
                  ),
                  txt(
                    [
                      fmt(a.due),
                      clock(minutes(a.due)),
                      a.location,
                      a.notes,
                    ].where((s) => s.isNotEmpty).join(' • '),
                    11,
                  ),
                ],
              ),
            ),
            Icon(Icons.warning_amber_rounded, color: accent(2), size: 22),
          ],
        ),
        tap: () => openActivity(a),
        height: 68,
        fill: tint(2),
        border: accent(2),
      );
    return box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: txt(a.title, 13, bold: true)),
              badge(
                a.done
                    ? tr('تکمیل شد', 'Done')
                    : a.late
                        ? tr('دیرکرد', 'Overdue')
                        : '${a.extensions.isEmpty ? '' : tr('تمدید تا ', 'Extended to ')}${fmt(a.due)}',
                a.extensions.isEmpty ? 0 : 3,
              ),
            ],
          ),
          const SizedBox(height: 5),
          txt(
            '${c?.title ?? kind(a.kind)} • ${a.steps.isEmpty ? clock(minutes(a.due)) : '${tr('پیشرفت', 'Progress')} ${a.checked}/${a.steps.length}'}',
            11,
            color: muted,
          ),
          const SizedBox(height: 7),
          LinearProgressIndicator(
            value: a.progress,
            minHeight: 5,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: line,
          ),
        ],
      ),
      height: 94,
      tap: () => openActivity(a),
    );
  }

  Screen home() {
    final now = DateTime.now();
    final today = onDate(day(now));
    final pending =
        term.sorted().where((a) => !a.done && a.kind != Kind.event).toList();
    final work = pending.where((a) => a.kind == Kind.assignment);
    final exam = pending.where((a) => [Kind.exam, Kind.quiz].contains(a.kind));
    final stats = [
      (
        tr('تمرین‌های فعال', 'Assignments'),
        '${work.length} ${tr('تمرین', 'active')}',
        2,
      ),
      (
        tr('واحدهای جاری', 'Credits'),
        '${term.credits} ${tr('واحد', 'credits')}',
        1,
      ),
      (tr('معدل کل', 'GPA'), p.gpa, 0),
    ];
    return (
      '${tr('سلام،', 'Hello,')} ${p.name}',
      '${dow(now.weekday)} ${fmt(now, year: true)} • ${term.title}',
      [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, s) in stats.indexed) ...[
              if (i != 0) space,
              Expanded(
                child: box(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      txt(s.$1, 11, color: muted),
                      txt(s.$2, 15, bold: true, color: accent(s.$3)),
                    ],
                  ),
                  height: 78,
                  pad: 10,
                  radius: 12,
                  tap: () => go([0, 2, 4][i], sub: i == 0 ? 'search' : ''),
                ),
              ),
            ],
          ],
        ),
        section(
          '${tr('کلاس‌های امروز', 'Today’s classes')} (${today.length})',
          link: tr('مشاهده برنامه', 'Schedule'),
          tap: () => go(1),
        ),
        if (today.isEmpty)
          empty()
        else
          for (final (c, s) in today)
            rowCard(
              c.title,
              '${s.room} • ${c.teacher}',
              clock(s.start),
              c.color,
              () => go(2, course: c),
              extra: s.topic,
            ),
        section(
          tr('مهلت‌ها و تکالیف', 'Upcoming deadlines'),
          link: tr('همه تکالیف', 'View all'),
          tap: () => go(0, sub: 'search'),
        ),
        if (pending.isEmpty) empty(),
        for (final a in {...work.take(2), ...exam.take(1), ...pending.take(3)})
          activityCard(a),
      ],
      button(
        Icons.notifications_none,
        () => go(0, sub: 'alerts'),
        tr('اعلان‌ها', 'Notifications'),
      ),
    );
  }

  Widget courseCard(Course c) {
    final list = term.sorted(c.id);
    final info = [
      for (final k in Kind.values)
        if (list.any((a) => a.kind == k))
          '${list.where((a) => a.kind == k).length} ${kind(k)}',
    ];
    return rowCard(
      c.title,
      [
        c.teacher,
        c.sessions.map((s) => dow(s.weekday)).join('، '),
        if (c.sessions.isNotEmpty) clock(c.sessions.first.start),
      ].join(' • '),
      '${c.credits} ${tr('واحد', 'cr')}',
      c.color,
      () => go(archive == null ? 2 : 4, course: c),
      height: 92,
      extra: info.isEmpty ? c.code : info.join(' • '),
    );
  }

  bool matches(String text) =>
      text.toLowerCase().contains(query.trim().toLowerCase());
  Screen courses() {
    final list = term.courses.where(
      (c) =>
          matches('${c.title} ${c.teacher} ${c.code}') &&
          (filter == 0 ||
              filter == 1 &&
                  c.sessions.any((s) => [6, 1].contains(s.weekday)) ||
              filter == 2 &&
                  term.items.any(
                    (a) => a.course == c.id && a.kind == Kind.project,
                  )),
    );
    return (
      archive?.title ?? tr('دروس تحصیلی', 'Courses'),
      totals,
      [
        searchField(
          tr('جستجوی درس، کد یا استاد…', 'Course, code or instructor…'),
        ),
        choices(
          [
            tr('همه', 'All'),
            tr('شنبه / دوشنبه', 'Sat / Mon'),
            tr('دارای پروژه', 'With projects'),
          ],
          filter,
          (i) => update(() => filter = i),
        ),
        if (list.isEmpty) empty(),
        ...list.map(courseCard),
        if (archive != null)
          for (final a in term.sorted(''))
            box(txt('${a.title} • ${fmt(a.due, year: true)} • ${a.notes}', 13)),
      ],
      archive == null ? add(() => editCourse()) : null,
    );
  }

  Screen searchPage() {
    final cs = term.courses.where(
      (c) => matches(
        '${c.title} ${c.code} ${c.teacher} ${c.sessions.map((s) => s.topic).join(' ')}',
      ),
    );
    final items = term.sorted().where(
          (a) =>
              matches(
                '${a.title} ${a.notes} ${term.course(a.course)?.title ?? ''} ${a.location} ${a.steps.keys.join(' ')}',
              ) &&
              (filter == 0 || filter == a.kind.index + 2),
        );
    return (
      tr('جستجوی سراسری', 'Search'),
      tr('دروس، تکالیف و رویدادها', 'Courses, work and events'),
      [
        searchField(tr('جستجو…', 'Search…')),
        choices(
          [tr('همه', 'All'), tr('دروس', 'Courses'), ...Kind.values.map(kind)],
          filter,
          (i) => update(() => filter = i),
        ),
        if (filter <= 1) ...cs.map(courseCard),
        if (filter != 1) ...items.map(activityCard),
        if ((filter > 1 || cs.isEmpty) && (filter == 1 || items.isEmpty))
          empty(),
      ],
      null,
    );
  }

  Screen details(Course c) {
    final labels = [
      tr('نمای کلی', 'Overview'),
      tr('تمرین‌ها', 'Tasks'),
      tr('پروژه‌ها', 'Projects'),
      tr('آزمون‌ها', 'Exams'),
    ];
    final list = term.sorted(c.id).where(
          (a) =>
              tab == 0 ||
              tab == 1 && a.kind == Kind.assignment ||
              tab == 2 && a.kind == Kind.project ||
              tab == 3 && [Kind.exam, Kind.quiz].contains(a.kind),
        );
    return (
      c.title,
      '${c.code} • ${c.teacher}',
      [
        box(
          Row(
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(
                  child: InkWell(
                    onTap: () => update(() => tab = i),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: i == tab ? tint() : bg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: txt(
                        label,
                        11,
                        bold: true,
                        color: i == tab ? accent() : muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          pad: 3,
          fill: bg,
          radius: 10,
        ),
        if (tab == 0) ...[
          section(
            '${c.credits} ${tr('واحد', 'credits')}',
            link: archive == null ? tr('ویرایش درس', 'Edit course') : null,
            tap: () => editCourse(c),
          ),
          for (final s in c.sessions)
            rowCard(
              dow(s.weekday),
              s.room,
              '${clock(s.start)} – ${clock(s.end)}',
              c.color,
              () => archive == null ? editSession(c, s) : null,
              extra: s.topic,
              height: 68,
            ),
          if (archive == null)
            setting(
              Icons.more_time,
              tr('افزودن جلسه', 'Add session'),
              '',
              () => editSession(c),
            ),
        ],
        if (list.isEmpty) empty(),
        for (final a in list) fullCard(c, a),
      ],
      archive == null
          ? add(
              () => editActivity(
                c,
                null,
                initial: tab == 2
                    ? Kind.project
                    : tab == 3
                        ? Kind.exam
                        : Kind.assignment,
              ),
            )
          : null,
    );
  }

  Widget fullCard(Course c, Activity a) {
    final edit = archive == null;
    final state = a.done
        ? tr('تکمیل شده', 'Completed')
        : a.late
            ? tr('دیرکرد', 'Overdue')
            : a.checked > 0
                ? tr('در حال انجام', 'In progress')
                : tr('شروع نشده', 'Not started');
    return box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: txt(a.title, 13, bold: true)),
              if (edit)
                button(
                  Icons.edit_outlined,
                  () => editActivity(c, a),
                  tr('ویرایش', 'Edit'),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              txt(
                '${kind(a.kind)} • ${fmt(a.original)}  ${clock(minutes(a.original))}',
                11,
                color: muted,
              ),
              badge(
                state,
                a.done
                    ? 1
                    : a.late
                        ? 3
                        : 0,
              ),
            ],
          ),
          for (final (d, reason) in a.extensions)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                children: [
                  badge(
                    '${tr('تمدید تا', 'Extended to')} ${fmt(d)}  ${clock(minutes(d))}',
                    3,
                  ),
                  space,
                  txt(reason, 11),
                ],
              ),
            ),
          if (a.notes != '' || a.location != '')
            txt(
              [a.location, a.notes].where((s) => s != '').join(' • '),
              12,
              color: muted,
            ),
          if (a.steps.isNotEmpty) ...[
            gap,
            txt(
              '${tr('چک‌لیست', 'Checklist')} (${a.checked}/${a.steps.length})',
              12,
              bold: true,
            ),
            for (final group in a.phases.entries) ...[
              if (group.key.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 4),
                  child: txt(
                      '${group.key} • ${group.value.where((e) => e.value).length}/${group.value.length}',
                      12,
                      bold: true,
                      color: accent(c.color)),
                ),
              for (final e in group.value)
                InkWell(
                  onTap: !edit
                      ? null
                      : () {
                          a.steps[e.key] = !e.value;
                          a.done = a.steps.values.every((v) => v);
                          save();
                        },
                  child: Row(
                    children: [
                      Icon(
                        e.value
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 18,
                        color: e.value ? accent() : muted,
                      ),
                      space,
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: txt(
                              group.key.isEmpty
                                  ? e.key
                                  : e.key
                                      .substring(e.key.indexOf('/') + 1)
                                      .trim(),
                              12,
                              color: e.value ? ink : muted),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
          if (edit)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () {
                    a.done = !a.done;
                    if (a.done) a.steps.updateAll((k, v) => true);
                    save();
                  },
                  child: Text(
                    a.done ? tr('بازگشایی', 'Reopen') : tr('اتمام', 'Complete'),
                  ),
                ),
                if (a.kind.index < 2)
                  TextButton(
                    onPressed: () => extend(a),
                    child: badge(tr('تمدید مهلت', 'Extend deadline'), 3),
                  ),
              ],
            ),
        ],
      ),
      radius: 16,
    );
  }
}
