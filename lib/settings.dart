part of 'main.dart';

extension Settings on _CampusState {
  Widget welcome() {
    void enter() {
      p.welcome = false;
      save();
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!setup) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: Image.asset(
                        'assets/logo.png',
                        width: 130,
                        height: 130,
                      ),
                    ),
                    const SizedBox(height: 24),
                    txt(tr('کمپس‌لایف', 'CampusLife'), 24, bold: true),
                    gap,
                    txt(
                      tr(
                        'مدیریت آفلاین زندگی تحصیلی',
                        'Your offline academic planner',
                      ),
                      15,
                      bold: true,
                      color: accent(),
                    ),
                    gap,
                    if (loading) ...[
                      const SizedBox(
                        width: 180,
                        child: LinearProgressIndicator(),
                      ),
                    ] else ...[
                      txt(
                        tr(
                          'کلاس‌ها، تکالیف، پروژه‌ها و آزمون‌ها در یک‌جا',
                          'Classes, tasks, projects and exams in one place',
                        ),
                        13,
                        color: muted,
                      ),
                      const SizedBox(height: 80),
                      primary(
                        tr('شروع راه‌اندازی', 'Get started'),
                        () => update(() => setup = true),
                      ),
                      TextButton(
                        onPressed: enter,
                        child: Text(tr('ورود بدون تنظیمات', 'Skip setup')),
                      ),
                    ],
                  ] else ...[
                    txt(
                      tr('زبان و پوسته', 'Language and appearance'),
                      20,
                      bold: true,
                    ),
                    gap,
                    for (final en in [false, true])
                      box(
                        Row(
                          children: [
                            Icon(
                              en == p.en
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: accent(),
                            ),
                            space,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  txt(en ? 'English' : 'فارسی', 14, bold: true),
                                  txt(
                                    en
                                        ? 'Gregorian Calendar • LTR'
                                        : 'تقویم شمسی • راست‌چین',
                                    11,
                                    color: muted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        height: 72,
                        tap: () => update(() => p.en = en),
                        fill: en == p.en ? tint() : panel,
                        border: en == p.en ? accent() : line,
                      ),
                    gap,
                    section(tr('پوسته برنامه', 'Theme')),
                    Row(
                      children: [
                        for (final dark in [false, true])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: box(
                                Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        dark
                                            ? Icons.dark_mode
                                            : Icons.light_mode,
                                        color: dark
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                      gap,
                                      txt(
                                        dark
                                            ? tr('تاریک', 'Dark')
                                            : tr('روشن', 'Light'),
                                        12,
                                        color: dark
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ],
                                  ),
                                ),
                                height: 90,
                                tap: () => update(() => p.dark = dark),
                                fill: dark
                                    ? const Color(0xff171e2a)
                                    : Colors.white,
                                border: p.dark == dark ? accent() : line,
                              ),
                            ),
                          ),
                      ],
                    ),
                    gap,
                    primary(tr('شروع استفاده', 'Continue'), enter),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Screen profile() => (
        tr('پروفایل دانشجو', 'Student profile'),
        tr('حساب کاربری و تنظیمات', 'Account and preferences'),
        [
          box(
            Row(
              children: [
                CircleAvatar(
                  radius: 27,
                  backgroundColor: tint(),
                  child: Icon(Icons.person_outline, color: accent()),
                ),
                space,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      txt(p.name, 15, bold: true),
                      txt(
                        '${p.major} • ${tr('معدل', 'GPA')} ${p.gpa}',
                        11,
                        color: muted,
                      ),
                      txt(
                        '${tr('شماره دانشجویی', 'Student ID')}  ${p.student}',
                        11,
                        color: accent(),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.edit_outlined, size: 18, color: accent()),
              ],
            ),
            height: 100,
            tap: editProfile,
          ),
          box(
            Row(
              children: [
                Icon(Icons.dark_mode_outlined, color: accent(), size: 20),
                space,
                Expanded(
                  child: txt(tr('پوسته ظاهری', 'Dark mode'), 13, bold: true),
                ),
                Switch(
                  value: p.dark,
                  onChanged: (v) {
                    p.dark = v;
                    save();
                  },
                ),
              ],
            ),
            pad: 10,
          ),
          setting(
            Icons.school_outlined,
            tr('مدیریت نیم‌سال‌ها', 'Semesters'),
            term.title,
            () => go(4, sub: 'terms'),
          ),
          setting(
            Icons.language,
            tr('زبان و تقویم', 'Language and calendar'),
            tr('فارسی • شمسی', 'English'),
            () {
              p.en = !p.en;
              save();
            },
          ),
          setting(
            Icons.storage_outlined,
            tr('پشتیبان‌گیری آفلاین', 'Local backup'),
            'SQLite',
            () => go(4, sub: 'backup'),
          ),
          setting(
            Icons.notifications_none,
            tr('مرکز یادآورها', 'Reminders'),
            '',
            () => go(4, sub: 'alerts'),
          ),
        ],
        button(Icons.search, () => go(4, sub: 'search'), tr('جستجو', 'Search')),
      );
  void editProfile() {
    var name = p.name, major = p.major, student = p.student, gpa = p.gpa;
    form(
      tr('ویرایش پروفایل', 'Edit profile'),
      (refresh) => [
        field(tr('نام و نام خانوادگی', 'Full name'), name, (v) => name = v),
        field(tr('رشته', 'Major'), major, (v) => major = v),
        field(tr('شماره دانشجویی', 'Student ID'), student, (v) => student = v),
        field(tr('معدل', 'GPA'), gpa, (v) => gpa = v, number: true),
      ],
      () {
        p
          ..name = name
          ..major = major
          ..student = student
          ..gpa = gpa;
      },
      validate: () {
        final value = double.tryParse(gpa);
        return value != null && value >= 0 && value <= 20
            ? null
            : tr(
                'معدل بین صفر و بیست وارد شود',
                'Enter a GPA between 0 and 20',
              );
      },
    );
  }

  Screen termsPage() => (
        tr('مدیریت نیم‌سال‌های تحصیلی', 'Semesters'),
        tr('آرشیو و انتقال ترم', 'Current and past terms'),
        [
          box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                badge(tr('ترم جاری', 'Current semester')),
                gap,
                txt(term.title, 16, bold: true),
                txt(totals, 13),
                txt(
                  '${fmt(term.start, year: true)} – ${fmt(term.end, year: true)}',
                  12,
                  color: muted,
                ),
                gap,
                primary(
                  tr('اتمام و آرشیو نیم‌سال', 'Archive and start a term'),
                  newTerm,
                ),
              ],
            ),
          ),
          section(tr('نیم‌سال‌های آرشیو شده', 'Archived semesters')),
          if (p.terms.length == 1) empty(),
          for (final t in p.terms.skip(1))
            setting(
              Icons.inventory_2_outlined,
              t.title,
              '${t.credits} ${tr('واحد', 'credits')}',
              () {
                archive = t;
                go(4, sub: 'archive');
              },
            ),
        ],
        add(newTerm),
      );
  Future<void> newTerm() async {
    if (!await confirm(
      tr('اتمام و آرشیو نیم‌سال؟', 'Archive semester?'),
      tr(
        'با ذخیره ترم جدید، اطلاعات ترم جاری در آرشیو باقی می‌ماند.',
        'Saving a new semester archives all current records.',
      ),
    )) return;
    String title = '';
    var start = DateTime.now(), end = day(start, 120);
    form(
      tr('نیم‌سال جدید', 'New semester'),
      (refresh) => [
        field(tr('عنوان', 'Title'), title, (v) => title = v),
        dateField(
          tr('شروع', 'Start'),
          start,
          (v) => refresh(() => start = v),
          time: false,
        ),
        dateField(
          tr('پایان', 'End'),
          end,
          (v) => refresh(() => end = v),
          time: false,
        ),
      ],
      () => p.terms.insert(0, Term(title, day(start), day(end))),
      validate: () => day(end).isAfter(day(start))
          ? null
          : tr('تاریخ پایان را بررسی کنید', 'Check end date'),
    );
  }

  Screen backupPage() => (
        tr('مدیریت داده‌ها', 'Data management'),
        tr('ذخیره‌سازی آفلاین SQLite', 'Offline SQLite storage'),
        [
          box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                txt(
                  tr('حریم خصوصی و ذخیره محلی', 'Private, on-device storage'),
                  15,
                  bold: true,
                  color: accent(),
                ),
                gap,
                txt(
                  tr(
                    'داده‌ها روی گوشی ذخیره می‌شوند. فایل پشتیبان شامل تمام ترم‌ها و اطلاعات شخصی شماست.',
                    'Records stay on your phone. Backups include all terms and personal information.',
                  ),
                  13,
                ),
              ],
            ),
            fill: tint(),
          ),
          section(tr('وضعیت حافظه محلی', 'Local records')),
          box(
            txt('$totals • ${term.items.length} ${tr('فعالیت', 'activities')}',
                13),
          ),
          setting(
            Icons.download_outlined,
            tr('ذخیره فایل پشتیبان', 'Export backup'),
            'JSON',
            () => transfer(false),
          ),
          setting(
            Icons.upload_file,
            tr('بازیابی اطلاعات', 'Restore backup'),
            'JSON',
            () => transfer(true),
          ),
        ],
        null,
      );
  Future<void> transfer(bool restore) async {
    try {
      final raw = await platform.invokeMethod<String>(
        restore ? 'import' : 'export',
        restore ? null : p.encode(),
      );
      if (raw == null) return;
      if (restore) {
        final next = Planner.decode(raw);
        if (!await confirm(
          tr('بازیابی اطلاعات', 'Restore data'),
          tr(
            'داده‌های فعلی با محتوای فایل جایگزین شوند؟',
            'Replace all current data with this file?',
          ),
        )) return;
        p = next..welcome = false;
        go(4);
        await save();
      }
      toast(tr('عملیات انجام شد', 'Finished'));
    } catch (_) {
      toast(
        tr(
          'فایل نامعتبر است یا دسترسی ممکن نیست',
          'Invalid file or access denied',
        ),
      );
    }
  }

  Screen alertsPage() {
    final upcoming = term.sorted().where(
          (a) => !a.done && a.reminder >= 0 && a.due.isAfter(DateTime.now()),
        );
    return (
      tr('مرکز یادآورها و اعلان‌ها', 'Reminders'),
      tr('اعلان‌های محلی سیستم', 'Local notifications'),
      [
        box(
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: txt(
              tr('اعلان فعالیت‌ها و کلاس‌ها', 'Activity and class alerts'),
              13,
            ),
            value: p.alerts,
            onChanged: (v) async {
              final enabled = v
                  ? await platform.invokeMethod<bool>('permission') ?? false
                  : false;
              p.alerts = enabled;
              save();
              if (v && !enabled)
                toast(tr('دسترسی اعلان داده نشد', 'Notifications disabled'));
            },
          ),
        ),
        for (final c in term.courses)
          for (final s in c.sessions)
            rowCard(
              c.title,
              '${dow(s.weekday)} • ${clock(s.start)} • ${s.room}',
              tr('۱۵ دقیقه قبل', '15 min before'),
              c.color,
              () => editSession(c, s),
              height: 68,
            ),
        for (final a in upcoming)
          rowCard(
            a.title,
            '${fmt(a.due)} • ${clock(minutes(a.due))}',
            '${a.reminder} ${tr('دقیقه قبل', 'min before')}',
            3,
            () => openActivity(a),
            height: 68,
          ),
      ],
      null,
    );
  }
}
