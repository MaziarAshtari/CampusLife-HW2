import 'dart:convert';

typedef Json = Map<String, dynamic>;
String uid() => DateTime.now().microsecondsSinceEpoch.toString();
DateTime day(DateTime d, [int offset = 0, int hour = 0, int minute = 0]) =>
    DateTime(d.year, d.month, d.day + offset, hour, minute);
bool same(DateTime a, DateTime b) => day(a) == day(b);
String clock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
int minutes(DateTime d) => d.hour * 60 + d.minute;

enum Kind { assignment, project, exam, quiz, event }

class Session {
  int weekday, start, end;
  String room, topic;
  Session(this.weekday, this.start, this.end, this.room, [this.topic = '']);
  Json toJson() => {
        'day': weekday,
        'start': start,
        'end': end,
        'room': room,
        'topic': topic,
      };
  factory Session.read(Json m) {
    final s = Session(m['day'], m['start'], m['end'], m['room'], m['topic']);
    if (s.weekday < 1 ||
        s.weekday > 7 ||
        s.start < 0 ||
        s.end > 1439 ||
        s.start >= s.end) throw FormatException();
    return s;
  }
}

class Course {
  String id, title, code, teacher;
  int credits, color;
  List<Session> sessions;
  Course(
    this.id,
    this.title,
    this.code,
    this.teacher,
    this.credits,
    this.color,
    this.sessions,
  );
  Json toJson() => {
        'id': id,
        'title': title,
        'code': code,
        'teacher': teacher,
        'credits': credits,
        'color': color,
        'sessions': sessions,
      };
  factory Course.read(Json m) => Course(
        m['id'],
        m['title'],
        m['code'],
        m['teacher'],
        m['credits'],
        m['color'] % 4,
        [for (final s in m['sessions']) Session.read(s)],
      );
}

class Activity {
  String title, notes, location, course;
  Kind kind;
  DateTime original;
  List<(DateTime, String)> extensions = [];
  Map<String, bool> steps = {};
  int reminder;
  bool done;
  Activity(
    this.title,
    this.kind,
    this.original, {
    this.notes = '',
    this.location = '',
    this.course = '',
    this.done = false,
    this.reminder = -1,
  });
  DateTime get due => extensions.isEmpty ? original : extensions.last.$1;
  int get checked => steps.values.where((x) => x).length;
  // The editor stores each project task as "phase / task". Keep the full
  // key for checkbox state so the same task can occur in different phases.
  Map<String, List<MapEntry<String, bool>>> get phases {
    final groups = <String, List<MapEntry<String, bool>>>{};
    for (final step in steps.entries) {
      final separator = step.key.indexOf('/');
      final phase = kind == Kind.project && separator > 0
          ? step.key.substring(0, separator).trim()
          : '';
      (groups[phase] ??= []).add(step);
    }
    return groups;
  }

  double get progress => done
      ? 1
      : steps.isEmpty
          ? 0
          : checked / steps.length;
  bool get late => !done && due.isBefore(DateTime.now());
  Json toJson() => {
        'title': title,
        'kind': kind.name,
        'original': original.toIso8601String(),
        'course': course,
        'notes': notes,
        'location': location,
        'done': done,
        'reminder': reminder,
        'steps': steps,
        'extensions': [
          for (final e in extensions) [e.$1.toIso8601String(), e.$2],
        ],
      };
  factory Activity.read(Json m) => Activity(
        m['title'],
        Kind.values.byName(m['kind']),
        DateTime.parse(m['original']),
        course: m['course'],
        notes: m['notes'],
        location: m['location'],
        done: m['done'],
        reminder: m['reminder'],
      )
        ..steps = Map<String, bool>.from(m['steps'])
        ..extensions = [
          for (final e in m['extensions'])
            (DateTime.parse(e[0]), e[1] as String),
        ];
}

class Term {
  String title;
  DateTime start, end;
  List<Course> courses = [];
  List<Activity> items = [];
  Term(this.title, this.start, this.end);
  int get credits => courses.fold(0, (sum, c) => sum + c.credits);
  Course? course(String id) => courses.where((c) => c.id == id).firstOrNull;
  List<Activity> sorted([String? id]) =>
      items.where((a) => id == null || a.course == id).toList()
        ..sort((a, b) => a.due.compareTo(b.due));
  List<(Course, Session)> slots(int weekday) => [
        for (final c in courses)
          for (final s in c.sessions)
            if (s.weekday == weekday) (c, s),
      ]..sort((a, b) => a.$2.start.compareTo(b.$2.start));
  Json toJson() => {
        'title': title,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'courses': courses,
        'items': items,
      };
  factory Term.read(Json m) =>
      Term(m['title'], DateTime.parse(m['start']), DateTime.parse(m['end']))
        ..courses = [for (final c in m['courses']) Course.read(c)]
        ..items = [for (final a in m['items']) Activity.read(a)];
}

