# DESIGN.md: Arah Desain JEJAKKU

## Design Read

Reading this as: aplikasi utilitas pemantauan GPS dan keamanan kendaraan IoT real-time untuk pemilik motor serta mobil di Indonesia, dengan bahasa visual panel instrumen otomotif yang kontras tinggi di bawah sinar matahari, dial `ENERGY 2 / RHYTHM 2 / MOTION 2`.

Dial: ENERGY 2 / RHYTHM 2 / MOTION 2

## Identitas & Karakter Produk

- **Subjek**: Sistem pelacakan posisi GPS (NEO-6M), deteksi guncangan/kecelakaan (GY-521 MPU6050), alarm anti-geser 40 meter, dan pengingat servis oli 2.000 km berbasis ESP32.
- **Kepribadian**: Tegas, cepat dipindai dalam kondisi darurat, jujur terhadap status perangkat keras (membedakan secara jelas antara `GPS Aktif`, `Cari Satelit`, dan `Offline`).
- **Motif Identitas**: Kartu ringkasan instrumen kendaraan berwarna teal samudra gelap (`#05445E` ke `#087789`) dipadukan indikator angka telemetri `tabularFigures` yang tidak bergoyang saat diperbarui tiap detik.

## Palet Warna (Terverifikasi WCAG AA >= 4.5:1)

Palet dibatasi ketat pada 2 warna inti merek + warna semantik status kendaraan (R-29):

1. **Inti Merek (Teal Instrumen)**
   - `primary`: `#087789` (rasio teks putih `5.24:1`, dipakai untuk tombol aksi utama, bilah atas peta, dan penanda rute aktif).
   - `primaryDark`: `#065C6A` dan `#05445E` (rasio teks putih `7.65:1` hingga `10.53:1`, dipakai pada gradien kartu armada utama dan tajuk agar seluruh area teks putih lulus WCAG AA).
   - `primaryLight`: `#E8F4F6` (latar lembut ikon dan penanda sekunder dengan teks `#065C6A` berasio `6.81:1`).
2. **Permukaan & Tipografi Netral**
   - `background`: `#F4FAFB`, `canvas`: `#F0F3F4`, `surface`: `#FFFFFF`.
   - `textPrimary`: `#172033` (`16.3:1`), `textSecondary`: `#4A5568` (`7.53:1`), `textMuted`: `#596780` (`5.71:1`). Penggunaan `Colors.grey` (`#9E9E9E`, `2.68:1`) dilarang untuk teks.
3. **Aksen & Status Semantik Kendaraan**
   - `danger`: `#C81E1E` dengan latar lembut `#FDECEC` (rasio `5.74:1` pada putih, dipakai khusus untuk darurat kecelakaan, alarm anti-geser 40m, sirene aktif, dan pengingat servis oli yang terlewat).
   - `warning`: `#B45309` dengan latar lembut `#FEF3C7` dan teks gelap `#92400E` (`5.02:1` hingga `6.37:1`, dipakai untuk status pencarian satelit dan peringatan guncangan GPS).
   - `success`: `#15803D` dengan latar lembut `#DCFCE7` dan teks gelap `#166534` (`5.02:1` hingga `6.49:1`, dipakai untuk status kunci satelit GPS aktif dan kondisi oli aman).

## Tipografi (R-06)

- Menggunakan keluarga huruf sistem bawaan platform (`Roboto` di Android, `Segoe UI` di Windows, `SF Pro` di iOS/macOS) tanpa memaksakan `Arial`, karena huruf sistem memiliki keterbacaan angka kecil terbaik pada layar ponsel luar ruangan dan mendukung `FontFeature.tabularFigures()` untuk pembacaan kecepatan, G-force, serta koordinat 6 desimal.
- Tidak menggunakan pelacakan huruf lebar (*wide tracking*) pada label huruf kapital kecil.

## Skala Sudut & Hierarki Komponen (R-11, R-12)

1. `sm` (`8px`): Lencana status semantik, pelat nomor, dan kotak metrik padat.
2. `md` (`12px`): Tombol aksi, kolom masukan formulir, dan ubin menu kontrol.
3. `lg` (`18px`): Kartu konten utama, kartu peringatan darurat, dan panel telemetri peta.
4. `xl` (`24px`): Lembar bawah (*bottom sheet*) dan kontainer tajuk utama.

Bayangan (*shadow*) hanya dipakai pada elemen mengambang yang benar-benar terangkat di atas kanvas peta atau navigasi bawah (R-12).

## Tata Letak Responsif & Gerak (R-03, R-19)

- Seluruh tombol, chip, dan kontrol interaktif memiliki tinggi area sentuh minimum `44x44px` dengan jarak antar-target minimal `8px`.
- Pada layar lebar (tablet & desktop >= 720px), konten beranda, pencarian, akun, dan autentikasi dipusatkan dalam wadah proporsional dan panel telemetri peta menyempit di sudut kiri bawah agar peta tetap mendominasi layar.
- Gerak (MOTION 2) hanya dipakai untuk tujuan fungsional: interpolasi perpindahan ikon kendaraan *real-time* di peta (`700ms easeOut`) dan transisi tab aktif, tanpa animasi berulang tanpa henti.
