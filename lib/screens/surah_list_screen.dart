import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models/surah.dart';
import '../providers/quran_provider.dart';
import '../widgets/favorite_surah_button.dart';
import 'reading_screen.dart';

/// Second screen: shows the Surahs that belong to a specific Para.
///
/// Tapping a Surah opens [ReadingScreen] for that Surah's full text
/// (the full Surah is shown there, not just the portion within this Para,
/// since a Surah reads as one continuous unit).
class SurahListScreen extends StatefulWidget {
  final int paraNumber;

  const SurahListScreen({super.key, required this.paraNumber});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<QuranProvider>().loadSurahsForPara(widget.paraNumber);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Para ${widget.paraNumber}'),
        centerTitle: true,
      ),
      body: Consumer<QuranProvider>(
        builder: (context, provider, _) {
          if (provider.isLoadingSurahs) {
            return const Center(child: CircularProgressIndicator());
          }

          // Guard against an empty list BEFORE the first load completes.
          // Because loadSurahsForPara() is posted via addPostFrameCallback,
          // the very first build sees isLoadingSurahs==false AND an empty
          // list — which would flash "No Surahs found" for one frame.
          // Treating a still-empty list the same as loading avoids this.
          if (provider.surahsInSelectedPara.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: provider.surahsInSelectedPara.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final Surah surah = provider.surahsInSelectedPara[index];
              return _SurahListTile(surah: surah);
            },
          );
        },
      ),
    );
  }
}

class _SurahListTile extends StatelessWidget {
  final Surah surah;

  const _SurahListTile({required this.surah});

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
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    surah.arabicName,
                    style: const TextStyle(fontSize: 18),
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
