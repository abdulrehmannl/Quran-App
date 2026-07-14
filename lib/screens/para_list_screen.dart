import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/juz_names.dart';
import '../data/models/ayah.dart';
import '../data/models/para.dart';
import '../data/models/surah.dart';
import '../providers/quran_provider.dart';
import '../widgets/favorite_surah_button.dart';
import '../widgets/settings_drawer.dart';
import 'reading_screen.dart';
import 'surah_list_screen.dart';

/// First screen of the app: two tabs — **Paras** (30 Juz) and **Surahs** (114).
///
/// Tapping a Para opens [SurahListScreen]; tapping a Surah directly opens
/// [ReadingScreen] without an intermediate Para selection step.
class ParaListScreen extends StatelessWidget {
  const ParaListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        drawer: const SettingsDrawer(),
        appBar: AppBar(
          title: const Text('Quran App'),
          centerTitle: true,
          bottom: const TabBar(
            labelStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            unselectedLabelStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            tabs: [
              Tab(text: 'Paras'),
              Tab(text: 'Surahs'),
              Tab(text: 'Saved'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ParasTab(),
            _SurahsTab(),
            _SavedTab(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paras tab
// ---------------------------------------------------------------------------

class _ParasTab extends StatefulWidget {
  const _ParasTab();

  @override
  State<_ParasTab> createState() => _ParasTabState();
}

class _ParasTabState extends State<_ParasTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<QuranProvider>().loadParas();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<QuranProvider>(
      builder: (context, provider, _) {
        if (provider.isLoadingParas) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.paras.isEmpty) {
          return const Center(
            child: Text(
              'Could not load Quran data.',
              style: TextStyle(fontSize: 18),
            ),
          );
        }

        // Show "Continue Reading" banner at the top of the Paras tab if a
        // last-read surah is known.
        final lastRead = provider.lastReadSurahNumber;

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: provider.paras.length + (lastRead != null ? 1 : 0),
          separatorBuilder: (context, index) {
            if (lastRead != null && index == 0) {
              return const SizedBox(height: 4);
            }
            return const Divider(height: 1);
          },
          itemBuilder: (context, index) {
            // Banner occupies index 0 when present.
            if (lastRead != null) {
              if (index == 0) {
                return _ContinueReadingBanner(surahNumber: lastRead);
              }
              // Shift para index down by 1.
              final Para para = provider.paras[index - 1];
              return _ParaListTile(para: para);
            }
            final Para para = provider.paras[index];
            return _ParaListTile(para: para);
          },
        );
      },
    );
  }
}

/// A prominent card shown at the top of the Paras tab when the user has
/// previously opened a Surah.  Tapping it jumps straight back to that Surah.
class _ContinueReadingBanner extends StatelessWidget {
  final int surahNumber;

  const _ContinueReadingBanner({required this.surahNumber});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<QuranProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReadingScreen(
                    surahNumber: surahNumber,
                    initialAyahIndex: provider.lastReadAyahIndex,
                    initialViewModeIndex: provider.lastReadViewModeIndex,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: FutureBuilder<Surah?>(
                future: provider.getSurahByNumber(surahNumber),
                builder: (context, snapshot) {
                  final surahName = snapshot.data?.englishName ?? 'Surah';
                  return Row(
                    children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onPrimary.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.menu_book_rounded,
                            color: theme.colorScheme.onPrimary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Continue Reading',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                surahName,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: theme.colorScheme.onPrimary.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: theme.colorScheme.onPrimary,
                          size: 20,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParaListTile extends StatelessWidget {
  final Para para;

  const _ParaListTile({required this.para});

  @override
  Widget build(BuildContext context) {
    final names = JuzNames.forPara(para.paraNumber);

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SurahListScreen(paraNumber: para.paraNumber),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: Text(
                '${para.paraNumber}',
                style: TextStyle(
                    fontSize: 15, 
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSecondary),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    names.english,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    names.arabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: 'Indopak',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surahs tab  (with search)
// ---------------------------------------------------------------------------

/// Shows all 114 Surahs with a real-time search bar at the top.
/// Uses [AutomaticKeepAliveClientMixin] so the scroll position and search
/// query are preserved when the user switches tabs and comes back.
class _SurahsTab extends StatefulWidget {
  const _SurahsTab();

  @override
  State<_SurahsTab> createState() => _SurahsTabState();
}

class _SurahsTabState extends State<_SurahsTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<QuranProvider>().loadAllSurahs();
    });
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Surah> _filtered(List<Surah> all) {
    if (_query.isEmpty) return all;
    return all.where((s) {
      return s.englishName.toLowerCase().contains(_query) ||
          s.arabicName.contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by AutomaticKeepAliveClientMixin
    return Consumer<QuranProvider>(
      builder: (context, provider, _) {
        if (provider.isLoadingAllSurahs || provider.allSurahs.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final surahs = _filtered(provider.allSurahs);

        return Column(
          children: [
            // ── Search bar ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search Surah by name…',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 16),
                ),
              ),
            ),
            // ── Surah list ────────────────────────────────────────────────
            Expanded(
              child: surahs.isEmpty
                  ? const Center(child: Text('No surahs found.'))
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: surahs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        return _AllSurahListTile(surah: surahs[index]);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _AllSurahListTile extends StatelessWidget {
  final Surah surah;

  const _AllSurahListTile({required this.surah});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ReadingScreen(
              surahNumber: surah.surahNumber,
              initialViewModeIndex: context.read<QuranProvider>().lastReadViewModeIndex,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: Text(
                '${surah.surahNumber}',
                style: TextStyle(
                    fontSize: 15, 
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSecondary),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.englishName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    surah.arabicName,
                    style: const TextStyle(
                      fontFamily: 'Indopak',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                ],
              ),
            ),
            FavoriteSurahButton(surahNumber: surah.surahNumber),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Saved tab  (Bookmarks and Favorites)
// ---------------------------------------------------------------------------

class _SavedTab extends StatefulWidget {
  const _SavedTab();

  @override
  State<_SavedTab> createState() => _SavedTabState();
}

class _SavedTabState extends State<_SavedTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Consumer<QuranProvider>(
      builder: (context, provider, _) {
        final favSurahs = provider.favoriteSurahs.toList()..sort();
        final bookmarkedAyahs = provider.bookmarkedAyahs;

        if (favSurahs.isEmpty && bookmarkedAyahs.isEmpty) {
          return const Center(
            child: Text(
              'No favorites or bookmarks yet.\nStar a Surah or bookmark a verse!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            if (favSurahs.isNotEmpty) ...[
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Favorite Surahs',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.25,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final surahNumber = favSurahs[index];
                      return FutureBuilder<Surah?>(
                        future: provider.getSurahByNumber(surahNumber),
                        builder: (context, snapshot) {
                          final surah = snapshot.data;
                          if (surah == null) return const SizedBox();
                          return _FavoriteSurahCard(surah: surah);
                        },
                      );
                    },
                    childCount: favSurahs.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 10)),
            ],
            if (bookmarkedAyahs.isNotEmpty) ...[
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Bookmarked Verses',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index == 0) {
                      return FutureBuilder<List<Ayah>>(
                        future: provider.getBookmarkedAyahsList(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                          final ayahs = snapshot.data!;
                          return Column(
                            children: ayahs.map((a) => _BookmarkedAyahTile(ayah: a)).toList(),
                          );
                        },
                      );
                    }
                    return null;
                  },
                  childCount: 1,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _FavoriteSurahCard extends StatelessWidget {
  final Surah surah;
  const _FavoriteSurahCard({required this.surah});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ReadingScreen(
              surahNumber: surah.surahNumber,
              initialViewModeIndex: context.read<QuranProvider>().lastReadViewModeIndex,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              surah.arabicName,
              style: const TextStyle(
                fontFamily: 'Indopak',
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              surah.englishName,
              style: const TextStyle(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '${surah.totalAyahs} Ayahs',
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkedAyahTile extends StatelessWidget {
  final Ayah ayah;
  const _BookmarkedAyahTile({required this.ayah});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ReadingScreen(
              surahNumber: ayah.surahNumber,
              initialAyahIndex: ayah.ayahNumberInSurah - 1, // 0-indexed
              initialViewModeIndex: 1, // Verse view
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FutureBuilder<Surah?>(
                  future: context.read<QuranProvider>().getSurahByNumber(ayah.surahNumber),
                  builder: (context, snapshot) {
                    final surahName = snapshot.data?.englishName ?? 'Surah ${ayah.surahNumber}';
                    return Text(
                      '$surahName • Ayah ${ayah.ayahNumberInSurah}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                  onPressed: () {
                    context.read<QuranProvider>().toggleBookmark(ayah.globalAyahNumber);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Bookmark removed'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              ayah.arabicText,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
              style: const TextStyle(
                fontFamily: 'Indopak',
                fontSize: 24,
                height: 2.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
