# pbl_finance

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Data per pengguna

Transaksi dan budget baru disimpan di Firebase Realtime Database pada
`/user_data/{firebaseUserId}/transactions` dan
`/user_data/{firebaseUserId}/budgets`. Riwayat chat tetap berada di
`/riwayat_chat/{firebaseUserId}`. Data lama pada node global yang tidak memiliki
identitas pemilik tidak dimigrasikan karena pemiliknya tidak dapat ditentukan.

Path per pengguna di aplikasi membatasi data yang ditampilkan dan diubah, tetapi
belum menggantikan kontrol akses Firebase. Autentikasi proyek saat ini memakai
data `users` sendiri, bukan Firebase Authentication; sebelum mengandalkan isolasi
ini untuk keamanan produksi, aktifkan Firebase Authentication dan Realtime
Database Security Rules yang memverifikasi `auth.uid` terhadap `firebaseUserId`.

Saat akun admin teridentifikasi dari key, `id`, `username`, nama, role, atau
email `admin`, login memindahkan record lama tanpa `user_id` dari
`/transaksi`, `/budgets`, dan `/chat_history` ke path akun admin. Data yang sudah
memiliki `user_id` akun lain tidak disentuh. Firebase key pada `/users/{key}`
tetap menjadi ID kanonis untuk semua path dan operasi data; field `id` angka
pada profil bukan ID pemilik data.
