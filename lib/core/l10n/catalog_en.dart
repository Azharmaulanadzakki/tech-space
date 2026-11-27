/// Katalog terjemahan Indonesia → Inggris.
///
/// Kuncinya adalah teks Indonesia apa adanya (yang dipakai di layar), jadi
/// layar yang belum diterjemahkan tetap tampil memakai teks aslinya.
/// Penanda `{nama}` diisi lewat argumen kedua [L10n.t].
const Map<String, String> englishCatalog = {
  // ---------- umum ----------
  'Batal': 'Cancel',
  'Simpan': 'Save',
  'Terapkan': 'Apply',
  'Hapus': 'Delete',
  'Tutup': 'Close',
  'Ubah': 'Edit',
  'Muat ulang': 'Reload',
  'Coba lagi': 'Try again',
  'Kolom': 'Field',
  'Nama': 'Name',
  'Email': 'Email',
  'Password': 'Password',
  'Admin': 'Admin',
  'Siswa': 'Student',
  'Lihat semua': 'See all',

  // ---------- navigasi ----------
  'Beranda': 'Home',
  'Kursus': 'Courses',
  'Progres': 'Progress',
  'Profil': 'Profile',

  // ---------- beranda ----------
  'Gagal memuat dashboard.': 'Failed to load the dashboard.',
  'Belum ada course yang tersedia.': 'No courses available yet.',
  'Halo, {nama} ': 'Hello, {nama} ',
  'Ayo lanjutkan belajarmu hari ini.': 'Let\'s continue learning today.',
  'Course selesai': 'Courses completed',
  'Sedang berjalan': 'In progress',
  'Nilai terbaru': 'Latest score',
  'Mulai Course Pertamamu': 'Start your first course',
  'Lanjutkan Belajar': 'Continue learning',
  'Rekomendasi Course': 'Recommended courses',

  // ---------- profil ----------
  'Keluar?': 'Log out?',
  'Kamu harus login lagi untuk melanjutkan belajar.':
      'You will need to log in again to continue learning.',
  'Keluar': 'Log out',
  'Bahasa aplikasi': 'App language',
  'Ganti bahasa antarmuka. Pilihan tersimpan di perangkat ini.':
      'Change the interface language. Your choice is saved on this device.',
  'Bahasa Indonesia': 'Indonesian',

  // ---------- autentikasi ----------
  'Selamat Datang': 'Welcome',
  'Masuk untuk melanjutkan belajar': 'Sign in to continue learning',
  'Lupa password?': 'Forgot password?',
  'Masuk': 'Sign in',
  'Belum punya akun?': 'Don\'t have an account?',
  'Daftar': 'Sign up',
  'Buat Akun': 'Create account',
  'Nama lengkap': 'Full name',
  'Konfirmasi password': 'Confirm password',
  'Lupa Password': 'Forgot password',
  'Masukkan email akunmu. Kami akan mengirim link untuk mengatur ulang password.':
      'Enter your account email. We will send a link to reset your password.',
  'Kirim Link Reset': 'Send reset link',

  // ---------- validasi isian ----------
  '{field} wajib diisi': '{field} is required',
  'Format email tidak valid': 'Invalid email format',
  'Password wajib diisi': 'Password is required',
  'Password minimal 6 karakter': 'Password must be at least 6 characters',
  'Konfirmasi password wajib diisi': 'Password confirmation is required',
  'Password tidak sama': 'Passwords do not match',

  // ---------- daftar kursus ----------
  'Gagal memuat daftar course.': 'Failed to load the course list.',
  'Semua': 'All',
  'Tidak ada course di kategori ini.': 'No courses in this category.',
  'Belum Dimulai': 'Not started',
  'Sedang Berjalan': 'In progress',
  'Selesai': 'Completed',
  '{n} menit': '{n} min',
  '{n} materi': '{n} materials',

  // ---------- halaman depan ----------
  'Preview Pembelajaran 3D': '3D learning preview',
  'Fitur Utama': 'Key features',
  'Course Terstruktur': 'Structured courses',
  'Materi dari pengenalan komponen sampai troubleshooting.':
      'From component basics to troubleshooting.',
  'Pre-Test & Post-Test': 'Pre-test & post-test',
  'Ukur peningkatan belajarmu di setiap course.':
      'Measure your improvement in every course.',
  'Simulasi 3D': '3D simulation',
  'Praktikum berbasis game tanpa takut salah pasang.':
      'Game-based practice without fear of wiring mistakes.',
  'Pantau Progress': 'Track progress',
  'Lihat nilai dan perkembangan belajarmu.':
      'See your scores and how far you have come.',
  'Register': 'Register',
  'Login': 'Login',
  'Mulai Belajar': 'Start learning',

  // ---------- circuit designer: daftar proyek ----------
  'Gagal membuat proyek.': 'Failed to create the project.',
  'Ganti nama proyek': 'Rename project',
  'Hapus proyek?': 'Delete project?',
  '"{nama}" akan dihapus permanen dari perangkat ini.':
      '"{nama}" will be permanently deleted from this device.',
  'Proyek baru': 'New project',
  'Gagal memuat proyek.': 'Failed to load projects.',
  'Rancang dan simulasikan rangkaian listrik sederhana: baterai, resistor, LED, saklar, dan lampu.': 'Design and simulate simple circuits: battery, resistor, LED, switch, and lamp.',
  'Proyek saya': 'My projects',
  'Belum ada proyek. Tekan Proyek baru atau mulai dari contoh di bawah.':
      'No projects yet. Tap New project or start from an example below.',
  '{n} komponen · {m} kabel': '{n} components · {m} wires',
  'Ganti nama': 'Rename',
  'Contoh rangkaian': 'Example circuits',

  // ---------- circuit designer: contoh rangkaian ----------
  'LED dan resistor': 'LED and resistor',
  'Rangkaian dasar: baterai 9 V, resistor 330 Ω, dan LED merah.':
      'Basic circuit: 9 V battery, 330 Ω resistor, and a red LED.',
  'LED tanpa resistor (bahaya)': 'LED without a resistor (dangerous)',
  'LED langsung ke baterai 9 V. Jalankan simulasi untuk melihat peringatannya.': 'An LED straight to a 9 V battery. Run the simulation to see the warning.',
  'Saklar dan lampu': 'Switch and lamp',
  'Baterai 6 V, saklar, dan lampu. Saat simulasi, ketuk saklar untuk menyalakannya.': 'A 6 V battery, a switch, and a lamp. While simulating, tap the switch to turn it on.',
  'Dua LED paralel': 'Two parallel LEDs',
  'Dua cabang LED dengan resistor masing-masing dari satu baterai.':
      'Two LED branches, each with its own resistor, from one battery.',
  'Pengisian kapasitor (RC)': 'Charging a capacitor (RC)',
  'Resistor 1 kΩ dan kapasitor 100 µF. Jalankan simulasi, lalu ketuk kapasitor: tegangannya naik perlahan ke 9 V.': 'A 1 kΩ resistor and a 100 µF capacitor. Run the simulation, then tap the capacitor: its voltage climbs slowly to 9 V.',
  'Peredup LED (potensiometer)': 'LED dimmer (potentiometer)',
  'Potensiometer 10 kΩ mengatur arus ke LED. Saat simulasi, geser slider wiper untuk meredupkan atau menerangkan.': 'A 10 kΩ potentiometer controls the current to the LED. While simulating, drag the wiper slider to dim or brighten it.',
  'Dioda: arah arus': 'Diode: current direction',
  'Dioda di depan LED. Putar dioda 180 derajat lalu jalankan lagi: arus terblokir dan LED padam.': 'A diode in front of the LED. Rotate the diode 180 degrees and run again: current is blocked and the LED goes dark.',
  'ESP32: LED berkedip': 'ESP32: blinking LED',
  'GPIO14 menyalakan LED lewat resistor 330 Ω. Program blok membuat LED berkedip setiap 0,5 detik.': 'GPIO14 drives the LED through a 330 Ω resistor. The block program blinks it every 0.5 seconds.',
  'ESP32: saklar ke GPIO': 'ESP32: switch on a GPIO',
  'Saklar menghubungkan 3V3 ke GPIO4. Program blok menyalakan LED di GPIO14 selama saklar tertutup.': 'The switch connects 3V3 to GPIO4. The block program lights the LED on GPIO14 while the switch is closed.',

  // ---------- circuit designer: editor ----------
  'Tersimpan': 'Saved',
  'Menyimpan...': 'Saving...',
  'Urungkan': 'Undo',
  'Ulangi': 'Redo',
  'Hentikan simulasi': 'Stop simulation',
  'Mulai simulasi': 'Start simulation',
  'Pas ke layar': 'Fit to screen',
  'Sembunyikan breadboard': 'Hide breadboard',
  'Tampilkan breadboard': 'Show breadboard',
  'Simpan sekarang': 'Save now',
  'Ketuk pin tujuan untuk menyambungkan kabel.':
      'Tap the target pin to connect the wire.',

  // ---------- circuit designer: panel komponen ----------
  'Tambah komponen': 'Add component',
  'Ketuk satu pin lalu pin lain untuk membuat kabel. Seret komponen untuk memindahkan.':
      'Tap one pin then another to make a wire. Drag a component to move it.',
  'Lainnya...': 'Other...',
  'Tegangan baterai': 'Battery voltage',
  'Nilai resistor': 'Resistor value',
  'Terbuka': 'Open',
  'Tertutup': 'Closed',
  'Lampu 6 V, 0,6 W. Terang penuh pada 6 V, redup di bawahnya, dan bisa putus jika tegangan terlalu tinggi.': 'Lamp 6 V, 0.6 W. Full brightness at 6 V, dimmer below that, and it can burn out if the voltage is too high.',
  'Dioda penyearah: arus hanya mengalir dari anoda ke katoda setelah tegangan maju sekitar 0,7 V. Batas aman 1 A.': 'Rectifier diode: current flows from anode to cathode only after about 0.7 V forward voltage. Safe limit 1 A.',
  'Hambatan total': 'Total resistance',
  'Wiper': 'Wiper',
  'Kapasitansi': 'Capacitance',
  'Papan ESP32: pin 3V3 dan VIN menjadi sumber daya, GND menjadi acuan 0 V. Dua belas pin GPIO diatur lewat program blok.': 'ESP32 board: the 3V3 and VIN pins supply power and GND is the 0 V reference. Twelve GPIO pins are driven by the block program.',
  'Susun program': 'Build a program',
  'Ubah program ({n} blok)': 'Edit program ({n} blocks)',
  'Kosongkan': 'Clear',
  'Putar': 'Rotate',
  'Duplikat': 'Duplicate',
  'Kabel terpilih': 'Wire selected',
  'Hapus kabel': 'Delete wire',
  'Daya 3,3 V': '3.3 V supply',
  'Acuan 0 V': '0 V reference',
  'Daya 5 V': '5 V supply',
  'Tegangan:': 'Voltage:',
  'Arus:': 'Current:',
  'Daya:': 'Power:',

  // ---------- circuit designer: simulasi ----------
  'Simulasi berjalan': 'Simulation running',
  'Waktu {t} s': 'Time {t} s',
  'Ketuk saklar untuk membuka atau menutupnya. Ketuk komponen lain untuk melihat bacaannya.': 'Tap a switch to open or close it. Tap another component to see its readings.',
  'ESP32 · belum ada program': 'ESP32 · no program yet',
  'ESP32 · {n} blok berjalan': 'ESP32 · {n} blocks running',
  'Program': 'Program',
  'Kosongkan kapasitor': 'Clear capacitors',
  'Ulangi program': 'Restart program',

  // ---------- circuit designer: editor program blok ----------
  'Program blok': 'Block program',
  '{n} blok': '{n} blocks',
  'Blok dijalankan berurutan mengikuti waktu simulasi. Tekan tombol putar di halaman untuk menjalankannya.': 'Blocks run in order following the simulation clock. Press the play button on the page to run them.',
  'Kosongkan program': 'Clear program',
  'Belum ada blok. Tambahkan blok pertama di bawah.':
      'No blocks yet. Add your first block below.',
  'Bagian ini kosong.': 'This section is empty.',
  'Atur pin': 'Set pin',
  'Tunggu': 'Wait',
  'Pengulangan': 'Repeat',
  'Jika': 'If',
  'Naik': 'Up',
  'Turun': 'Down',
  'Pilih pin GPIO': 'Choose a GPIO pin',
  'Keadaan': 'State',
  'Jumlah': 'Count',
  'terus-menerus': 'forever',
  '{n} kali': '{n} times',
  'selalu': 'always',
  'Isi ulangan': 'Loop body',
  'Pin': 'Pin',
  'Maka': 'Then',
  'Selain itu': 'Otherwise',
  'Tunggu {ms} ms': 'Wait {ms} ms',
  'Ulangi terus ({n} blok)': 'Repeat forever ({n} blocks)',
  'Ulangi {n} kali ({m} blok)': 'Repeat {n} times ({m} blocks)',
  'Jika pin {n} {level} ({a}/{b} blok)': 'If pin {n} {level} ({a}/{b} blocks)',

  // ---------- nama komponen ----------
  'Baterai': 'Battery',
  'Resistor': 'Resistor',
  'Saklar': 'Switch',
  'Lampu': 'Lamp',
  'Dioda': 'Diode',
  'Potensiometer': 'Potentiometer',
  'Kapasitor': 'Capacitor',
  'Merah': 'Red',
  'Hijau': 'Green',
  'Kuning': 'Yellow',
  'Biru': 'Blue',
  'Putih': 'White',

  // ---------- peringatan simulasi ----------
  'Rangkaian tidak dapat dihitung. Periksa sambungan kabel.':
      'The circuit cannot be solved. Check the wiring.',
  'Korsleting! Kutub baterai tersambung tanpa hambatan yang cukup.': 'Short circuit! The battery terminals are connected without enough resistance.',
  'Korsleting: arus terlalu besar.': 'Short circuit: current too high.',
  'Resistor kepanasan: daya melebihi 0,25 W.':
      'Resistor overheating: power above 0.25 W.',
  'Daya melebihi 0,25 W, resistor bisa terbakar.':
      'Power above 0.25 W, the resistor may burn.',
  'Arus melebihi 30 mA, LED bisa terbakar. Tambahkan resistor.':
      'Current above 30 mA, the LED may burn. Add a resistor.',
  'LED melebihi arus aman. Tambahkan resistor pembatas arus.':
      'The LED exceeds its safe current. Add a current-limiting resistor.',
  'LED terpasang terbalik.': 'The LED is installed backwards.',
  'LED terpasang terbalik: sambungkan anoda ke sisi positif.':
      'The LED is backwards: connect the anode to the positive side.',
  'Arus melebihi 1 A, dioda bisa terbakar.':
      'Current above 1 A, the diode may burn.',
  'Dioda melebihi arus 1 A. Tambahkan resistor pembatas arus.':
      'The diode exceeds 1 A. Add a current-limiting resistor.',
  'Dioda menahan arus (bias mundur).':
      'The diode blocks current (reverse bias).',
  'Saklar terbuka: arus terputus.': 'Switch open: current is cut off.',
  'Lampu terlalu terang: tegangan melebihi rating 6 V.':
      'Lamp too bright: voltage above its 6 V rating.',
  'Tegangan terlalu tinggi, filamen bisa putus.':
      'Voltage too high, the filament may break.',
  'Potensiometer kepanasan: daya melebihi 0,25 W.':
      'Potentiometer overheating: power above 0.25 W.',
  'Daya melebihi 0,25 W, potensiometer bisa terbakar.':
      'Power above 0.25 W, the potentiometer may burn.',
  'Kapasitor melebihi tegangan 25 V.': 'Capacitor above 25 V.',
  'Tegangan melebihi 25 V, kapasitor bisa rusak.':
      'Voltage above 25 V, the capacitor may be damaged.',
  'Belum ada arus mengalir: rangkaian belum tertutup atau saklar terbuka.':
      'No current is flowing: the circuit is not closed or the switch is open.',
  'Korsleting pada pin daya ESP32! Periksa sambungan 3V3 dan GND.':
      'Short circuit on the ESP32 power pins! Check the 3V3 and GND wiring.',
  'Arus pin daya terlalu besar, papan bisa rusak.':
      'Power pin current too high, the board may be damaged.',
  'Belum ada pin keluaran. Susun program blok lalu jalankan.':
      'No output pins yet. Build a block program and run it.',
  '{a} pin keluaran aktif, {b} berlogika HIGH.':
      '{a} output pins active, {b} HIGH.',
  'Tegangan wiper: {v} terhadap acuan 0 V.':
      'Wiper voltage: {v} against the 0 V reference.',
  'ESP32 · tanpa program': 'ESP32 · no program',
  'ESP32 · {n} blok': 'ESP32 · {n} blocks',

  // ---------- detail course ----------
  'Detail Course': 'Course details',
  'Peningkatan': 'Improvement',
  'Belum ada materi untuk course ini.': 'No materials for this course yet.',
  'Simulasi Smart Home (IoT)': 'Smart Home simulation (IoT)',
  'Bacaan': 'Reading',

  // ---------- progres ----------
  'Gagal memuat progress.': 'Failed to load progress.',
  'Pantau perkembangan belajarmu.': 'Track your learning progress.',
  'Rata-rata pre-test': 'Average pre-test score',
  'Rata-rata post-test': 'Average post-test score',
  'Progress per Course': 'Progress per course',
  'Riwayat Pembelajaran': 'Learning history',
  'Belum ada aktivitas. Mulai dengan mengerjakan pre-test di salah satu course.':
      'No activity yet. Start by taking a pre-test in one of the courses.',
  'Tampilkan lebih sedikit': 'Show less',
  'Tampilkan semua ({n})': 'Show all ({n})',
  'Progress Course': 'Course progress',
  'Course tidak tersedia.': 'Course unavailable.',
  'Pre-test': 'Pre-test',
  'Post-test': 'Post-test',
  'Nilai {n}': 'Score: {n}',
  'Belum dikerjakan': 'Not taken yet',
  'Memulai course': 'Started course',
  'Sudah dimulai': 'Started',
  'Belum dimulai': 'Not started',
  'Belum ada materi': 'No materials yet',
  '{a} dari {b} materi selesai': '{a} of {b} materials completed',
  'Simulasi selesai': 'Simulation completed',
  'Belum dimainkan': 'Not played yet',
  'Selesaikan semua langkah di atas': 'Complete all the steps above',
  'Selamat, course ini sudah selesai':
      'Congratulations, this course is complete',
  'Perjalanan Belajar': 'Learning journey',
  'Mulai Course': 'Start course',
  'Buka Course': 'Open course',
  'Belum': 'Not yet',
  'Materi': 'Materials',
  'Pre-test selesai · Nilai {n}': 'Pre-test completed · Score: {n}',
  'Post-test selesai · Nilai {n}': 'Post-test completed · Score: {n}',
  'dari': 'of',
  '{completed} dari {total} course selesai':
      '{completed} of {total} courses completed',
  'Belum ada course yang selesai.': 'No courses completed yet.',
  'Progress Pembelajaran': 'Learning progress',
  // ---------- hasil test / improvement ----------

  'Nilai pre-test tidak tersedia': 'Pre-test score not available',
  'Naik +{n} poin': 'Up +{n} points',
  'Turun {n} poin': 'Down {n} points',
  'Nilai tidak berubah': 'Score unchanged',
  'Perkembangan Belajar': 'Learning progress',
  'Selamat! Course ini sudah selesai 🎉':
      'Congratulations! This course is complete 🎉',
  'Hasil {n}': 'Results: {n}',
  'Benar': 'Correct',
  'Salah': 'Wrong',
  'Total soal': 'Total questions',
  'dari skala 0 sampai 100': 'on a scale of 0 to 100',
  'Tidak apa-apa, ini baru awal. Pelajari materinya, lalu ukur peningkatanmu di post-test.': 'It\'s okay, this is just the beginning. Study the materials, then measure your improvement in the post-test.',
  'Pengetahuan awalmu sudah baik. Tetap pelajari materinya untuk memperdalam.': 'Your initial knowledge is good. Keep studying the materials to deepen it.',
  'Pembahasan': 'Explanation',
  'Tidak dijawab': 'Unanswered',
  'Soal {n}': 'Question {n}',
  'Kembali ke Course': 'Back to course',
  'Pre-Test': 'Pre-test',
  'Post-Test': 'Post-test',

  // ---------- alur test ----------
  'Test belum tersedia.': 'Test not available yet.',
  'Gagal memuat test.': 'Failed to load the test.',
  'Mengirim jawaban dan menghitung nilai...':
      'Submitting answers and calculating the score...',
  'Soal {a} dari {b}': 'Question {a} of {b}',
  'Sebelumnya': 'Previous',
  'Berikutnya': 'Next',
  'Kirim Jawaban': 'Submit answers',
  'Kirim jawaban?': 'Submit answers?',
  'Masih ada {n} soal yang belum dijawab. Jawaban tidak bisa diubah setelah dikirim.': 'There are still {n} unanswered questions. Answers cannot be changed after submission.',
  'Jawaban tidak bisa diubah setelah dikirim.':
      'Answers cannot be changed after submission.',
  'Periksa lagi': 'Check again',
  'Kirim': 'Submit',
  'Keluar dari test?': 'Leave the test?',
  'Jawaban yang belum dikirim tidak tersimpan. Kamu bisa melanjutkan nanti, tetapi waktu tetap berjalan jika test ini memakai timer.': 'Unsubmitted answers are not saved. You can continue later, but the timer keeps running if this test has one.',
  'Lanjut mengerjakan': 'Keep working',
  '{n} soal': '{n} questions',
  'Semua soal yang tersedia': 'All available questions',
  'Tanpa batas waktu': 'No time limit',
  'Urutan soal diacak': 'Questions are shuffled',
  'Jawaban tidak bisa diubah setelah dikirim':
      'Answers cannot be changed after submission',
  'Hanya bisa dikerjakan satu kali': 'Can only be taken once',
  'Waktu tetap berjalan walau aplikasi ditutup':
      'The timer keeps running even if the app is closed',
  'Kamu punya sesi yang belum selesai. Tekan Lanjutkan untuk meneruskannya.':
      'You have an unfinished session. Tap Continue to resume it.',
  'Lanjutkan': 'Continue',
  'Mulai': 'Start',

  // ---------- game ----------
  '1. Baca tujuan dan kondisi awal misi.':
      '1. Read the mission goal and initial state.',
  '2. Pasang komponen ke dudukannya.':
      '2. Install the components into their slots.',
  '3. Sambungkan kabel dari tiap komponen ke pin yang cocok.':
      '3. Connect a wire from each component to the matching pin.',
  '4. Susun blok logika: JIKA kondisi MAKA perintah LAINNYA perintah.':
      '4. Build logic blocks: IF condition THEN action ELSE action.',
  '5. Jalankan simulasi dan amati respons perangkat.':
      '5. Run the simulation and observe how devices respond.',
  '6. Selesaikan semua objektif untuk mendapat nilai dan bintang.':
      '6. Complete all objectives to earn a score and stars.',
  'A-Frame tidak aktif di halaman panggung.':
      'A-Frame is not active on the stage page.',
  'ATAU (salah satu)': 'OR (either one)',
  'Ada gerakan': 'Motion detected',
  'Adegan 3D gagal dibuat: {e}': 'Failed to create the 3D scene: {e}',
  'Aturan baru': 'New rule',
  'Aturan dibaca dari atas ke bawah tiap 0,1 detik. Jika dua aturan memberi perintah ke perangkat yang sama, aturan paling bawah menang. Perangkat tanpa perintah mempertahankan keadaannya.': 'Rules are read from top to bottom every 0.1 seconds. If two rules command the same device, the lower rule wins. Devices with no command keep their current state.',
  'Baca tujuan misi': 'Read the mission goal',
  'Batalkan pilihan': 'Clear selection',
  'Batas {n} aturan tercapai': 'Limit of {n} rules reached',
  'Belum ada aturan. Tekan Tambah aturan.': 'No rules yet. Tap Add rule.',
  'Belum berhasil': 'Not successful yet',
  'Butuh pin: {pins}': 'Needs pin: {pins}',
  'Cahaya {n} lux': 'Light {n} lux',
  'Cara bermain': 'How to play',
  'Coba 3D': 'Try 3D',
  'Course ini tidak memakai simulasi.':
      'This course does not use a simulation.',
  'DAN (semua harus benar)': 'AND (all must be true)',
  'Demo Panggung 3D': '3D stage demo',
  'Detik {s} / {d}': 'Second {s} / {d}',
  'Detik {s} · suhu {temp}°C · cahaya {light} lux · gerakan {motion}':
      'Second {s} · temperature {temp}°C · light {light} lux · motion {motion}',
  'Di rak': 'On the rack',
  'Di rak · butuh {kind}': 'On the rack · needs a {kind}',
  'Diagnosis disalin. Tempel ke chat.': 'Diagnostics copied. Paste into chat.',
  'Edit': 'Edit',
  'Edit aturan': 'Edit rule',
  'Gagal memuat course.': 'Failed to load the course.',
  'Gagal memuat progres game.': 'Failed to load game progress.',
  'Gagal menyiapkan panggung 3D: {e}': 'Failed to set up the 3D stage: {e}',
  'Game Smart Home (IoT)': 'Smart Home game (IoT)',
  'Halaman panggung gagal dimuat: {e}.': 'Failed to load the stage page: {e}.',
  'Hapus kondisi': 'Remove condition',
  'Hapus perintah': 'Remove action',
  'Hasil ini tetap tersimpan di perangkat. Tekan Kirim sekarang untuk mencoba lagi. Jika tetap ditolak, hubungi guru.': 'These results stay saved on the device. Tap Send now to try again. If they are rejected again, contact your teacher.',
  'Hasil tersimpan di perangkat dan belum terkirim.':
      'Results are saved on the device and have not been sent yet.',
  'Hubungkan kabel': 'Connect the wires',
  'JIKA': 'IF',
  'Jalankan simulasi': 'Run simulation',
  'Kabel': 'Wires',
  'Kabel disambung otomatis ke pin yang cocok.':
      'Wires connected automatically to the matching pins.',
  'Kecepatan': 'Speed',
  'Kembali ke daftar misi': 'Back to mission list',
  'Kirim sekarang': 'Send now',
  'Kondisi': 'Condition',
  'Kondisi awal': 'Initial state',
  'LAINNYA': 'ELSE',
  'LAINNYA (jika kondisi tidak terpenuhi, opsional)':
      'ELSE (if the condition is not met, optional)',
  'Langkah': 'Steps',
  'Lengkapi semua kondisi: pilih sensor dan isi nilai berupa angka.':
      'Complete all conditions: choose a sensor and enter a numeric value.',
  'Lepas': 'Remove',
  'Lewati': 'Skip',
  'Logika': 'Logic',
  'MAKA': 'THEN',
  'Matikan untuk melihat rumah tanpa logika.':
      'Turn off to view the house without logic.',
  'Menampilkan hasil...': 'Showing results...',
  'Mengirim hasil...': 'Sending results...',
  'Menyiapkan panggung 3D...': 'Preparing the 3D stage...',
  'Misi': 'Mission',
  'Misi berikutnya: {title}': 'Next mission: {title}',
  'Misi selesai!': 'Mission complete!',
  'Misi tidak ditemukan.': 'Mission not found.',
  'Misi: {id}': 'Mission: {id}',
  'Mohon tunggu sebentar.': 'Please wait a moment.',
  'Nilai': 'Value',
  'Nilai terbaik {best} · {n} percobaan': 'Best score {best} · {n} attempts',
  'Pakai aturan acuan': 'Use reference rules',
  'Panggung 3D gagal. Simulasi tetap berjalan, hasilnya ada di bawah.': 'The 3D stage failed. The simulation still runs; results are shown below.',
  'Panggung 3D hanya tersedia di aplikasi Android.':
      'The 3D stage is only available in the Android app.',
  'Panggung 3D tidak siap dalam 30 detik.':
      'The 3D stage was not ready within 30 seconds.',
  'Panggung 3D tidak tersedia. Mode 2D aktif, misi tetap bisa dimainkan.': 'The 3D stage is unavailable. 2D mode is active; the mission is still playable.',
  'Pasang': 'Install',
  'Pasang komponen': 'Install components',
  'Pasang perangkat dulu di tab Pasang, baru kabelnya bisa disambung.':
      'Install devices in the Install tab first, then you can connect wires.',
  'Pasang {name} di...': 'Install {name} at...',
  'Perangkat dilepas dari {slot}.': 'Device removed from {slot}.',
  'Perangkat sedang offline. Hasil aman di perangkat dan dikirim otomatis saat kamu membuka game dengan internet.': 'The device is offline. Results are safe on the device and will be sent automatically when you open the game with internet access.',
  'Perangkat yang sama tidak boleh muncul dua kali di {branch}.':
      'The same device cannot appear twice in {branch}.',
  'Perbaiki rakitan': 'Fix the setup',
  'Perbaiki rakitan untuk nilai lebih tinggi':
      'Fix the setup for a higher score',
  'Peringatan: {w}': 'Warning: {w}',
  'Perintah': 'Action',
  'Pilih': 'Select',
  'Pilih komponen, lalu ketuk dudukan hijau di panggung 3D. Atau tekan Pasang. Ketuk dudukan yang terisi untuk melepasnya.': 'Choose a component, then tap a green slot on the 3D stage. Or tap Install. Tap an occupied slot to remove the device.',
  'Pilih perangkat': 'Choose a device',
  'Pilih perangkat di rak dulu, baru ketuk dudukan.':
      'Choose a device from the rack first, then tap a slot.',
  'Pilih perangkat di rak, lalu ketuk dudukan yang berkedip hijau di panggung.': 'Choose a device from the rack, then tap the slot flashing green on the stage.',
  'Pilih perangkat untuk setiap perintah di {branch}.':
      'Choose a device for every action in {branch}.',
  'Pilih pin papan kontrol untuk tiap perangkat. Jenis pin harus cocok.':
      'Choose a control-board pin for each device. The pin type must match.',
  'Pilih sensor': 'Choose a sensor',
  'Pin terpakai: {pins}': 'Pins in use: {pins}',
  'Poin objektif {base}': 'Objective points {base}',
  'Poin objektif {base} − {p} ({n} kesalahan)':
      'Objective points {base} − {p} ({n} mistakes)',
  'Pustaka A-Frame belum terpasang di aplikasi (assets/ar/aframe.min.js). Periksa berkas dan pubspec.yaml, lalu jalankan ulang flutter run.': 'The A-Frame library is not installed in the app (assets/ar/aframe.min.js). Check the file and pubspec.yaml, then run flutter run again.',
  'Rak komponen': 'Component rack',
  'Rata-rata nilai terbaik: {n}': 'Average best score: {n}',
  'Reset': 'Reset',
  'Salin diagnosis': 'Copy diagnostics',
  'Sambung kabel otomatis': 'Auto-connect wires',
  'Selesai. Belum semua objektif terpenuhi, nilai {n}.':
      'Done. Not all objectives were met; score {n}.',
  'Selesai. Semua objektif terpenuhi, nilai {n}.':
      'Done. All objectives met; score {n}.',
  'Selesaikan misi pertama untuk mendapat nilai.':
      'Complete the first mission to earn a score.',
  'Selesaikan misi sebelumnya dulu.': 'Complete the previous mission first.',
  'Selesaikan misi sebelumnya untuk membuka.':
      'Complete the previous mission to unlock this one.',
  'Selesaikan semua misi di bawah untuk menyelesaikan simulasi course ini dan membuka post-test.': 'Complete all missions below to finish this course simulation and unlock the post-test.',
  'Semua hasil sudah terkirim': 'All results have been sent',
  'Semua misi selesai. Hasilnya tercatat ke course saat terkirim (butuh internet). Ikon awan di pojok kanan atas menunjukkan statusnya.': 'All missions are complete. Results are recorded to the course once sent (internet required). The cloud icon in the top-right corner shows the status.',
  'Semua perangkat sudah terpasang.': 'All devices are installed.',
  'Siap: {ready}': 'Ready: {ready}',
  'Simpan aturan': 'Save rule',
  'Simulasi': 'Simulation',
  'Simulasi berjalan...': 'Simulation running...',
  'Simulasi course ini sudah tercatat selesai.':
      'This course simulation is already recorded as complete.',
  'Simulasi course selesai! Post-test terbuka setelah hasil terkirim.':
      'Course simulation complete! The post-test opens once results are sent.',
  'Simulasi: {title}': 'Simulation: {title}',
  'Suhu {n}°C': 'Temperature {n}°C',
  'Susun blok logika': 'Build logic blocks',
  'Tambah aturan': 'Add rule',
  'Tambahkan minimal satu perintah pada MAKA.':
      'Add at least one action to THEN.',
  'Terpasang di {slot}': 'Installed at {slot}',
  'Terpasang di {slot}.': 'Installed at {slot}.',
  'Terpasang {installed}/{total} · kabel {wired}/{total} · {rules} aturan':
      'Installed {installed}/{total} · wires {wired}/{total} · {rules} rules',
  'Terpasang · belum ada kabel': 'Installed · no wire yet',
  'Terpasang · kabel ke {pin}': 'Installed · wired to {pin}',
  'Tidak ada dudukan kosong untuk perangkat ini.':
      'No empty slot for this device.',
  'Tidak ada gerakan': 'No motion',
  'Tidak ada hasil yang menunggu.': 'No results are pending.',
  'Tujuan': 'Goal',
  'WebGL tidak tersedia di WebView perangkat ini. Perbarui "Android System WebView" dan Chrome lewat Play Store.': 'WebGL is not available in this device WebView. Update "Android System WebView" and Chrome via the Play Store.',
  'Yang dinilai': 'Graded objectives',
  'atau': 'or',
  'tidak': 'no',
  'ya': 'yes',
  '{done} dari {total} misi selesai': '{done} of {total} missions completed',
  '{n} aturan': '{n} rules',
  '{n} hasil ditolak server': '{n} results rejected by the server',
  '{n} hasil menunggu dikirim': '{n} results waiting to be sent',
  '{n} percobaan, belum selesai': '{n} attempts, not completed',
};
