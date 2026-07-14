const fs = require('fs');
const https = require('https');

const seedPath = './assets/data/quran_seed.json';

https.get('https://api.alquran.cloud/v1/quran/quran-uthmani', (res) => {
  let body = '';
  res.on('data', chunk => body += chunk);
  res.on('end', () => {
    try {
      const data = JSON.parse(body);
      const apiSurahs = data.data.surahs;
      
      const seedData = JSON.parse(fs.readFileSync(seedPath, 'utf8'));
      
      let ayahIndex = 0;
      for (const apiSurah of apiSurahs) {
        for (const apiAyah of apiSurah.ayahs) {
          // apiAyah has ruku and hizbQuarter
          if (ayahIndex < seedData.ayahs.length) {
            seedData.ayahs[ayahIndex].ruku_number = apiAyah.ruku;
            seedData.ayahs[ayahIndex].hizb_quarter = apiAyah.hizbQuarter;
            ayahIndex++;
          }
        }
      }
      
      // We do not format with spaces to keep file size small
      fs.writeFileSync(seedPath, JSON.stringify(seedData));
      console.log('Successfully added ruku and hizb metadata to quran_seed.json');
    } catch (e) {
      console.error(e);
    }
  });
}).on('error', (e) => {
  console.error(e);
});
