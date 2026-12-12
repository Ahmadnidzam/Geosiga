import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/geosiga_api.dart';
import '../../core/open_link.dart';
import '../../core/theme.dart';
import '../education/education_page.dart';
import '../news/news_page.dart';

/// Five latest official releases and the education materials on the home
/// page (UI-07). Titles are as published.
class HomeHighlights extends StatefulWidget {
  const HomeHighlights({
    super.key,
    required this.api,
    required this.onAllNews,
    required this.onAllEducation,
  });

  final GeosigaApi api;
  final VoidCallback onAllNews;
  final VoidCallback onAllEducation;

  @override
  State<HomeHighlights> createState() => HomeHighlightsState();
}

class HomeHighlightsState extends State<HomeHighlights> {
  Payload? _news, _education;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final results = await Future.wait([_load('news'), _load('education')]);
    if (!mounted) return;
    setState(() {
      _news = results[0] ?? _news;
      _education = results[1] ?? _education;
    });
  }

  Future<Payload?> _load(String path) async {
    try {
      return await widget.api.load(path);
    } on Exception {
      return null; // nothing stored yet: the section says so
    }
  }

  List<Map<String, dynamic>> _top(Payload? p, String key) =>
      ((p?.body[key] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .take(5)
          .toList();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final news = _top(_news, 'news');
    final lessons = _top(_education, 'materials');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading('Berita terbaru', widget.onAllNews),
        if (news.isEmpty)
          Text('Belum ada berita tersimpan.', style: t.bodyMedium)
        else ...[
          _Rail([
            for (final n in news)
              _Tile(
                icon: Icons.campaign_outlined,
                kicker: NewsPage.kindLabel(n['kind']),
                title: '${n['title']}',
                foot: 'Terbit ${fmtTime(n['published_at'])}',
                onTap: n['url'] == null
                    ? widget.onAllNews
                    : () => openLink(context, '${n['url']}'),
              ),
          ]),
          const SizedBox(height: 6),
          Text(
            'Sumber: MAGMA Indonesia, PVMBG${_news!.notCurrent ? ' · bukan daftar terkini' : ''}',
            style: t.bodySmall,
          ),
        ],
        _Heading('Edukasi', widget.onAllEducation),
        if (lessons.isEmpty)
          Text('Belum ada materi dari pemda/BPBD.', style: t.bodyMedium)
        else
          _Rail([
            for (final m in lessons)
              _Tile(
                icon: Icons.menu_book_outlined,
                kicker: 'Materi',
                title: '${m['title']}',
                foot: '${m['source']} · ${fmtDate(m['updated_at'])}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EducationDetailPage(
                      api: widget.api,
                      id: m['id'] as int,
                    ),
                  ),
                ),
              ),
          ]),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, this.onAll);

  final String text;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        TextButton(
          onPressed: onAll,
          child: Text('Lihat semua', semanticsLabel: 'Lihat semua $text'),
        ),
      ],
    ),
  );
}

/// Sideways row of equal-height cards; grows with the user's text size.
class _Rail extends StatelessWidget {
  const _Rail(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, c) in children.indexed)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 12),
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width.clamp(0, 420) * 0.7,
                child: c,
              ),
            ),
        ],
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.kicker,
    required this.title,
    required this.foot,
    required this.onTap,
  });

  final IconData icon;
  final String kicker, title, foot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: Palette.brandDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      kicker,
                      style: t.bodySmall?.copyWith(
                        color: Palette.brandDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: t.titleMedium,
              ),
              const Spacer(),
              const SizedBox(height: 8),
              Text(foot, style: t.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
