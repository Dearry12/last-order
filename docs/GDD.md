# Game Design Document — Last Order

> **Tagline:** One command. No second chances.

## 1. Ikhtisar Proyek

| Elemen | Keterangan |
|---|---|
| Judul Kerja | Last Order |
| Referensi Utama | *I Became the Tyrant of a Defense Game* dan *Pick Me Up, Infinite Gacha* |
| Genre dan Perspektif | Strategi bertahan hidup berbasis grid taktis 2D dengan unsur roguelite dan manajemen markas |
| Platform Target Utama | iPhone dan iPad (orientasi lanskap, berjalan 100% luring) |
| Teknologi | Swift, SpriteKit untuk papan grid taktis, serta overlay SwiftUI/UIKit untuk menu dan antarmuka informasi |
| Bundel Proyek | `com.derry.LastOrder` |
| Pilar Utama | Keputusan taktis berisiko tinggi, keterikatan emosional dengan karakter, dan keadilan informasi deterministik |
| Pengalaman Inti | Mempertahankan benteng terakhir menggunakan pasukan rekrutan acak yang dilatih dari nol di bawah ancaman kematian permanen |

### Paduan Pilar Referensi

* **Dari Tyrant of a Defense Game:** Pertahanan benteng per gelombang, pengelolaan sumber daya markas yang ketat, tuntutan kepemimpinan komandan, dan bobot pengorbanan karakter.
* **Dari Pick Me Up, Infinite Gacha:** Ekspedisi lantai menara berisiko tinggi, unit peringkat rendah yang tetap sanggup tumbuh menjadi andalan melalui pelatihan, serta ancaman kematian permanen yang tegas.
* **Pengendali Risiko Desain:** Seluruh niat serangan dan perhitungan ditampilkan transparan agar kekalahan terasa akibat kesalahan taktik, bukan faktor acak yang tidak adil. Risiko kelelahan akibat kematian permanen diredam melalui durasi sesi singkat (5–8 putaran per gelombang) serta warisan peningkatan fasilitas permanen.

## 2. Alur Permainan Utama

1. **Fase Persiapan Benteng:** Pemain membagi sumber daya terbatas antara memperbaiki daya tahan gerbang, meningkatkan fasilitas, menempa perlengkapan, memulihkan/melatih unit, atau merekrut pasukan baru.
2. **Fase Ekspedisi Menara:** Pemain mengirim regu maksimal 4 unit ke lantai menara untuk mencari Besi Benteng, Serat Pemulih, Inti Menara, serta perlengkapan langka dengan risiko kehilangan personel lebih tinggi.
3. **Fase Pertahanan Gelombang:** Pemain menahan gelombang musuh di area benteng melalui formasi, manipulasi medan, dorongan benturan, serta perintah komandan.
4. **Fase Evaluasi dan Konsekuensi:** Sistem menghitung hadiah, kerusakan gerbang, peningkatan poin ketangguhan, pemulihan perlengkapan, pencatatan unit gugur ke Arsip Memorial, serta memunculkan maksimal satu Kartu Kejadian Singkat bila syarat terpenuhi.

### Kondisi Menang dan Kalah

* **Menang Sesi:** Menyelesaikan Gelombang 6 pada mode Pertahanan Benteng.
* **Kalah Sesi:** Daya tahan Zona Inti Gerbang mencapai 0, atau seluruh unit aktif habis.
* **Warisan Lintas Sesi:** Seluruh peningkatan 5 fasilitas benteng Level 2–3, catatan Arsip Memorial global, serta hak warisan fasilitas Pos Rekrutmen dan Memorial tetap bertahan setelah sesi berakhir.

## 3. Sistem Grid Taktis dan Medan

Papan menggunakan petak ortogonal. Pada data JSON, indeks koordinat dimulai dari `0` (`x = 0` di tepi paling kiri dan `y = 0` di tepi paling atas).

| Mode Permainan | Ukuran Papan | Tata Letak Utama | Fokus Tekanan |
|---|---|---|---|
| Pertahanan Benteng | 10 kolom × 6 baris | Gerbang di tepi kiri, gelombang muncul dari tepi kanan | Menahan garis depan, memanfaatkan tembok tinggi, dan mencegah penerobosan |
| Ekspedisi Menara | 7 × 7 atau 8 × 8 | Regu di tengah/sudut, musuh datang dari 2–3 sisi, tersedia petak keluar | Bertahan saat terkepung, mengelola posisi aman, dan menyelamatkan rekan |

### Pembagian Zona Peta Pertahanan Benteng

