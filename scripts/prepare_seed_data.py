"""
One-time data preparation script.
Merges arabic.json (Uthmani text) + urdu.json (Jalandhri translation)
from alquran.cloud into a single quran_seed.json file matching our
Flutter app's Ayah / Surah / Para models.

Run once. Output: quran_seed.json (bundle this into Flutter assets/data/).
"""

import json

with open("arabic.json", encoding="utf-8") as f:
    arabic_data = json.load(f)["data"]["surahs"]

with open("urdu.json", encoding="utf-8") as f:
    urdu_data = json.load(f)["data"]["surahs"]

assert len(arabic_data) == len(urdu_data) == 114

surahs_out = []
ayahs_out = []
para_boundaries = {}  # para_number -> {start: (surah, ayah_in_surah), end: (surah, ayah_in_surah)}

global_ayah_counter = 0

for s_idx in range(114):
    a_surah = arabic_data[s_idx]
    u_surah = urdu_data[s_idx]

    surah_number = a_surah["number"]
    assert surah_number == u_surah["number"]

    a_ayahs = a_surah["ayahs"]
    u_ayahs = u_surah["ayahs"]
    assert len(a_ayahs) == len(u_ayahs)

    total_ayahs = len(a_ayahs)
    starting_para_number = a_ayahs[0]["juz"]

    surahs_out.append({
        "surah_number": surah_number,
        "english_name": a_surah["englishName"],
        "arabic_name": a_surah["name"],
        "total_ayahs": total_ayahs,
        "starting_para_number": starting_para_number,
    })

    for a_ayah, u_ayah in zip(a_ayahs, u_ayahs):
        global_ayah_counter += 1
        ayah_num_in_surah = a_ayah["numberInSurah"]
        para_number = a_ayah["juz"]

        # Audio file naming convention used by everyayah.com-style CDNs:
        # SSSAAA.mp3 -> Surah zero-padded to 3, Ayah-in-surah zero-padded to 3
        audio_file_name = f"{surah_number:03d}{ayah_num_in_surah:03d}.mp3"

        ayahs_out.append({
            "global_ayah_number": global_ayah_counter,
            "ayah_number_in_surah": ayah_num_in_surah,
            "surah_number": surah_number,
            "para_number": para_number,
            "arabic_text": a_ayah["text"].strip("\ufeff").strip(),
            "urdu_text": u_ayah["text"].strip(),
            "arabic_audio_file": audio_file_name,
            "urdu_audio_file": audio_file_name,  # Urdu audio uses same naming, different base folder
        })

        # Track Para boundaries as we go
        if para_number not in para_boundaries:
            para_boundaries[para_number] = {
                "start_surah_number": surah_number,
                "start_ayah_number_in_surah": ayah_num_in_surah,
                "end_surah_number": surah_number,
                "end_ayah_number_in_surah": ayah_num_in_surah,
            }
        else:
            para_boundaries[para_number]["end_surah_number"] = surah_number
            para_boundaries[para_number]["end_ayah_number_in_surah"] = ayah_num_in_surah

paras_out = []
for para_number in sorted(para_boundaries.keys()):
    b = para_boundaries[para_number]
    paras_out.append({
        "para_number": para_number,
        "start_surah_number": b["start_surah_number"],
        "start_ayah_number_in_surah": b["start_ayah_number_in_surah"],
        "end_surah_number": b["end_surah_number"],
        "end_ayah_number_in_surah": b["end_ayah_number_in_surah"],
    })

assert len(paras_out) == 30
assert global_ayah_counter == 6236, f"Expected 6236 ayahs, got {global_ayah_counter}"

output = {
    "surahs": surahs_out,
    "ayahs": ayahs_out,
    "paras": paras_out,
}

with open("quran_seed.json", "w", encoding="utf-8") as f:
    json.dump(output, f, ensure_ascii=False)

print(f"Done. Surahs: {len(surahs_out)}, Ayahs: {len(ayahs_out)}, Paras: {len(paras_out)}")
