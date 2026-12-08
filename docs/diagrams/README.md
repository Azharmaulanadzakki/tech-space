# Diagram TechSpace

Kumpulan diagram untuk dokumentasi/manual book aplikasi TechSpace.

Use case dan flowchart dipisah per role: **User/Siswa**, **Guru**, dan **Admin**. Hak Super Admin ditandai pada diagram Admin.

## File

| File | Isi |
|---|---|
| `01-use-case-user.drawio` | Use case role User/Siswa |
| `01-use-case-guru.drawio` | Use case role Guru |
| `01-use-case-admin.drawio` | Use case role Admin + catatan akses Super Admin |
| `02-dfd-level-0.drawio` | Context diagram / DFD Level 0 |
| `03-dfd-level-1.drawio` | DFD Level 1 dengan proses dan data store |
| `04-erd.drawio` | ERD konseptual koleksi Firestore |
| `05-flowchart-siswa.drawio` | Flowchart alur User/Siswa |
| `05-flowchart-guru.drawio` | Flowchart alur Guru |
| `05-flowchart-admin.drawio` | Flowchart alur Admin + Super Admin |
| `techspace-all-diagrams.drawio` | Semua diagram dalam satu file, 9 halaman |

## Cara membuka dan mengedit

1. Buka [app.diagrams.net](https://app.diagrams.net) atau draw.io desktop.
2. Pilih **Open Existing Diagram**.
3. Pilih file `.drawio` di folder ini.
4. Edit teks, posisi, warna, atau konektor sesuai kebutuhan.
5. Simpan kembali sebagai `.drawio` agar XML tetap bisa diedit.

File `.drawio` pada dasarnya adalah XML. Jika ingin melihat XML mentah, buka file dengan editor teks.

## Regenerasi

Jika struktur aplikasi berubah, edit `generate_diagrams.py` lalu jalankan:

```bash
python docs/diagrams/generate_diagrams.py
```

## Catatan model data

Firestore adalah database NoSQL. ERD di folder ini adalah **model konseptual**, bukan skema relasional fisik:

- `courseProgress` memakai ID komposit `userId_courseId`.
- `testAttempts` memakai ID komposit `userId_testId`.
- `courseReviews` memakai ID komposit `userId_courseId`.
- Relasi 1:N pada ERD menggambarkan kepemilikan data, bukan foreign key fisik.
