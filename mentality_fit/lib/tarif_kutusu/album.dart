part of 'tarif_kutusu.dart';

class PhotoAlbum extends StatefulWidget {
  final Recipe recipe;
  final int initial;
  const PhotoAlbum(this.recipe, this.initial, {super.key});
  @override
  State<PhotoAlbum> createState() => _PhotoAlbumState();
}

class _PhotoAlbumState extends State<PhotoAlbum> {
  late final pages = PageController(initialPage: widget.initial);
  final strip = ScrollController();
  late int index = widget.initial;
  @override
  void dispose() {
    strip.dispose();
    pages.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) centerThumb(index);
    });
  }

  void centerThumb(int i) {
    if (!strip.hasClients) return;
    final x = (i * 64 + 32 - strip.position.viewportDimension / 2).clamp(
      0.0,
      strip.position.maxScrollExtent,
    );
    if (still(context)) {
      strip.jumpTo(x);
    } else {
      strip.animateTo(
        x,
        duration: pace(context, 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void go(int i) {
    if (still(context)) {
      pages.jumpToPage(i);
      return;
    }
    pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext c) {
    final r = widget.recipe;
    final files = [for (final entry in r.gallery) entry.pic.asset];
    final captions = [for (final entry in r.gallery) entry.pic.caption];
    final tiny = MediaQuery.sizeOf(c).height < 460;
    final selected = r.gallery[index];
    final label = index == 0
        ? 'Sunum'
        : 'Adım ${selected.step} · ${selected.pic.kind}';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xff000000),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    circle(
                      CupertinoIcons.xmark,
                      'Albümü kapat',
                      () => Navigator.pop(c),
                    ),
                    Expanded(
                      child: Text(
                        '${index + 1} / ${files.length}',
                        textAlign: TextAlign.center,
                        style: body(15, Colors.white),
                      ),
                    ),
                    circle(
                      CupertinoIcons.info,
                      'Kaynaklar',
                      () => sources(c, r),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: pages,
                  itemCount: files.length,
                  onPageChanged: (i) {
                    setState(() => index = i);
                    centerThumb(i);
                  },
                  itemBuilder: (_, i) => InteractiveViewer(
                    maxScale: 4,
                    child: Image.asset(
                      'assets/tarif_kutusu/images/${files[i]}.webp',
                      fit: BoxFit.contain,
                      semanticLabel: captions[i],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '$label  ·  ${captions[index]}',
                    textAlign: TextAlign.center,
                    maxLines: tiny ? 1 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: body(15, Colors.white),
                  ),
                ),
              ),
              SingleChildScrollView(
                controller: strip,
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, name) in files.indexed)
                      Semantics(
                        selected: i == index,
                        child: Press(
                          AnimatedContainer(
                            duration: pace(c, 220),
                            margin: const EdgeInsets.all(3),
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: rad(17),
                              border: Border.all(
                                color: index == i
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: photo(
                              name,
                              width: 48,
                              height: 48,
                              radius: 12,
                            ),
                          ),
                          () => go(i),
                          label: i == 0
                              ? 'Sunum'
                              : 'Adım ${r.gallery[i].step} · ${captions[i]}',
                        ),
                      ),
                  ],
                ),
              ),
              if (!tiny) gap(18),
            ],
          ),
        ),
      ),
    );
  }
}