* **Kolom 1 (`x = 0`) — Zona Inti Gerbang:** Titik daya tahan benteng dan posisi aman komandan mengeluarkan perintah.
* **Kolom 2–3 (`x = 1..2`) — Zona Tembok dan Garis Belakang:** Posisi optimal unit jarak jauh dan penempatan senjata pendukung.
* **Kolom 4–7 (`x = 3..6`) — Zona Tempur Utama:** Area bentrokan fisik, jebakan buatan, serta rintangan benturan.
* **Kolom 8–10 (`x = 7..9`) — Zona Kemunculan Musuh:** Penanda kedatangan gelombang satu putaran sebelumnya.

### Tipe Petak Medan

| Tipe Petak | Biaya Gerak | Efek Taktis |
|---|---|---|
| Dataran Terbuka | 1 | Tidak memberi pengubah status |
| Tembok / Dataran Tinggi | 2 (atau 1 dengan sifat/item khusus) | Tambahan +1 jangkauan serang dan pengurangan 20% kerusakan proyektil masuk |
| Puing / Rintangan Rapuh | Tidak dapat dilewati | Menghalangi garis pandang; hancur setelah menerima serangan berat/benturan dan melukai unit yang terdorong menabraknya |
| Perangkap Benteng | 1 | Memberi kerusakan langsung (2 poin) dan memotong gerak musuh menjadi 0 pada sisa putaran |
| Jurang / Lubang Bahaya | Tidak dapat dilewati | Melumpuhkan unit darat biasa seketika jika terdorong masuk; musuh raksasa menerima 5 kerusakan jatuh dan berhenti satu putaran |
| Zona Api / Genangan | 1 | Memberi kerusakan berkelanjutan (1 poin per akhir putaran) atau melemahkan ketahanan elemen |
| Petak Keluar (Ekspedisi) | 1 | Syarat evakuasi terkendali bila minimal 1 unit mencapai petak ini tanpa ada rekan sekarat |

## 4. Aturan Giliran dan Mekanik Tempur

Setiap putaran tempur berjalan berurutan dalam **6 fase deterministik**:

1. **Fase Niat Musuh:** Musuh memilih langkah dan mengunci sasaran. Panah serangan, arsiran area, dan rencana dorongan langsung tampil penuh.
2. **Fase Perintah Komandan:** Pemain mendapat **1 jatah perintah per putaran** tanpa memakai aksi unit: *Tukar Posisi*, *Perisai Darurat* (1 lapis penahan), *Picu Perangkap*, atau *Tandai Prioritas* (-1 Pertahanan target hingga akhir putaran dan menonaktifkan sementara kekebalan dorongan depan elit non-raksasa).
3. **Fase Giliran Pasukan:** Pemain bebas mengatur urutan gerak setiap unit untuk merangkai kombo posisi dan dorongan.
4. **Fase Resolusi Lingkungan:** Efek petak seperti api, racun, pendarahan, dan perangkap aktif sebelum musuh bergerak.
5. **Fase Eksekusi Musuh:** Musuh menyerang tepat pada pola atau jalur yang dikunci di Fase 1.
6. **Fase Evaluasi Gelombang:** Pemeriksaan syarat menang/kalah, pencatatan sekarat/gugur, dan pratinjau gelombang berikutnya.

### Mekanik Tempur Inti

* **Ekonomi Aksi:** Setiap unit memiliki 1 fase gerak dan 1 aksi utama tiap putaran. Khusus kelas Pengintai Bayangan dapat memecah langkah gerak sebelum dan sesudah menyerang.
* **Batalkan Langkah Gerak:** Tersedia sebelum unit mengeksekusi serangan utama, memakai item, atau memicu perangkap.
* **Dorongan dan Kerusakan Benturan:** Menabrakkan unit ke tembok, puing, atau unit lain memberi 1–2 poin kerusakan benturan tetap yang menembus Pertahanan.
* **Arah Hadap dan Garis Pandang:** Samping memberi pengali 1,15; belakang memberi pengali 1,30 dan mengabaikan 50% Pertahanan target. Proyektil lurus wajib memiliki jalur pandang bersih.
* **Kelelahan Tempur:** Unit yang dipaksa bertempur beruntun di garis depan menumpuk kelelahan yang menurunkan -1 jangkauan gerak pada sesi berikutnya sampai diistirahatkan.

### Rumus Perhitungan Kerusakan

`Kerusakan Akhir = floor(max(1, Daya Serang - Pertahanan) * M_posisi * M_sinergi) + Kerusakan Benturan`

* `Daya Serang` = serangan dasar unit + pertumbuhan ketangguhan + bonus senjata + efek komandan.
* `Pertahanan` memotong serangan langsung dengan batas minimum hasil pengurangan sebesar 1.
* `M_posisi` = `1.00` (depan), `1.15` (samping), `1.30` (belakang; juga memangkas separuh Pertahanan target).
* `M_sinergi` = `1.00` baku, naik hingga plafon `1.25` bila syarat formasi atau ikatan aktif.
* `Kerusakan Benturan` = bilangan bulat tetap yang selalu menembus Pertahanan.