class Planner {
  bool dark = false, en = false, welcome = true, alerts = false;
  String name = 'حسین احمدی',
      major = 'مهندسی کامپیوتر',
      student = '401105548',
      gpa = '18.45';
  List<Term> terms;
  Planner(this.terms);
  Term get active => terms.first;
  String encode() => jsonEncode({
        'version': 1,
        'dark': dark,
        'en': en,
        'welcome': welcome,
        'alerts': alerts,
        'name': name,
        'student': student,
        'major': major,
        'gpa': gpa,
        'terms': terms,
      });
  factory Planner.decode(String raw) {
    final m = jsonDecode(raw);
    if (m['version'] != 1 || m['terms'].isEmpty) throw FormatException();
    final terms = [for (final t in m['terms']) Term.read(t)];
    for (final term in terms) {
      final ids = <String>{};
      if (term.end.isBefore(term.start)) throw const FormatException();
      for (final c in term.courses) {
        if (c.id.isEmpty || !ids.add(c.id) || c.credits < 1 || c.credits > 6) {
          throw const FormatException();
        }
      }
      for (final item in term.items) {
        if ((item.kind == Kind.event
                ? item.course.isNotEmpty
                : !ids.contains(item.course)) ||
            !const {-1, 0, 15, 60, 1440}.contains(item.reminder)) {
          throw const FormatException();
        }
        var last = item.original;
        for (final change in item.extensions) {
          if (!change.$1.isAfter(last)) throw const FormatException();
          last = change.$1;
        }
      }
    }
    return Planner(terms)
      ..dark = m['dark']
      ..en = m['en']
      ..welcome = m['welcome']
      ..alerts = m['alerts']
      ..name = m['name']
      ..student = m['student']
      ..major = m['major']
      ..gpa = m['gpa'];
  }
  factory Planner.sample() {
    final now = DateTime.now();
    final t = Term('نیم‌سال اول ۱۴۰۵', day(now, -60), day(now, 70));
    t.courses = [
      Course('1', 'ساختمان داده‌ها', 'CE204', 'دکتر محمدی', 3, 0, [
        for (final d in {6, 1, now.weekday})
          Session(d, 480, 600, 'کلاس ۱۰۲', 'درخت متعادل AVL'),
      ]),
      Course('2', 'سیستم‌های عامل', 'CE301', 'دکتر حسینی', 3, 1, [
        for (final d in {1, 3, now.weekday}) Session(d, 810, 930, 'کلاس ۲۰۴'),
      ]),
      Course('3', 'پایگاه داده‌ها', 'CE302', 'دکتر کریمی', 3, 2, [
        for (final d in [7, 2]) Session(d, 600, 720, 'کلاس ۲۰۱'),
      ]),
      Course('4', 'شبکه‌های کامپیوتری', 'CE401', 'مهندس اکبری', 3, 3, [
        Session(2, 840, 960, 'کلاس ۳۰۳'),
      ]),
      Course('5', 'طراحی وب', 'CE405', 'دکتر نوری', 3, 0, [
        Session(4, 600, 720, 'سایت دانشکده'),
      ]),
    ];
    t.items = [
      Activity(
        'تمرین ۳ • درخت AVL',
        Kind.assignment,
        day(now, -1, 23, 59),
        course: '1',
        reminder: 60,
      )
        ..extensions.add((day(now, 1, 23, 59), 'موافقت استاد'))
        ..steps = {
          'درج و حذف گره در درخت BST': true,
          'پیمایش درخت': true,
          'چرخش‌های چپ و راست AVL': false,
        },
      Activity(
        'میان‌ترم سیستم‌های عامل',
        Kind.exam,
        day(now, 5, 9),
        course: '2',
        location: 'تالار ۲',
        notes: 'زمان‌بندی CPU',
        reminder: 1440,
      ),
      Activity(
        'طراحی ساختار درخت جستجو',
        Kind.project,
        day(now, 9, 18),
        course: '1',
      )..steps = {
          'فاز ۱ / طراحی': true,
          'فاز ۲ / کدنویسی': false,
          'فاز ۲ / آزمون': false,
        },
      Activity(
        'تمرین ۳ طراحی وب',
        Kind.assignment,
        day(now, 0, 23, 59),
        course: '5',
      ),
      Activity('تمرین SQL', Kind.assignment, day(now, 7, 16), course: '3'),
      Activity('کوییز شبکه', Kind.quiz, day(now, 12, 10), course: '4'),
      Activity(
        'جلسه گروه مطالعه',
        Kind.event,
        day(now, 0, 17),
        location: 'کتابخانه',
      ),
    ];
    return Planner([t]);
  }
}
