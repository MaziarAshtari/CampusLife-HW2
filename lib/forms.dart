part of 'main.dart';

extension Forms on _CampusState {
  Widget field(
    String label,
    String value,
    ValueChanged<String> write, {
    bool required = true,
    int lines = 1,
    bool number = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          initialValue: value,
          maxLines: lines,
          keyboardType: number
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          decoration: InputDecoration(labelText: label),
          onChanged: (v) => write(v.trim()),
          validator: (v) => required && (v ?? '').trim().isEmpty
              ? tr('این فیلد الزامی است', 'Required')
              : null,
        ),
      );
  Widget select<T>(
    String label,
    T value,
    Map<T, String> options,
    ValueChanged<T> write,
  ) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<T>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final e in options.entries)
              DropdownMenuItem(value: e.key, child: txt(e.value, 13, limit: 1)),
          ],
          onChanged: (v) {
            if (v != null) write(v);
          },
        ),
      );
  Future<void> form(
    String title,
    List<Widget> Function(StateSetter) fields,
    VoidCallback commit, {
    String? Function()? validate,
    VoidCallback? remove,
  }) async {
    final key = GlobalKey<FormState>();
    String? error;
    final result = await showModalBottomSheet<bool>(
      context: ui,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: SafeArea(
            top: false,
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: txt(title, 16, bold: true)),
                      if (remove != null)
                        IconButton(
                          onPressed: () async {
                            if (await confirm(
                                  tr('حذف', 'Delete'),
                                  tr(
                                    'این مورد و اطلاعات وابسته حذف شوند؟',
                                    'Delete this item and related records?',
                                  ),
                                ) &&
                                ctx.mounted) Navigator.pop(ctx, false);
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                        ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  gap,
                  ...fields(refresh),
                  if (error != null) txt(error!, 13, color: Colors.red),
                  gap,
                  primary(tr('ذخیره', 'Save'), () {
                    if (!key.currentState!.validate()) return;
                    refresh(() => error = validate?.call());
                    if (error == null) Navigator.pop(ctx, true);
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result) {
      commit();
    } else {
      remove!();
    }
    await save();
  }

  Widget dateField(
    String label,
    DateTime value,
    ValueChanged<DateTime> set, {
    bool time = true,
  }) =>
      Column(
        children: [
          setting(
            Icons.calendar_today_outlined,
            label,
            fmt(value, year: true),
            () async {
              final d = await chooseDate(value);
              if (d != null) set(d);
            },
          ),
          if (time)
            setting(
              Icons.schedule,
              tr('ساعت', 'Time'),
              clock(minutes(value)),
              () async {
                final m = await chooseTime(minutes(value));
                if (m != null) set(day(value, 0, 0, m));
              },
            ),
        ],
      );
  Future<void> editCourse([Course? c]) {
    String title = c?.title ?? '',
        code = c?.code ?? '',
        teacher = c?.teacher ?? '';
    int credits = c?.credits ?? 3, color = c?.color ?? term.courses.length % 4;
    return form(
      tr('اطلاعات درس', 'Course'),
      (refresh) => [
        field(tr('نام درس', 'Course name'), title, (v) => title = v),
        field(tr('کد درس', 'Code'), code, (v) => code = v),
        field(tr('استاد', 'Instructor'), teacher, (v) => teacher = v),
        select(
            tr('واحد', 'Credits'),
            credits,
            {
              for (int i = 1; i <= 6; i++) i: '$i',
            },
            (v) => credits = v),
        Row(
          children: [
            txt(tr('رنگ درس', 'Color'), 13),
            for (int i = 0; i < 4; i++)
              IconButton(
                onPressed: () => refresh(() => color = i),
                icon: Icon(
                  color == i ? Icons.check_circle : Icons.circle_outlined,
                  color: accent(i),
                ),
              ),
          ],
        ),
      ],
      () {
        final course =
            c ?? Course(uid(), title, code, teacher, credits, color, []);
        course
          ..title = title
          ..code = code
          ..teacher = teacher
          ..credits = credits
          ..color = color;
        if (c == null) {
          term.courses.add(course);
          go(2, course: course);
        }
      },
      remove: c == null
          ? null
          : () {
              term.courses.remove(c);
              term.items.removeWhere((a) => a.course == c.id);
              go(2);
            },
    );
  }

  Future<void> editSession(Course c, [Session? s]) {
    var target = c,
        d = s?.weekday ?? weekday,
        start = s?.start ?? 480,
        end = s?.end ?? 600,
        room = s?.room ?? '',
        topic = s?.topic ?? '';
    return form(
      tr('جلسه هفتگی', 'Weekly session'),
      (refresh) => [
        select(
            tr('درس', 'Course'),
            target,
            {
              for (final v in term.courses) v: v.title,
            },
            (v) => target = v),
        select(
            tr('روز هفته', 'Day'),
            d,
            {
              for (final v in week) v: dow(v),
            },
            (v) => d = v),
        setting(Icons.schedule, tr('شروع', 'Start'), clock(start), () async {
          final m = await chooseTime(start);
          if (m != null) refresh(() => start = m);
        }),
        setting(Icons.schedule, tr('پایان', 'End'), clock(end), () async {
          final m = await chooseTime(end);
          if (m != null) refresh(() => end = m);
        }),
        field(tr('محل کلاس', 'Room'), room, (v) => room = v),
        field(tr('مبحث', 'Topic'), topic, (v) => topic = v, required: false),
      ],
      () {
        if (s != null) c.sessions.remove(s);
        target.sessions.add(Session(d, start, end, room, topic));
        weekday = d;
      },
      validate: () => end <= start
          ? tr('پایان باید بعد از شروع باشد', 'End must follow start')
          : null,
      remove: s == null ? null : () => c.sessions.remove(s),
    );
  }

  Future<void> editActivity(
    Course? c,
    Activity? a, {
    Kind initial = Kind.assignment,
  }) {
    var title = a?.title ?? '',
        notes = a?.notes ?? '',
        location = a?.location ?? '',
        k = a?.kind ?? (c == null ? Kind.event : initial);
    var due = a?.original ??
        day(
          c == null ? date : DateTime.now(),
          c == null ? 0 : 1,
          c == null ? 12 : 23,
          c == null ? 0 : 59,
        );
    var steps = a?.steps.keys.join('\n') ?? '',
        reminder = a?.reminder ?? -1,
        done = a?.done ?? false;
    return form(
      c?.title ?? kind(Kind.event),
      (refresh) => [
        if (c != null)
          select(
              tr('نوع فعالیت', 'Type'),
              k,
              {
                for (final v in Kind.values.take(4)) v: kind(v),
              },
              (v) => refresh(() => k = v)),
        field(tr('عنوان', 'Title'), title, (v) => title = v),
        if (a == null || a.extensions.isEmpty)
          dateField(tr('تاریخ', 'Date'), due, (v) => refresh(() => due = v))
        else
          txt('${tr('مهلت اولیه', 'Original deadline')} ${fmt(due)}', 13),
        field(
          tr('محل', 'Location'),
          location,
          (v) => location = v,
          required: false,
        ),
        field(
          tr('توضیحات', 'Notes'),
          notes,
          (v) => notes = v,
          required: false,
          lines: 2,
        ),
        if (k.index < 2)
          field(
            k == Kind.project
                ? tr('هر خط یک فاز / وظیفه', 'One phase / task per line')
                : tr('هر خط یک سؤال', 'One question per line'),
            steps,
            (v) => steps = v,
            lines: 3,
            required: false,
          ),
        select(
            tr('یادآور', 'Reminder'),
            reminder,
            {
              -1: tr('خاموش', 'Off'),
              0: tr('سر موعد', 'At time'),
              15: tr('۱۵ دقیقه قبل', '15 minutes before'),
              60: tr('یک ساعت قبل', '1 hour before'),
              1440: tr('یک روز قبل', '1 day before'),
            },
            (v) => refresh(() => reminder = v)),
        if (reminder >= 0 && !p.alerts)
          txt(
            tr(
              'برای اعلان سیستم، یادآورها را از آیکون زنگ خانه فعال کنید.',
              'Enable notifications from the home bell for system alerts.',
            ),
            12,
            color: muted,
          ),
        SwitchListTile(
          title: txt(tr('تکمیل شده', 'Completed'), 13),
          value: done,
          onChanged: (v) => refresh(() => done = v),
        ),
      ],
      () {
        final item = a ?? Activity(title, k, due, course: c?.id ?? '');
        item
          ..title = title
          ..notes = notes
          ..location = location
          ..kind = k
          ..original = due
          ..reminder = reminder
          ..done = done;
        item.steps = k.index >= 2
            ? {}
            : {
                for (final key in steps
                    .split('\n')
                    .map((v) => v.trim())
                    .where((v) => v.isNotEmpty))
                  key: done || (item.steps[key] ?? false),
              };
        if (a == null) term.items.add(item);
        if (selected != null) tab = k.index < 2 ? k.index + 1 : 3;
      },
      remove: a == null ? null : () => term.items.remove(a),
    );
  }

  Future<void> extend(Activity a) {
    var due = day(a.due, 1, a.due.hour, a.due.minute), reason = '';
    return form(
      tr('درخواست تمدید مهلت تحویل', 'Extend deadline'),
      (refresh) => [
        txt(a.title, 14, bold: true),
        txt(
          '${tr('مهلت اولیه', 'Original deadline')} ${fmt(a.original, year: true)}',
          12,
          color: muted,
        ),
        gap,
        dateField(
          tr('مهلت جدید', 'New deadline'),
          due,
          (v) => refresh(() => due = v),
        ),
        field(
          tr('دلیل تمدید', 'Reason'),
          reason,
          (v) => reason = v,
          required: false,
          lines: 3,
        ),
      ],
      () => a.extensions.add((due, reason)),
      validate: () => due.isAfter(a.due)
          ? null
          : tr('مهلت جدید باید دیرتر باشد', 'Choose a later deadline'),
    );
  }
}
