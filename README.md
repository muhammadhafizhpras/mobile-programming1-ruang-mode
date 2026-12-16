# 📱 Ruang Mode Mobile

Aplikasi mobile **Flutter** untuk toko online fashion **Ruang Mode**. Versi mobile dari website
Laravel di folder [`../Ruang-Mode`](../Ruang-Mode), yang dipakai sebagai backend lewat **REST API**
(token Laravel Sanctum).

## ✨ Fitur

### Pelanggan
| Fitur | Keterangan |
|---|---|
| Beranda | Hero, statistik toko, kategori, produk unggulan, produk terbaru, cara belanja |
| Katalog | Bisa dilihat **tanpa login**, cari nama, filter kategori, infinite scroll (12/halaman) |
| Detail produk | Harga normal & diskon, stok, SKU, bahan, pilih **ukuran & warna**, jumlah, produk terkait |
| Keranjang | Disimpan di perangkat, +/− jumlah (dibatasi stok), geser untuk hapus, badge jumlah item |
| Checkout | Alamat otomatis dari profil, catatan, **Transfer Bank / E-Wallet / COD**, ongkir flat Rp15.000 |
| Simulasi pembayaran | Transfer → `VA-…`, E-Wallet → `TRX-…` (langsung lunas & diproses), COD → menunggu |
| Pesanan saya | Riwayat pesanan, detail + **timeline status**, salin nomor referensi pembayaran |
| Akun | Daftar, masuk (sesi tersimpan), edit profil, ganti password, keluar |

### Admin
| Fitur | Keterangan |
|---|---|
| Dashboard | Total pendapatan/pesanan/produk/pelanggan, kategori terpopuler, pesanan terbaru, stok menipis |
| Pesanan | Cari & filter status/pembayaran, ubah status (batal = stok kembali), ubah pembayaran, hapus, **buat pesanan manual** |
| Produk | CRUD lengkap + upload gambar (galeri/kamera/URL), aktif & unggulan, riwayat pesanan per produk |
| Kategori | CRUD + gambar, jumlah produk |
| Pelanggan | CRUD, cari nama/email/HP, jumlah pesanan |
| Laporan | Hari ini / bulan ini / tahun ini, produk terlaris, kategori terpopuler, **ekspor Excel (.xlsx)** lalu dibagikan |

Login admin otomatis diarahkan ke panel admin, pelanggan ke toko (sama seperti website).

## 🧱 Struktur

```
lib/
├── main.dart, app.dart        # entry point & pengarah berdasarkan peran (admin / pelanggan)
├── core/                      # api_client (HTTP + token), theme, format Rupiah/tanggal, helper UI
├── models/                    # Product, Category, Order, OrderItem, AppUser, CartItem, Paginated
├── services/                  # StoreService (toko) & AdminService (panel admin)
├── providers/                 # AuthProvider (sesi login) & CartProvider (keranjang)
├── widgets/                   # kartu produk, badge status, list berpaginasi, field gambar, dll
└── screens/
    ├── auth/                  # login, daftar, pengaturan alamat server
    ├── customer/              # beranda, katalog, detail, keranjang, checkout, pesanan, akun
    └── admin/                 # dashboard, pesanan, produk, kategori, pelanggan, laporan
```

State management: **provider**. Paket utama: `http`, `shared_preferences`, `cached_network_image`,
`image_picker`, `share_plus`, `intl`.

## 🚀 Menjalankan

### 1. Jalankan backend Laravel

```bash
cd ../Ruang-Mode
composer install
cp .env.example .env && php artisan key:generate
touch database/database.sqlite
php artisan migrate --seed
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8100
```

> Port **8100** dipakai agar tidak bentrok dengan aplikasi lain di port 8000/8080.
> `--host=0.0.0.0` wajib supaya HP bisa mengakses server lewat Wi-Fi.

### 2. Install di HP (APK)

1. HP dan laptop harus terhubung ke **Wi-Fi yang sama**. Cek IP laptop: `ip -4 addr` (mis. `10.220.62.149`).
2. Buka port 8100 di firewall laptop (Fedora):
   ```bash
   sudo firewall-cmd --add-port=8100/tcp                # sementara (hilang setelah reboot)
   sudo firewall-cmd --add-port=8100/tcp --permanent    # opsional: permanen
   ```
3. Tes dari browser HP: buka `http://<IP-laptop>:8100/api/categories` — harus tampil data JSON.
4. Build APK dengan alamat server tertanam:
   ```bash
   flutter build apk --release --dart-define=API_BASE_URL=http://<IP-laptop>:8100
   ```
5. Kirim `build/app/outputs/flutter-apk/app-release.apk` ke HP (kabel USB, Google Drive, WhatsApp, dll),
   buka file-nya, lalu izinkan **"Instal dari sumber tidak dikenal"** bila diminta.

Bila IP laptop berubah, tidak perlu build ulang: ubah lewat ikon **server** di halaman login
(atau menu Akun → Alamat Server), lalu tekan **Tes**.

### 3. Jalankan langsung dari laptop (mode debug)

```bash
flutter pub get
flutter devices          # HP harus muncul (aktifkan USB debugging di Opsi Pengembang)
flutter run --dart-define=API_BASE_URL=http://<IP-laptop>:8100
```

| Perangkat | Alamat server |
|---|---|
| HP fisik | `http://<IP-laptop>:8100` |
| Emulator Android | `http://10.0.2.2:8100` (default bila tanpa `API_BASE_URL`) |
| Chrome / iOS Simulator | `http://127.0.0.1:8100` |

## ☁️ Server Online (AWS)

Backend sudah berjalan di EC2 (ap-southeast-3, Ubuntu 26.04, Nginx + PHP-FPM + SQLite):

| Akses | Alamat |
|---|---|
| Website & API | `http://licansta.store` (juga `http://15.232.107.251`) |
| Tes API | `http://licansta.store/api/categories` |

APK rilis di-build dengan alamat domain tertanam:

```bash
flutter build apk --release --dart-define=API_BASE_URL=http://licansta.store
```

Aplikasi mobile & website memakai database yang sama di server, jadi data selalu sinkron
(pesanan dari HP langsung muncul di panel admin, produk baru dari admin langsung tampil di aplikasi).

Skrip deploy ada di [`../deploy`](../deploy):

| Skrip | Fungsi |
|---|---|
| `deploy.sh` | Upload kode + vendor + paket sistem (offline, karena server tidak boleh koneksi keluar), migrasi, konfigurasi Nginx |
| `ssl.sh` | Ambil / perpanjang sertifikat HTTPS Let's Encrypt dari laptop (berlaku 90 hari) |

## 👥 Akun Demo

Password semua akun: `password` — tersedia tombol isi otomatis di halaman login.

| Peran | Email |
|---|---|
| Admin | `admin@fashionstore.id` |
| Pelanggan | `rina@email.com`, `ahmad@email.com`, `siti@email.com`, … |

## 🧪 Pengujian

```bash
flutter analyze
flutter test        # logika keranjang, parsing model, normalisasi alamat server, boot aplikasi
```

## 🎨 Ikon Aplikasi

Sumber ikon ada di `assets/icon/`. Setelah mengganti gambar, jalankan `dart run flutter_launcher_icons`.