## 5. Kematian Permanen dan Dinamika Moral

* **Lapis 1 — Status Sekarat:** Saat nyawa mencapai 0 untuk pertama kalinya dalam pertempuran akibat serangan standar, unit jatuh di petaknya selama 1 putaran penuh. Unit masih dapat disembuhkan atau diseret menjauh dari jalur bahaya.
* **Lapis 2 — Kematian Permanen:** Terjadi seketika bila unit sekarat kembali menerima serangan, terlempar ke Jurang, menerima serangan tunggal yang melampaui nyawa maksimum sekaligus, atau ditinggalkan pada Evakuasi Kacau.
* **Penyelamatan Perlengkapan:** Kedua item unit yang gugur jatuh di petak kematian. Jika rekan melintasi petak tersebut sebelum gelombang berakhir, item kembali ke gudang sebagai peninggalan bertanda **Tekad Pendahulu** (kebal 1 kali status goyah pada putaran pembuka bagi pemakai berikutnya).
* **Reaksi Moral:** Menumbangkan musuh elit atau bangkit dari sekarat memberi **poin ketangguhan** permanen. Menyaksikan kematian rekan di petak bersebelahan memicu **status goyah** selama 1 putaran (kehilangan bonus sinergi sampai ditenangkan).

## 6. Lima Kelas Unit Awal, Sifat, Sinergi, dan Rekrutmen

| Kelas | Peran Utama | Gerak | Jangkauan | Bintang 1 (HP/ATK/DEF) | Bintang 2 (HP/ATK/DEF) | Bintang 3 (HP/ATK/DEF) | Bintang 4 (HP/ATK/DEF) |
|---|---|---|---|---|---|---|---|
| Penjaga Perisai | Pelindung garis depan | 2 | 1 | 7 / 2 / 2 | 8 / 2 / 2 | 10 / 3 / 3 | 12 / 3 / 3 |
| Tombak Barisan | Infanteri penahan jalur | 3 | 1–2 lurus | 6 / 3 / 1 | 7 / 3 / 1 | 9 / 4 / 2 | 10 / 4 / 2 |
| Penembak Jitu | Serangan jarak jauh tembok | 3 | 2–4 lurus | 4 / 4 / 0 | 5 / 4 / 0 | 6 / 5 / 1 | 7 / 5 / 1 |
| Pengintai Bayangan | Manuver samping & penyelamatan | 4 | 1 | 5 / 3 / 1 | 6 / 3 / 1 | 7 / 4 / 1 | 8 / 4 / 2 |
| Perawat Lapangan | Pemulihan & penggeser arah | 3 | 1–2 | 5 / 2 / 1 | 6 / 2 / 1 | 7 / 3 / 1 | 8 / 3 / 2 |

### Aksi Utama Kelas

* **Penjaga Perisai — Hantam Perisai:** Serang 1 petak dan dorong mundur 1 petak untuk memicu benturan.
* **Tombak Barisan — Tusuk Penahan:** Serang hingga 2 petak lurus; bila target berjarak 1 petak, target turut terdorong mundur 1 petak.
* **Penembak Jitu — Tembakan Mengunci:** Butuh jalur pandang bersih; di atas Tembok jangkauan menjadi 2–5 petak dengan pengurangan 20% kerusakan proyektil masuk.
* **Pengintai Bayangan — Tebasan Menyelinap:** Pecah langkah gerak sebelum dan sesudah menyerang; optimal untuk serangan belakang, penyelamatan item jatuh, dan menyeret rekan sekarat.
* **Perawat Lapangan — Pertolongan Darurat & Dorong Samping:** Pulihkan 2 nyawa (1–2 petak), atau bangkitkan unit sekarat dengan 2 nyawa sekaligus menghapus status goyah. Serangan lemahnya menggeser musuh 1 petak ke samping.

### Pertumbuhan Poin Ketangguhan

* Batas slot ketangguhan: **Bintang 1–2 = 3 tingkat**, **Bintang 3 = 2 tingkat**, **Bintang 4 = 1 tingkat**.
* Tiap 1 poin ketangguhan dapat ditukar permanen dengan **+1 Nyawa**, **+1 Daya Serang**, atau **+1 Pertahanan** (maksimal +1 Pertahanan bagi kelas non-pelindung).

### Sifat Kepribadian (1 Positif + 1 Kelemahan Tetap)

