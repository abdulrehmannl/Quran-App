// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

void main() async {
  final seedFile = File('assets/data/quran_seed.json');
  if (!seedFile.existsSync()) {
    print('Seed file not found.');
    return;
  }

  print('Fetching from API...');
  final request = await HttpClient().getUrl(Uri.parse('https://api.alquran.cloud/v1/quran/quran-uthmani'));
  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();
  
  final data = json.decode(body);
  final apiSurahs = data['data']['surahs'] as List;

  print('Reading seed file...');
  final seedContent = seedFile.readAsStringSync();
  final seedData = json.decode(seedContent);
  final seedAyahs = seedData['ayahs'] as List;

  int ayahIndex = 0;
  for (final apiSurah in apiSurahs) {
    final ayahs = apiSurah['ayahs'] as List;
    for (final apiAyah in ayahs) {
      if (ayahIndex < seedAyahs.length) {
        seedAyahs[ayahIndex]['ruku_number'] = apiAyah['ruku'];
        seedAyahs[ayahIndex]['hizb_quarter'] = apiAyah['hizbQuarter'];
        ayahIndex++;
      }
    }
  }

  print('Writing back to seed file...');
  // Write compact JSON
  seedFile.writeAsStringSync(json.encode(seedData));
  print('Successfully added ruku and hizb metadata to quran_seed.json');
}
