# Auth Framework

Flutter starter framework for Firebase Authentication and role-based access.

## Features

Aplikasi menyediakan login, registrasi, reset password, pemulihan sesi, dan profil pengguna berbasis Cloud Firestore. Akun pertama menjadi admin; pendaftaran berikutnya menunggu persetujuan admin.

## Firebase configuration

Konfigurasi Firebase yang disertakan masih menunjuk project Gudang LA dan SPPG. Ganti opsi di `lib/firebase_options.dart`, `lib/firebase_options_dev.dart`, serta file layanan Firebase native sebelum menggunakan framework ini dengan project Anda sendiri. Terapkan `firestore.rules` ke Firestore project tersebut.

Jalankan aplikasi utama dengan `flutter run`; untuk konfigurasi development gunakan `flutter run -t lib/main_dev.dart`.

