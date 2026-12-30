part of 'tarif_kutusu.dart';

Widget videoButton(BuildContext c, Recipe r) {
  final url = r.video['url']!;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      action(
        c,
        'Yapım videosunu izle',
        () async {
          try {
            await const MethodChannel('tarifkutusu/screen')
                .invokeMethod<void>('recipeVideo', url);
          } on PlatformException {
            if (c.mounted) videoFallback(c, url);
          } on MissingPluginException {
            if (c.mounted) videoFallback(c, url);
          }
        },
        icon: CupertinoIcons.play_rectangle,
        soft: true,
      ),
      gap(8),
      Text(
        'YouTube · ${r.video['author']!.split(' | ').first}',
        style: body(13, muted),
      ),
      gap(3),
      Text(
        [
          r.video['note']!,
          'Videodaki ölçü ve yöntemler değişebilir.',
        ].where((v) => v.isNotEmpty).join(' '),
        style: body(13, muted, FontWeight.w400),
      ),
    ],
  );
}

void videoFallback(BuildContext c, String url) {
  sheet(
    c,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('Video açılamadı'),
        SelectableText(url, style: body(15)),
        gap(14),
        action(c, 'Bağlantıyı kopyala', () async {
          await Clipboard.setData(ClipboardData(text: url));
          if (c.mounted) Navigator.pop(c);
        }),
      ],
    ),
  );
}

Widget guidePhoto(BuildContext c, Recipe recipe, DishPhoto pic) => Padding(
  padding: const EdgeInsets.only(bottom: 16),
  child: Press(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            AspectRatio(aspectRatio: 1.52, child: photo(pic.asset, radius: 22)),
            Positioned(
              right: 10,
              bottom: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: rad(20),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(9),
                  child: Icon(
                    CupertinoIcons.arrow_up_left_arrow_down_right,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
              ),
            ),
          ],
        ),
        gap(7),
        Text('${pic.kind} · ${pic.caption}', style: body(14, muted)),
      ],
    ),
    () => open(c, PhotoAlbum(recipe, recipe.position(pic.asset))),
    label: 'Fotoğrafı büyüt',
  ),
);

Widget moveList(BuildContext c, StepData step, double size) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final (i, move) in step.moves.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              alignment: Alignment.center,
              width: 29,
              height: 29,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: wash(MFColors.bright, .13),
              ),
              child: Text('${i + 1}', style: body(14, tone(c))),
            ),
            gap(11),
            Expanded(
              child: Text(
                move,
                style: body(size, ink, FontWeight.w500).copyWith(height: 1.52),
              ),
            ),
          ],
        ),
      ),
  ],
);

Widget cueCard(BuildContext c, StepData step, double size) => panel(
  Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(CupertinoIcons.eye, color: tone(c)),
      gap(11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nasıl anlarım?', style: body(size, tone(c), FontWeight.w800)),
            gap(5),
            Text(step.cue, style: body(size, tone(c))),
          ],
        ),
      ),
    ],
  ),
  color: wash(MFColors.bright, .08),
);