| Sifat Positif | Efek | Kelemahan | Efek |
|---|---|---|---|
| Tenang di Tekanan | Kebal goyah saat rekan bersebelahan gugur | Sombong | Kehilangan bonus sinergi bila bersebelahan dengan unit berpangkat lebih rendah |
| Tangan Besi | +1 kerusakan benturan tetap saat mendorong | Pengecut | Langsung goyah 1 putaran saat nyawa di bawah separuh |
| Kaki Ringan | Biaya naik Tembok hanya 1 poin gerak | Keras Kepala | Menolak Tukar Posisi komandan kecuali saat sekarat |
| Naluri Penjaga | +1 Pertahanan bila berjarak 1 petak dari rekan sekarat | Ceroboh | Menerima +1 kerusakan benturan saat terdorong |
| Disiplin Tinggi | Menunda tumpukan kelelahan 1 sesi tambahan | Pendendam | Pengali kerusakan 0,90 bila menyerang selain penyerang terakhir |
| Juru Bidik Sabar | Pengali samping naik ke 1,20 bila tidak berpindah | Cepat Lelah | Menumpuk kelelahan 1 sesi lebih cepat di garis depan |

### Ikatan Personal

* **Hutang Nyawa:** Terbentuk saat unit menyelamatkan rekan dari status sekarat; memberi tambahan pengali sinergi +0,10 (maksimal total 1,25) saat menyerang target bersebelahan. Jika salah satu gugur permanen, pasangannya goyah selama 2 putaran.
* **Rivalitas:** Terbentuk bila dua unit berulang kali melukai musuh elit yang sama dalam dua gelombang beruntun; mempercepat kemajuan poin ketangguhan saat menuntaskan target luka rival.

### Daftar Sinergi

| Nama Sinergi | Syarat | Dampak |
|---|---|---|
| Dinding Perisai | 2+ unit garis depan berdampingan vertikal | Kerusakan masuk berkurang 15% |
| Tembakan Terkoordinasi | Unit jarak jauh menembak target yang bersebelahan dengan sekutu | Pengali sinergi 1,15 |
| Pengawal Komando | Radius 1 petak dari gerbang benteng | Pulih goyah awal putaran dan +1 Pertahanan |
| Barisan Rapat | Tombak Barisan tepat 1 petak di belakang Penjaga Perisai | Tusukan aman menembus garis depan dan +1 kerusakan benturan |
| Umpan dan Eksekutor | Pengintai di sisi berseberangan musuh terhadap garis tembak Penembak Jitu | Pengali sinergi maksimum 1,25 |
| Jaring Penyelamat | Perawat membangkitkan rekan dalam radius 1 petak | Dengan Penjaga Perisai: 1 lapis perisai; dengan Pengintai: hemat 1 gerak |

### Skema Peluang Rekrutmen Acak

* **Peluang Peringkat Dasar:** Bintang 1 = **55%**, Bintang 2 = **30%**, Bintang 3 = **12%**, Bintang 4 = **3%**.
* **Pembobotan Kelas:** Penjaga Perisai **24%**, Tombak Barisan **24%**, Penembak Jitu **20%**, Pengintai Bayangan **16%**, Perawat Lapangan **16%**.
* **Biaya Undian:** Rekrutmen Reguler **30 koin**; Seleksi Peran (Garis Depan atau Pendukung/Jarak Jauh) **55 koin**.
* **Ambang Kepastian:** Setelah 5 undian tanpa minimal Bintang 3, undian ke-6 pasti Bintang 3 (80%) atau Bintang 4 (20%). Setelah 20 undian tanpa Bintang 4, undian ke-21 pasti Bintang 4. Penghitung kembali ke 0 saat target tercapai.
* **Kapasitas Barak Awal:** 6–8 unit aktif. Pembubaran unit mengembalikan 10/15/20/25 koin sesuai bintang.

## 7. Daftar Musuh dan Prioritas Niat Serangan

### Musuh Dasar

| Nama Musuh | HP | ATK | DEF | Gerak | Jangkauan | Dampak Gerbang | Pola dan Ciri |
|---|---|---|---|---|---|---|---|
| Perayap Barisan | 4 | 2 | 0 | 3 | 1 | 1 | Jarak dekat jumlah banyak |
| Penggedor Kayu | 6 | 3 | 1 | 2 | 1 | 2 | Mendorong mundur 1 petak untuk memecah formasi |
| Pemanah Gelap | 3 | 3 | 0 | 2 | 2–4 lurus | 1 | Butuh garis pandang bersih |
| Pembawa Bara | 4 | 2 | 0 | 2 | 2–3 melambung | 1 | Meninggalkan Zona Api selama 2 putaran |
| Penyerbu Cepat | 4 | 3 | 0 | 4 | 1 | 1 | Mengincar samping/belakang unit DEF terendah |
| Penggali Puing | 5 | 2 | 1 | 2 | 1 | 2 | Menghancurkan puing rapuh dan menjinakkan perangkap |

### Musuh Elit

