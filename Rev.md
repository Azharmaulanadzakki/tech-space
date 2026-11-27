Revisi
Nama Aplikasi : TechSpace
Color Pallet : 
Dasar : tidak wajib pre test dan post test.
pre test dan post test dibikin on/off

Peta UI apps
3. Peta berkas UI

Warna utama, aksen, gelap, latar, gradasi header	
lib/core/theme/app_colors.dart

Bentuk tombol, kolom isian, font Poppins, skema Material	
lib/core/theme/app_theme.dart (ColorScheme.fromSeed mengatur tombol, bilah navigasi, progress bar)

Nama aplikasi bawaan, tagline, deskripsi	
lib/core/constants/app_strings.dart

Logo bawaan (sebelum logo admin termuat)	
lib/presentation/widgets/app_logo.dart

Per layar
Layar	Berkas utama
Layar awal (Splash)	
pages/splash/splash_page.dart. Memakai AppColors.heroGradient, AppLogo, dan nama dari branding

Landing	pages/landing/landing_page.dart, 
widgets/feature_card.dart, widgets/preview_3d_card.dart

Login, daftar, lupa password	
pages/auth/*.dart, widgets/app_text_field.dart

Kerangka siswa + bilah navigasi	
pages/student/main_shell.dart

Beranda	
pages/student/home_page.dart, widgets/overall_progress_card.dart, stat_card.dart, 
continue_course_card.dart, recommended_course_tile.dart

Daftar dan detail course	
courses_page.dart, course_detail/course_detail_page.dart, widgets/activity_tile.dart, material_tile.dart; kartu bersama: presentation/widgets/course_card.dart, course_status_badge.dart, course_thumbnail.dart

Penampil materi	
pages/student/material_viewer/*

Test	
pages/student/test/test_page.dart, widgets/test_intro_view.dart, quiz_view.dart, result_view.dart, test_dialogs.dart

Progress	
pages/student/progress/*, presentation/widgets/improvement_card.dart

Profil	
pages/student/profile_page.dart

Game	
pages/student/game/game_home_page.dart, mission_play_page.dart, widgets/*

Warna ruangan 3D	
pages/student/game/stage/stage_html.dart (kode hex seperti 0x94a3b8, latar siang bgDay, latar malam bgNight)

AR	
pages/student/ar/*, presentation/widgets/ar_widgets.dart

Panel admin	
pages/admin/* (dasbor, course, soal, siswa, pengguna, branding, bobot)

Komponen bersama 
(loading, kosong, galat, snackbar)	presentation/widgets/state_views.dart, app_snackbar.dart