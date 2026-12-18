# Checklist Pengambilan Screenshot — EventMate

Daftar ini disusun berurutan sesuai tabel pada `laporan/Laporan_EventMate.docx` (Bab III lalu Bab IV).

## Bagian 1: Bab III — Dokumentasi Tangkapan Layar Aplikasi (21 Layar)

1. **Splash Screen (SplashScreen)** — halaman Splash Screen EventMate saat aplikasi memuat dan memeriksa sesi login
2. **Halaman Login (LoginScreen)** — halaman Login dengan kolom email, kolom password, tombol Masuk, dan tautan Daftar
3. **Halaman Register (RegisterScreen)** — halaman Register dengan form nama, email, password, nomor HP, NIM, dan tombol Daftar
4. **Halaman Profil (ProfileScreen)** — halaman Profil menampilkan foto avatar, data akun, tombol simpan perubahan, hapus avatar, dan tombol Keluar
5. **Navigasi Utama User (UserShellScreen)** — tampilan kerangka navigasi bawah User dengan 5 tab: Beranda, Kegiatan, Pendaftaran, Notifikasi, Profil
6. **Beranda User (UserDashboardScreen)** — halaman Beranda User menampilkan sapaan pengguna, kategori kegiatan, dan daftar kegiatan mendatang
7. **Daftar Kegiatan User (UserEventsScreen)** — halaman Daftar Kegiatan User dengan kolom pencarian, chip filter kategori/status, dan kartu kegiatan
8. **Detail Kegiatan (EventDetailScreen)** — halaman Detail Kegiatan menampilkan poster, deskripsi, jadwal, lokasi, sisa kuota, dan tombol Daftar Kegiatan
9. **Riwayat Pendaftaran User (UserTransactionsScreen)** — halaman Riwayat Pendaftaran User menampilkan daftar kode registrasi, status pendaftaran, dan filter status
10. **Detail Pendaftaran User (TransactionDetailScreen)** — halaman Detail Pendaftaran User menampilkan kode registrasi, status verifikasi, catatan admin, dan tombol Batalkan
11. **Notifikasi User (UserNotificationsScreen)** — halaman Notifikasi User menampilkan daftar pesan notifikasi beserta tombol Tandai Semua Dibaca
12. **Navigasi Utama Admin (AdminShellScreen)** — tampilan kerangka navigasi bawah Admin dengan 5 tab: Dashboard, Kegiatan, Pendaftaran, Kehadiran, Lainnya
13. **Dashboard Admin (AdminDashboardScreen)** — halaman Dashboard Admin menampilkan kartu statistik kegiatan, pendaftaran pending, peserta, dan daftar pendaftaran terbaru
14. **Kelola Kegiatan Admin (AdminEventsScreen)** — halaman Kelola Kegiatan Admin menampilkan daftar kegiatan, filter, tombol tambah kegiatan, serta opsi edit/hapus
15. **Form Tambah/Edit Kegiatan (AdminEventFormScreen)** — halaman Form Kegiatan Admin dengan isian judul, kategori, jadwal, kuota, status, dan pratinjau/pilihan poster
16. **Daftar Pendaftaran Admin (AdminTransactionsScreen)** — halaman Daftar Pendaftaran Admin menampilkan daftar pendaftaran peserta dengan filter status dan pencarian kode registrasi
17. **Detail & Verifikasi Pendaftaran Admin (AdminTransactionDetailScreen)** — halaman Detail Pendaftaran Admin menampilkan data peserta, tombol Setujui, tombol Tolak, dan tombol Kirim Notifikasi
18. **Kehadiran Peserta Admin (AdminAttendanceScreen)** — halaman Kehadiran Admin menampilkan pilihan kegiatan dan daftar peserta dengan status Belum Hadir, Hadir, atau Tidak Hadir
19. **Menu Lainnya Admin (AdminMoreScreen)** — halaman Menu Lainnya Admin menampilkan menu Kategori Kegiatan, Broadcast Notifikasi, dan Profil & Akun
20. **Kelola Kategori Admin (AdminCategoriesScreen)** — halaman Kelola Kategori Admin menampilkan daftar kategori kegiatan beserta tombol tambah, ubah, dan hapus
21. **Broadcast Notifikasi Admin (AdminBroadcastScreen)** — halaman Broadcast Notifikasi Admin dengan pilihan target penerima, kolom judul, isi pesan, dan tombol Kirim

## Bagian 2: Bab IV — Bukti Pengujian QA (18 Skenario)

1. **Login berhasil (user dan admin)** — halaman Beranda User atau Dashboard Admin setelah login berhasil
2. **Login gagal (password salah atau form kosong)** — pesan validasi form kosong atau pesan error email/password salah di halaman Login
3. **Registrasi akun baru** — notifikasi/pesan registrasi berhasil dan kembali ke halaman Login
4. **Registrasi dengan email yang sudah dipakai** — pesan error pada form/snackbar saat email sudah digunakan
5. **User mencari dan memfilter kegiatan** — daftar kegiatan hasil pencarian dan filter pada halaman Kegiatan User
6. **User mendaftar kegiatan** — pesan pendaftaran berhasil dan detail pendaftaran berstatus pending
7. **User mendaftar kegiatan yang sama lagi** — pesan penolakan dari server bahwa user sudah terdaftar pada kegiatan tersebut
8. **User membatalkan pendaftaran** — status pendaftaran berubah menjadi cancelled pada halaman Detail Pendaftaran
9. **Admin menyetujui pendaftaran (user menerima notifikasi)** — status pendaftaran menjadi approved di Admin dan notifikasi persetujuan tampil di akun User
10. **Admin menolak pendaftaran tanpa alasan** — pesan validasi bahwa alasan penolakan wajib diisi di bawah kolom Alasan Penolakan
11. **Admin menolak pendaftaran dengan alasan** — status pendaftaran berubah menjadi rejected beserta catatan alasan penolakan
12. **Admin menandai kehadiran peserta** — status kehadiran peserta berubah menjadi Hadir pada halaman Kehadiran Admin
13. **Admin menambah kegiatan beserta poster** — kegiatan baru beserta poster tampil di daftar kegiatan Admin/User
14. **Admin mengelola kategori (tambah/ubah/hapus)** — daftar kategori setelah penambahan, pembaruan, atau penghapusan kategori
15. **Admin mengirim notifikasi kegiatan** — pesan konfirmasi notifikasi terkirim beserta jumlah penerima
16. **User membaca dan menandai notifikasi** — status notifikasi berubah menjadi sudah dibaca dan badge angka belum dibaca berkurang/hilang
17. **Logout lalu login akun lain (tidak ada data akun sebelumnya)** — halaman Beranda/Pendaftaran menampilkan data milik akun baru tanpa sisa data akun sebelumnya
18. **Kondisi error atau offline** — tampilan pesan error koneksi dilengkapi tombol Coba Lagi