| Nama Musuh | HP | ATK | DEF | Gerak | Jangkauan | Dampak Gerbang | Pola dan Sifat Khusus |
|---|---|---|---|---|---|---|---|
| Ksatria Besi | 11 | 4 | 2 | 2 | 1 | 2 | Tebasan 3 petak vertikal depan; kebal dorongan 1 petak dari depan kecuali ditandai/goyah |
| Pelontar Batu | 9 | 4 | 1 | 1 | 3–5 melambung | 3 | Area tanda tambah 5 petak; mampu menghantam Tembok dan Kolom 1 |
| Pemburu Rantai | 10 | 3 | 1 | 3 | 2–3 lurus | 2 | Menarik target 2 petak ke arahnya |
| Raksasa Pendobrak | 14 | 5 | 2 | 2 | 1 | 3 | Musuh raksasa; kebal dorongan tunggal (hanya benturan berantai), hantaman mendorong radius 1 petak; jatuh ke Jurang menerima 5 kerusakan dan berhenti 1 putaran |

### Hierarki Prioritas Niat (Deterministik)

1. **Eksekusi Mematikan:** Kunci unit sekarat atau unit yang langsung tumbang dalam jangkauan.
2. **Sasaran Khusus Kelas:** Penggali Puing incar perangkap/puing, Pembawa Bara incar unit berdampingan, Pemburu Rantai incar unit jarak jauh di atas Tembok.
3. **Objektif Utama Mode:** Pertahanan Benteng menekan ke kiri menuju Kolom 1; Ekspedisi Menara mengepung regu dan mengutamakan unit DEF terendah, Perawat, atau unit sekarat.
4. **Penghindaran Bahaya Terbatas:** Tolak melangkah sukarela ke Jurang/Perangkap (kecuali Penggali Puing), namun tetap boleh melintasi Zona Api jika rute tercepat.
5. **Pemecah Seri Tetap:** Sisa nyawa target terendah -> jarak terpendek -> baris paling atas -> kolom paling kiri.

### Penguncian Arah dan Resolusi Pergeseran

* `relative_area`: Jarak dekat dan tebasan area mengikuti posisi terbaru musuh jika terdorong.
* `fixed_line`: Proyektil lurus dan rantai menghantam objek pertama yang berada tepat di jalur terkunci.
* `absolute_tile`: Proyektil melambung jatuh di koordinat petak absolut, namun batal seluruhnya jika pelempar tumbang atau jatuh ke Jurang sebelum Fase Eksekusi.

### Komposisi Awal per Tahap

* **Gelombang/Lantai 1–2:** 3–4 musuh (Perayap Barisan, Pemanah Gelap, Penggedor Kayu).
* **Gelombang/Lantai 3–4:** 4–5 musuh (tambah Pembawa Bara, Penyerbu Cepat, Penggali Puing, 1 Ksatria Besi).
* **Gelombang/Lantai 5–6:** 5–6 musuh (paduan dasar, 1 Pelontar Batu atau Pemburu Rantai, 1 Raksasa Pendobrak).

## 8. Ekonomi, Fasilitas Benteng, Ekspedisi Menara, dan Risiko Mundur

### Pendapatan Gelombang Benteng

| Tahap | Koin Dasar | Bonus Gerbang Utuh | Bonus Taktis/Elit | Total |
|---|---|---|---|---|
| Gelombang 1–2 | 50 | +5 | +5 (tanpa unit gugur) | 50–60 |
| Gelombang 3–4 | 55 | +5 | +10 (tumbangkan minimal 1 elit) | 55–70 |
| Gelombang 5–6 | 65 | +5 | +10 (tumbangkan minimal 1 elit) | 65–80 |

* Akumulasi 6 gelombang: **340–420 koin**, ditambah bonus penuntas sesi **50 koin + 5 koin per sisa poin daya tahan gerbang**.
* Penjualan material berlebih: **5 koin** (Besi Benteng), **5 koin** (Serat Pemulih), **20 koin** (Inti Menara).

### Pengeluaran Rutin Fase Persiapan

* Perbaikan gerbang: **20 koin / 1 poin**
* Pemulihan dan istirahat kilat: **25 koin / unit**
* Pelatihan dasar: **25 koin / unit**
* Rekrutmen reguler / Seleksi peran: **30 koin / 55 koin**
* Perangkap ekstra: **15 koin + 1 Besi Benteng**
* Penempaan perlengkapan dasar: **35 koin + 2 Besi Benteng**

### Lima Fasilitas Benteng (Warisan Permanen)

