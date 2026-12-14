import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'model.dart';
part 'components.dart';
part 'academic.dart';
part 'calendar.dart';
part 'settings.dart';
part 'forms.dart';

const platform = MethodChannel('campus/offline');
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final raw = await platform.invokeMethod<String>('load');
  runApp(Campus(raw == null ? Planner.sample() : Planner.decode(raw)));
}

class Campus extends StatefulWidget {
  final Planner planner;
  final bool splash;
  const Campus(this.planner, {super.key, this.splash = true});
  @override
  State<Campus> createState() => _CampusState();
}

class _CampusState extends State<Campus> with WidgetsBindingObserver {
  late Planner p = widget.planner;
  late bool loading = widget.splash;
  bool setup = false;
  final nav = GlobalKey<NavigatorState>();
  final messenger = GlobalKey<ScaffoldMessengerState>();
  BuildContext get ui => nav.currentContext!;
  int index = 0, filter = 0, tab = 0, weekday = DateTime.now().weekday;
  String query = '', page = '';
  Course? selected;
  Term? archive;
  Term get term => archive ?? p.active;
  DateTime date = day(DateTime.now());
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (loading)
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => loading = false);
      });
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  void update(VoidCallback fn) => setState(fn);
  void toast(String message) => messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  Future<void> save() async {
    update(() {});
    try {
      await platform.invokeMethod('save', p.encode());
    } catch (_) {
      toast(tr('ذخیره انجام نشد', 'Save failed'));
    }
  }

  void go(int i, {String sub = '', Course? course, int section = 0}) {
    update(() {
      index = i;
      page = sub;
      selected = course;
      tab = section;
      filter = 0;
      query = '';
      if (sub != 'archive' && course == null) archive = null;
      if (i == 1) weekday = DateTime.now().weekday;
    });
  }

  void back() {
    if (selected != null && archive != null) {
      go(4, sub: 'archive');
    } else if (page == 'archive') {
      go(4, sub: 'terms');
    } else {
      go(index);
    }
  }

  String tr(String fa, String en) => p.en ? en : fa;
  String numText(Object n) => p.en
      ? '$n'
      : '$n'.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
        );
  String kind(Kind k) => tr(
        ['تمرین', 'پروژه', 'امتحان', 'کوییز', 'رویداد'][k.index],
        ['Assignment', 'Project', 'Exam', 'Quiz', 'Event'][k.index],
      );
  List<int> get week => p.en ? [1, 2, 3, 4, 5, 6, 7] : [6, 7, 1, 2, 3, 4, 5];
  String dow(int d) => tr(
        [
          'دوشنبه',
          'سه‌شنبه',
          'چهارشنبه',
          'پنجشنبه',
          'جمعه',
          'شنبه',
          'یکشنبه'
        ][d - 1],
        ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d - 1],
      );
  String fmt(DateTime d, {bool year = false, bool month = false}) {
    final j = Jalali.fromDateTime(d);
    final name = tr(
      j.formatter.mN,
      [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ][d.month - 1],
    );
    return numText(
      '${month ? '' : '${p.en ? d.day : j.day} '}$name${year ? ' ${p.en ? d.year : j.year}' : ''}',
    );
  }

  Color get bg => Color(p.dark ? 0xff10141d : 0xfff8fafc);
  Color get panel => Color(p.dark ? 0xff202a39 : 0xffffffff);
  Color get bar => Color(p.dark ? 0xff171e2a : 0xffffffff);
  Color get line => Color(p.dark ? 0xff303b4c : 0xffe2e8f0);
  Color get ink => Color(p.dark ? 0xfff1f5f9 : 0xff0f172a);
  Color get muted => Color(p.dark ? 0xffaab6c5 : 0xff475569);
  Color accent([int i = 0]) => Color(
        (p.dark
            ? [0xff8ab4f8, 0xff5eead4, 0xffc084fc, 0xfffbbf24]
            : [0xff2563eb, 0xff0d9488, 0xff7c3aed, 0xffb45309])[i],
      );
  Color tint([int i = 0]) => Color(
        (p.dark
            ? [0xff233b63, 0xff123d3c, 0xff4c1d95, 0xff45260a]
            : [0xffeff6ff, 0xfff0fdfa, 0xfff5f3ff, 0xfffffbeb])[i],
      );
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent(),
      brightness: p.dark ? Brightness.dark : Brightness.light,
    ).copyWith(primary: accent(), surface: panel, onSurface: ink);
    return MaterialApp(
      navigatorKey: nav,
      scaffoldMessengerKey: messenger,
      debugShowCheckedModeBanner: false,
      title: '401105548',
      locale: Locale(p.en ? 'en' : 'fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: scheme,
        fontFamily: tr('Vazirmatn', 'Inter'),
        fontFamilyFallback: const ['Vazirmatn'],
        scaffoldBackgroundColor: bg,
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: Builder(
        builder: (ctx) => loading || p.welcome ? welcome() : shell(),
      ),
    );
  }

  Widget shell() {
    final nested = selected != null || page.isNotEmpty;
    final (title, sub, body, action) = selected != null
        ? details(selected!)
        : switch (page) {
            'search' => searchPage(),
            'terms' => termsPage(),
            'archive' => courses(),
            'backup' => backupPage(),
            'alerts' => alertsPage(),
            _ => [home, timetable, courses, calendar, profile][index](),
          };
    final labels = [
      tr('خانه', 'Home'),
      tr('برنامه', 'Schedule'),
      tr('دروس', 'Courses'),
      tr('تقویم', 'Calendar'),
      tr('پروفایل', 'Profile'),
    ];
    const icons = [
      Icons.home_outlined,
      Icons.calendar_month_outlined,
      Icons.menu_book_outlined,
      Icons.calendar_today_outlined,
      Icons.person_outline,
    ];
    return PopScope(
      canPop: !nested && index == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) {
          if (nested) {
            back();
          } else {
            go(0);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: bar,
          surfaceTintColor: bar,
          toolbarHeight: 72,
          automaticallyImplyLeading: false,
          titleSpacing: 16,
          shape: Border(bottom: BorderSide(color: line)),
          title: Row(
            children: [
              if (nested)
                IconButton(
                  onPressed: back,
                  icon: const Icon(Icons.arrow_back),
                  style: IconButton.styleFrom(backgroundColor: bg),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(title, 16, bold: true, limit: 1),
                    txt(sub, 12, color: muted, limit: 1),
                  ],
                ),
              ),
              if (action != null) action,
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                key: ValueKey('$page-$index-${selected?.id}'),
                padding: const EdgeInsets.all(16),
                children: body,
              ),
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: bar,
            border: Border(top: BorderSide(color: line)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 72,
              child: Row(
                children: [
                  for (int i = 0; i < 5; i++)
                    Expanded(
                      child: InkWell(
                        onTap: () => go(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icons[i],
                              size: 22,
                              color: i == index ? accent() : muted,
                            ),
                            const SizedBox(height: 3),
                            txt(
                              labels[i],
                              10,
                              color: i == index ? accent() : muted,
                              bold: i == index,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef Screen = (String, String, List<Widget>, Widget?);
