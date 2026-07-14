// ignore_for_file: avoid_print, unused_import
import 'dart:io'; import 'dart:async'; void main() async { var request = await HttpClient().getUrl(Uri.parse('https://github.com/quran/quran.com-frontend/raw/master/public/fonts/quran/indopak/indopak-v4.ttf')); var response = await request.close(); await response.pipe(File('assets/fonts/Indopak.ttf').openWrite()); print('Downloaded Indopak'); }