| Fasilitas | Level 1 | Level 2 (Biaya & Efek) | Level 3 (Biaya & Efek) |
|---|---|---|---|
| Gerbang & Tembok | HP maks 10, 1 perangkap/gelombang | 90 koin + 4 Besi — HP maks 12, 2 perangkap/gelombang | 150 koin + 8 Besi + 2 Inti — HP maks 14, serangan pertama ke gerbang tiap gelombang -1 |
| Barak Pasukan | Kapasitas 6 unit | 70 koin + 3 Besi — 7 unit, refund pembubaran +5 koin | 120 koin + 6 Besi + 1 Inti — 8 unit, unit cadangan pulih 1 kelelahan/gelombang |
| Lapangan Latih | Pelatihan 25 koin | 80 koin + 3 Besi + 1 Inti — pelatihan 20 koin, simulasi 40 koin + 1 Inti untuk kemajuan ketangguhan | 140 koin + 5 Besi + 3 Inti — unit Bintang 1–2 terlatih mendapat +1 HP sementara |
| Rumah Sakit Lapangan | Pemulihan 25 koin | 65 koin + 2 Besi + 2 Serat — pemulihan 20 koin atau 1 Serat, hapus kelelahan 1 unit gratis/gelombang | 115 koin + 4 Besi + 4 Serat + 1 Inti — unit bangkit dari sekarat tidak langsung menumpuk kelelahan otomatis |
| Pos Rekrutmen & Memorial | Reguler 30 / Peran 55 | 85 koin + 3 Besi + 1 Inti — peran 45 koin, tiap arsip memorial mewariskan 10 koin atau 1 Serat | 145 koin + 6 Besi + 2 Inti — peluang dasar Bintang 2 jadi 35% (Bintang 1 jadi 50%), mulai sesi dengan +1 hitung mundur ambang kepastian |

### Hadiah Mode Ekspedisi Menara (Maksimal 4 Unit)

| Lantai | Koin | Besi Benteng | Serat Pemulih | Inti Menara | Tambahan |
|---|---|---|---|---|---|
| Lantai 1 | 15 | 1 | 1 | 0 | Pengenalan kepungan; tanpa elit |
| Lantai 2 | 20 | 2 | 1 | 0 | +1 Besi bila tanpa status sekarat |
| Lantai 3 | 30 | 2 | 2 | 1 bila Ksatria Besi tumbang | Membuka opsi simpan pos pemeriksaan setelah 3× tuntas |
| Lantai 4 | 35 | 3 | 2 | 1 | +1 Serat bila seluruh unit di atas separuh HP |
| Lantai 5 | 45 | 3 | 3 | 2 | 1 perlengkapan **Langka** dari peti sudut |
| Lantai 6 | 60 | 4 | 3 | 3 | 1 perlengkapan **Elit** terjamin |

Total penuntasan penuh Lantai 1–6: **205 koin, 15 Besi Benteng, 12 Serat Pemulih, dan 6–7 Inti Menara**.

### Aturan Penarikan Mundur Ekspedisi

| Kondisi | Pemicu | Koin Terselamat | Material Terselamat | Nasib Unit & Moral |
|---|---|---|---|---|
| Tarik Mundur Terencana | Di antara lantai | 100% | 100% | Selamat; +1 kelelahan |
| Evakuasi Terkendali | Tengah tempur tanpa sekarat & minimal 1 unit di petak keluar | `floor(70%) - 15` (min 0) | `floor(50%)` tiap jenis (hadiah lantai berjalan hangus) | Selamat; +1 kelelahan & goyah awal gelombang berikutnya |
| Evakuasi Kacau | Tengah tempur tanpa petak keluar atau ada unit sekarat | `floor(40%)` | `floor(50%)` Besi/Serat, `0%` Inti Menara | Unit sekarat ditinggalkan & **gugur permanen** beserta itemnya; penyintas goyah 1 sesi |
| Tumbang Total | Semua unit gugur | 0% | 0% | Seluruh regu **gugur permanen**; gerbang -1 HP; sisa pasukan goyah putaran pertama |

### Titik Cek Keseimbangan

* Kerugian 2 HP gerbang (40 koin) harus memaksa penundaan 1 rekrutmen reguler (30 koin).
* Ekspedisi Lantai 1–3 mengutamakan perburuan material (Besi, Serat, Inti), bukan menggantikan pendapatan koin gelombang.
* Peningkatan fasilitas Level 2 idealnya tercapai di akhir sesi 1 atau awal sesi 2; Level 3 terbuka setelah minimal 2 sesi selesai.

## 9. Perlengkapan, Arsip Memorial, dan Kartu Kejadian Singkat

Setiap unit memiliki **2 slot tetap** (1 Senjata/Alat Utama, 1 Pelindung/Jimat) tanpa batas bintang. Nilai jual: Awal **15 koin**, Langka **35 koin**, Elit **60 koin**.

### Perlengkapan Awal (Penempaan Dasar 35 koin + 2 Besi)

