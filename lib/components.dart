part of 'main.dart';

const gap = SizedBox(height: 12);
const space = SizedBox(width: 8);

extension Components on _CampusState {
  Widget txt(
    String s,
    double size, {
    bool bold = false,
    Color? color,
    int? limit,
  }) =>
      Text(
        numText(s),
        maxLines: limit,
        overflow: limit == null ? null : TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: size,
          height: 1.55,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          color: color ?? ink,
        ),
      );
  Widget button(IconData icon, VoidCallback press, String hint) => IconButton(
        tooltip: hint,
        onPressed: press,
        icon: Icon(icon, size: 21, color: accent()),
        style: IconButton.styleFrom(backgroundColor: bg),
      );
  Widget add(VoidCallback press) =>
      button(Icons.add, press, tr('افزودن', 'Add'));
  Widget box(
    Widget child, {
    VoidCallback? tap,
    double height = 0,
    double pad = 12,
    Color? fill,
    Color? border,
    double radius = 14,
  }) {
    final r = BorderRadius.circular(radius);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: fill ?? panel,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: border ?? line),
        ),
        child: InkWell(
          borderRadius: r,
          onTap: tap,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            alignment: AlignmentDirectional.centerStart,
            padding: EdgeInsets.all(pad),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget badge(String s, [int i = 0]) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: tint(i),
          borderRadius: BorderRadius.circular(6),
        ),
        child: txt(s, 11, bold: true, color: accent(i)),
      );
  Widget section(String title, {String? link, VoidCallback? tap}) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 2),
        child: Row(
          children: [
            Expanded(child: txt(title, 14, bold: true)),
            if (link != null)
              InkWell(
                onTap: tap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    txt(link, 11, color: accent(), bold: true),
                    Icon(Icons.chevron_right, size: 15, color: accent()),
                  ]),
                ),
              ),
          ],
        ),
      );
  Widget rowCard(
    String title,
    String subtitle,
    String tag,
    int color,
    VoidCallback tap, {
    String extra = '',
    double height = 84,
  }) =>
      box(
        Row(
          children: [
            Container(
              width: 5,
              height: height - 24,
              decoration: BoxDecoration(
                color: accent(color),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            space,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  txt(title, 13, bold: true),
                  if (subtitle != '') txt(subtitle, 11, color: muted),
                  if (extra != '') txt(extra, 11, color: accent(color)),
                ],
              ),
            ),
            space,
            badge(tag, color),
          ],
        ),
        tap: tap,
        height: height,
      );
  Widget empty() => box(
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, color: muted),
            space,
            txt(tr('موردی برای نمایش نیست', 'Nothing here yet'), 13,
                color: muted),
          ],
        ),
        height: 82,
      );
  Widget choices(List<String> labels, int value, ValueChanged<int> change) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (i, label) in labels.indexed)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 7),
                  child: InkWell(
                    onTap: () => change(i),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: i == value ? tint() : bg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: i == value ? accent() : line),
                      ),
                      child: txt(
                        label,
                        11,
                        color: i == value ? accent() : muted,
                        bold: true,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
  Widget searchField(String hint) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: query,
          onChanged: (s) => update(() => query = s),
          style: TextStyle(fontSize: 13, color: ink),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search, size: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: line),
            ),
            contentPadding: const EdgeInsets.all(10),
          ),
        ),
      );
  Widget setting(IconData icon, String title, String value, VoidCallback tap) =>
      box(
        Row(
          children: [
            Icon(icon, size: 20, color: accent()),
            space,
            Expanded(child: txt(title, 13, bold: true)),
            if (value.isNotEmpty) Flexible(child: txt(value, 11, color: muted)),
            Icon(Icons.chevron_right, color: muted, size: 18),
          ],
        ),
        height: 52,
        tap: tap,
        radius: 12,
      );
  Widget primary(String title, VoidCallback tap) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: tap,
          child: Text(title, textAlign: TextAlign.center),
        ),
      );
  Future<bool> confirm(String title, String body) async =>
      await showDialog<bool>(
        context: ui,
        builder: (ctx) => AlertDialog(
          title: txt(title, 16, bold: true),
          content: txt(body, 14),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('انصراف', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('تأیید', 'Confirm')),
            ),
          ],
        ),
      ) ??
      false;
}