* **Pedang Pendek Besi** (Senjata, jarak dekat): +1 ATK.
* **Tombak Kayu Berlapis** (Senjata, Tombak Barisan): +1 ATK dari jarak 2 petak.
* **Busur Latih Tegang** (Senjata, Penembak Jitu): +1 ATK bila tidak berpindah petak.
* **Belati Ringan** (Senjata, Pengintai Bayangan): +1 kerusakan tetap dari belakang.
* **Tas Perban Sederhana** (Alat, Perawat Lapangan): Pemulihan jadi 3 HP sekali per gelombang.
* **Rompi Kulit Tipis** (Pelindung, semua): +1 Max HP.
* **Perisai Kayu Berbingkai** (Pelindung, Penjaga/Tombak): +1 DEF dari depan.
* **Sepatu Paku Tembok** (Pelindung, semua): Biaya naik Tembok jadi 1 gerak.
* **Lencana Pengawal** (Jimat, semua): Tolak 1× status goyah per sesi pertempuran.

### Perlengkapan Langka (Lantai 5) dan Elit (Lantai 6)

* **Langka — Palu Bentur Menara** (Senjata, Penjaga/Tombak): +1 ATK, +1 kerusakan benturan.
* **Langka — Busur Penembus Celah** (Senjata, Penembak Jitu): +1 ATK, abaikan 1 DEF dari Tembok.
* **Langka — Kukri Eksekusi** (Senjata, Pengintai): Pengali belakang jadi 1,40; tumbangan memberi mundur 1 petak sisa.
* **Langka — Tongkat Triage** (Alat, Perawat): Bangkitkan unit sekarat dengan 3 HP + 1 lapis perisai.
* **Langka — Mantel Tahan Bara** (Pelindung, semua): Kebal Zona Api, -1 kerusakan benturan saat terdorong.
* **Langka — Zirah Besi Ringan** (Pelindung, semua): +1 Max HP, +1 DEF jarak dekat.
* **Elit — Gada Penghancur Gerbang** (Senjata, Penjaga/Tombak): +2 ATK, mampu mendorong elit non-raksasa dari depan; tumbangan menghapus goyah sekutu bersebelahan.
* **Elit — Senapan Rel Menara** (Senjata, Penembak Jitu): +2 ATK, menghancurkan 1 rintangan rapuh pertama lalu tetap mengenai target tepat di belakangnya.
* **Elit — Jubah Bayangan Utuh** (Pelindung, semua): +1 gerak, meniadakan 1× kematian instan akibat serangan tunggal melebihi Max HP (turun ke sekarat).
* **Elit — Medali Komandan Kuno** (Jimat, semua): Sekali per pertempuran saat bangkit/gugur, sekutu radius 2 petak pulih goyah dan dapat +1 ATK sampai gelombang berakhir.

### 7 Kolom Arsip Memorial

1. Kode dan Identitas (nomor arsip, nama, kelas, bintang awal)
2. Sifat Kepribadian (1 positif, 1 kelemahan)
3. Pencapaian Tempur (gelombang/lantai bertahan, elit ditumbangkan, tingkat ketangguhan)
4. Ikatan Terakhir (pasangan Hutang Nyawa / Rivalitas)
5. Kronologi Gugur (gelombang/lantai dan penyebab akhir)
6. Status Perlengkapan (terselamatkan sebagai Tekad Pendahulu vs hilang)
7. Warisan dan Epitaf (10 koin atau 1 Serat dari fasilitas Level 2 + satu kalimat penutup)

### Katalog Kartu Kejadian Singkat (Maksimal 1 per Fase Evaluasi)

| Judul | Pemicu | Pilihan A | Pilihan B |
|---|---|---|---|
| Friksi Bintang Rendah | Unit Bintang 1–2 bersama sifat Sombong | Redam: bebas goyah awal gelombang berikut | Tantang: Rivalitas lebih cepat, -1 moral sinergi putaran 1 |
| Malam Setelah Penyelamatan | Baru membentuk Hutang Nyawa | Istirahat: hapus 1 kelelahan kedua unit | Latihan: kemajuan ketangguhan penyelamat |
| Meja Kosong di Barak | Unit baru masuk memorial | Hening sejenak: hapus goyah seluruh regu | Rapikan barak: +10 koin, pasangan tetap goyah 1 putaran |
| Sisa Luka di Garis Depan | Kelelahan 2 sesi beruntun | Wajib istirahat: absen 1 gelombang, pulih gratis | Paksa turun: goyah bila HP di bawah separuh |
| Perebutan Peninggalan | Item Tekad Pendahulu dipakai non-ikatan | Serahkan ke sahabat mendiang: perkuat ikatan | Pertahankan: +1 kemajuan ketangguhan, sahabat tolak sinergi 1 putaran |
| Suara dari Balik Tembok | Sebelum Gelombang/Lantai 5–6 | Pidato tiran: +1 benturan putaran 1, Pengecut goyah | Janji pulang: kebal goyah 2 putaran pembuka |

## 10. Sistem Visual Gelap Kontras Tinggi dan Adaptasi Mobile (iPhone & iPad)

### Palet Warna Terkunci

| Peran | Hex | Pemakaian |
|---|---|---|
| Latar Dasar | `#0B0D12` | Kanvas luar, latar OLED hemat daya |
| Permukaan Panel | `#141821` | Kotak status, kartu, arsip (tepi `#283042`, versi luar ruang HP `#3A465E`) |
| Teks Utama | `#F2F4F8` | Judul, nama, narasi, angka penting |
| Teks Sekunder | `#9BA4B5` | Label, aturan, biaya tambahan |
| Ancaman & Kematian Permanen | `#FF3B4E` | Panah niat musuh, tengkorak kematian instan, unit sekarat |
| Aman & Pemulihan | `#2CE59B` | Jangkauan gerak, pemulihan, tarik mundur aman |
| Komandan & Aktif | `#F5B700` | Giliran aktif, perintah komandan, bingkai peninggalan |
| Taktis & Peluang | `#38BDF8` | Jangkauan tembak, sinergi, penghitung ambang kepastian |
| Peringatan Menengah | `#FF7A1A` | Goyah, kelelahan, Zona Api, Evakuasi Terkendali |
| Netral & Jurang | `#4A5568` / `#050608` | Nonaktif dan tepi petak Jurang |

### Kaidah Keterbacaan Nonwarna

* Angka statistik menggunakan angka berlebar seragam (*tabular numbers*).
* Serangan area memakai arsiran diagonal, benturan memakai ikon retak, sekarat memakai ikon detak melemah, dan kematian permanen memakai ikon tengkorak putih di atas bidang merah pekat.

### Penyesuaian Layar Sentuh iPhone/iPad (Lanskap)

* **Orientasi Standar:** Lanskap (`Landscape Left` dan `Landscape Right`) agar papan 10×6 memiliki ukuran petak ideal **45–53 pt** di iPhone tanpa perlu merotasi logika koordinat. (Opsi rotasi vertikal 6×10 dapat dipertimbangkan bila kelak menargetkan mode satu tangan.)
* **Safe Area dan Target Sentuh:** Semua tombol di dalam batas *safe area*. Target sentuh minimum **44×44 pt** dengan jarak **8–12 pt** antara tombol biasa dan tombol destruktif (Evakuasi Kacau, Akhiri Putaran, Bubarkan Unit).
* **Zona Ibu Jari:** Kiri bawah untuk pil perintah komandan & Batalkan Langkah Gerak; kanan bawah untuk aksi unit, tombol Konfirmasi eksplisit, dan Akhiri Putaran; pita atas hanya baca.
* **Adaptasi 4 Layar:**
  * *Fase Persiapan:* Panggung benteng lebar penuh; Barak dan Pratinjau Gelombang berupa *slide-over drawer*.
  * *Pertempuran Grid:* Papan menguasai 80–85% lebar layar; Panel Komandan berupa pil vertikal ramping; Inspektor tampil hanya saat unit/musuh dipilih.
  * *Arsip Memorial:* Pola dua langkah (*master-detail* penuh) dengan tombol Kembali dan gestur geser.
  * *Kartu Kejadian:* Tajuk + potret kompak 1 baris, narasi dengan batas gulir internal, dan dua tombol pilihan berdampingan kiri-kanan.
* **Kontrol Anti Salah Sentuh:** Ketuk 1× pilih/pratinjau tanpa eksekusi; eksekusi wajib lewat tombol **Konfirmasi** eksplisit; ketuk ganda pada aksi mematikan dinonaktifkan; tekan tahan 0,4 detik untuk detail petak/sifat; opsional *pinch-to-zoom* 1,0×–1,4× pada peta 8×8.
* **Teknis Perangkat:** Berjalan 100% luring, *auto-save* atomik dua berkas (*interrupt-safe resume*), opsi 30/60 FPS, sakelar **Kecerahan Tepi Tinggi** untuk luar ruang OLED, dan umpan balik haptik (ketukan ringan, ganda saat sekarat, dalam saat kematian permanen).

## 11. Batasan Purwarupa Awal (MVP)

* **Wajib di MVP:** Satu peta Pertahanan Benteng `10×6`, 5 kelas unit awal, siklus rekrutmen acak + ambang kepastian, 6 musuh dasar + 4 elit bertahap, sistem kematian permanen dua lapis, indikator niat terkunci, auto-save atomik JSON, Arsip Memorial dasar, dan Kartu Kejadian Singkat.
* **Ditunda ke Tahap Lanjut:** Animasi sinematik, cerita bercabang panjang, ratusan variasi karakter, mode potret 6×10, serta port Mac/Vision/PC.
