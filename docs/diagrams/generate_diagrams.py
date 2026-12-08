"""Generate diagram XML (.drawio) untuk dokumentasi TechSpace.

Jalankan: python docs/diagrams/generate_diagrams.py
File hasil dapat dibuka di https://app.diagrams.net atau draw.io desktop.
"""

from __future__ import annotations

import html
from datetime import datetime
from pathlib import Path

OUT = Path(__file__).resolve().parent

ACTOR = (
    "shape=umlActor;verticalLabelPosition=bottom;verticalAlign=top;"
    "html=1;outlineConnect=0;fontSize=12;"
)
USECASE = (
    "ellipse;whiteSpace=wrap;html=1;fillColor=#d5e8d4;"
    "strokeColor=#82b366;fontSize=11;"
)
BOUNDARY = (
    "rounded=0;whiteSpace=wrap;html=1;fillColor=none;strokeColor=#64748B;"
    "dashed=1;verticalAlign=top;spacingTop=10;fontStyle=1;fontSize=13;"
)
PROCESS = (
    "ellipse;whiteSpace=wrap;html=1;fillColor=#ffe6cc;"
    "strokeColor=#d79b00;fontSize=12;"
)
EXTERNAL = (
    "rounded=0;whiteSpace=wrap;html=1;fillColor=#f5f5f5;"
    "strokeColor=#666666;fontSize=11;"
)
STORE = (
    "shape=datastore;whiteSpace=wrap;html=1;fillColor=#fff2cc;"
    "strokeColor=#d6b656;fontSize=11;"
)
ENTITY = (
    "rounded=1;whiteSpace=wrap;html=1;fillColor=#dae8fc;"
    "strokeColor=#6c8ebf;align=left;verticalAlign=top;spacing=10;fontSize=11;"
)
START = (
    "rounded=1;arcSize=50;whiteSpace=wrap;html=1;fillColor=#d5e8d4;"
    "strokeColor=#82b366;fontStyle=1;fontSize=12;"
)
DECISION = (
    "rhombus;whiteSpace=wrap;html=1;fillColor=#fff2cc;"
    "strokeColor=#d6b656;fontSize=11;"
)
FLOW = (
    "rounded=0;whiteSpace=wrap;html=1;fillColor=#dae8fc;"
    "strokeColor=#6c8ebf;fontSize=11;"
)
SUBPROCESS = (
    "rounded=1;whiteSpace=wrap;html=1;fillColor=#e1d5e7;"
    "strokeColor=#9673a6;fontSize=11;"
)
NOTE = (
    "shape=note;whiteSpace=wrap;html=1;fillColor=#fff2cc;"
    "strokeColor=#d6b656;align=left;verticalAlign=top;spacing=8;fontSize=10;"
)

EDGE = (
    "endArrow=classic;html=1;rounded=0;strokeColor=#334155;"
    "fontSize=10;labelBackgroundColor=#FFFFFF;"
)
EDGE_ORTHO = EDGE + "edgeStyle=orthogonalEdgeStyle;"
ASSOC = "endArrow=none;html=1;strokeColor=#64748B;fontSize=10;"
GENERAL = "endArrow=block;endFill=0;html=1;strokeColor=#334155;"
ER = (
    "startArrow=ERone;startFill=0;endArrow=ERmany;endFill=0;"
    "html=1;edgeStyle=orthogonalEdgeStyle;rounded=0;strokeColor=#334155;"
    "fontSize=10;labelBackgroundColor=#FFFFFF;"
)


def esc(value: object) -> str:
    return html.escape(str(value), quote=True)


class Diagram:
    def __init__(self, name: str, width: int = 1600, height: int = 1000):
        self.name = name
        self.width = width
        self.height = height
        self.cells: list[str] = []
        self.counter = 0

    def _id(self, prefix: str) -> str:
        self.counter += 1
        return f"{prefix}{self.counter}"

    def node(
        self,
        label: str,
        style: str,
        x: int,
        y: int,
        w: int,
        h: int,
    ) -> str:
        cid = self._id("n")
        self.cells.append(
            f'<mxCell id="{cid}" value="{esc(label)}" style="{esc(style)}" '
            f'vertex="1" parent="1"><mxGeometry x="{x}" y="{y}" '
            f'width="{w}" height="{h}" as="geometry"/></mxCell>'
        )
        return cid

    def edge(
        self,
        source: str,
        target: str,
        label: str = "",
        style: str = EDGE_ORTHO,
    ) -> str:
        cid = self._id("e")
        self.cells.append(
            f'<mxCell id="{cid}" value="{esc(label)}" style="{esc(style)}" '
            f'edge="1" parent="1" source="{source}" target="{target}">'
            '<mxGeometry relative="1" as="geometry"/></mxCell>'
        )
        return cid

    def xml(self) -> str:
        body = "\n".join(self.cells)
        return (
            f'<diagram id="{esc(self.name.lower().replace(" ", "-"))}" '
            f'name="{esc(self.name)}">'
            f'<mxGraphModel dx="1400" dy="900" grid="1" gridSize="10" '
            f'guides="1" tooltips="1" connect="1" arrows="1" fold="1" '
            f'page="1" pageScale="1" pageWidth="{self.width}" '
            f'pageHeight="{self.height}" math="0" shadow="0">'
            f"<root><mxCell id=\"0\"/><mxCell id=\"1\" parent=\"0\"/>"
            f"{body}</root></mxGraphModel></diagram>"
        )


def mxfile(diagrams: list[Diagram]) -> str:
    stamp = datetime.now().isoformat(timespec="seconds")
    pages = "\n".join(d.xml() for d in diagrams)
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<mxfile host="app.diagrams.net" modified="{stamp}" '
        'agent="TechSpace documentation" version="24.7.17" type="device">\n'
        f"{pages}\n</mxfile>\n"
    )


def actor(d: Diagram, label: str, x: int, y: int) -> str:
    return d.node(label, ACTOR, x, y, 30, 60)


def usecase(d: Diagram, label: str, x: int, y: int, w: int = 180, h: int = 58) -> str:
    return d.node(label, USECASE, x, y, w, h)


def entity(d: Diagram, title: str, fields: list[str], x: int, y: int) -> str:
    label = f"<b>{title}</b><br>" + "<br>".join(fields)
    height = 42 + len(fields) * 17
    return d.node(label, ENTITY, x, y, 280, height)


def role_use_case(
    title: str,
    actor_label: str,
    items: list[str],
    note: str,
    *,
    super_items: list[str] | None = None,
) -> Diagram:
    d = Diagram(title, 1200, 1000)
    d.node(f"Sistem LMS TechSpace — {title.split('Use Case ', 1)[-1]}", BOUNDARY, 230, 40, 900, 920)
    actor_id = actor(d, actor_label, 70, 430)

    cols = [280, 540, 800]
    row_gap = 140
    for i, item in enumerate(items):
        col = i % 3
        row = i // 3
        uc = usecase(d, item, cols[col], 80 + row * row_gap)
        d.edge(actor_id, uc, style=ASSOC)

    if super_items:
        group = d.node(
            "Khusus Super Admin",
            "rounded=0;whiteSpace=wrap;html=1;fillColor=none;strokeColor=#B91C1C;"
            "dashed=1;verticalAlign=top;spacingTop=8;fontStyle=1;fontSize=12;",
            280,
            720,
            710,
            150,
        )
        for i, item in enumerate(super_items):
            uc = d.node(
                item,
                "ellipse;whiteSpace=wrap;html=1;fillColor=#f8cecc;"
                "strokeColor=#b85450;fontSize=11;",
                320 + i * 300,
                770,
                260,
                58,
            )
            d.edge(group, uc, style="endArrow=none;html=1;strokeColor=#B91C1C;")

    d.node(note, NOTE, 280, 880, 700, 60)
    return d


def use_case_user() -> Diagram:
    return role_use_case(
        "01a Use Case User",
        "User (Siswa)",
        [
            "Login",
            "Daftar",
            "Reset Password",
            "Edit Profil",
            "Melihat Course",
            "Mencari Course / Materi",
            "Membuka Materi",
            "Mengerjakan Pre-Test",
            "Mengerjakan Post-Test",
            "Melihat Hasil Test",
            "Melihat Progress",
            "Bermain Simulasi 3D",
            "Circuit Designer",
            "Melihat Model AR",
            "Memberi Rating & Ulasan",
            "Logout",
        ],
        "User adalah siswa. Hanya course/materi yang dipublikasikan yang tampil.",
    )


def use_case_guru() -> Diagram:
    return role_use_case(
        "01b Use Case Guru",
        "Guru",
        [
            "Login",
            "Reset Password",
            "Edit Profil",
            "Melihat Dashboard",
            "Mengelola Course",
            "Mengelola Materi",
            "Mengelola Soal & Test",
            "Melihat Progress Siswa",
            "Export Nilai",
            "Mengatur Bobot Progress",
            "Mengelola Model AR",
            "Logout",
        ],
        "Guru memakai AdminShell. Branding dan manajemen pengguna bukan hak Guru.",
    )


def use_case_admin() -> Diagram:
    return role_use_case(
        "01c Use Case Admin",
        "Admin",
        [
            "Login",
            "Reset Password",
            "Edit Profil",
            "Melihat Dashboard",
            "Mengelola Course",
            "Mengelola Materi",
            "Mengelola Soal & Test",
            "Melihat Progress Siswa",
            "Export Nilai",
            "Mengatur Bobot Progress",
            "Mengelola Model AR",
            "Mengelola Branding",
            "Logout",
        ],
        "Admin = seluruh akses Guru + branding. Super Admin punya akses pengguna.",
        super_items=["Mengelola Pengguna", "Menghapus Pengguna"],
    )


def dfd_level0() -> Diagram:
    d = Diagram("02 DFD Level 0", 1500, 920)
    proses = d.node(
        "0<br><b>Sistem LMS TechSpace</b>",
        PROCESS,
        600,
        370,
        280,
        150,
    )

    siswa = d.node("Siswa", EXTERNAL, 70, 150, 180, 70)
    guru = d.node("Guru", EXTERNAL, 70, 390, 180, 70)
    admin = d.node("Admin / Super Admin", EXTERNAL, 70, 630, 180, 70)
    auth = d.node("Firebase Auth", EXTERNAL, 1180, 130, 200, 70)
    firestore = d.node("Cloud Firestore", EXTERNAL, 1180, 330, 200, 70)
    storage = d.node("Supabase Storage", EXTERNAL, 1180, 530, 200, 70)
    edge_fn = d.node("Supabase Edge Function\ndelete-user", EXTERNAL, 1180, 730, 200, 70)

    d.edge(
        siswa,
        proses,
        "login, buka course, jawab test,\nprogress, ulasan, game/AR",
    )
    d.edge(
        proses,
        siswa,
        "course, materi, soal, hasil,\nprogress, 3D/AR",
    )
    d.edge(guru, proses, "kelola course, materi, soal")
    d.edge(proses, guru, "rekap progress & file export")
    d.edge(admin, proses, "kelola pengguna, bobot,\nbranding, AR")
    d.edge(proses, admin, "laporan & konfigurasi")
    d.edge(proses, auth, "kredensial & sesi")
    d.edge(auth, proses, "token / status login")
    d.edge(proses, firestore, "baca/tulis data")
    d.edge(firestore, proses, "data course, test, progress")
    d.edge(proses, storage, "unggah/ambil aset")
    d.edge(storage, proses, "URL file & gambar")
    d.edge(proses, edge_fn, "perintah hapus pengguna")
    d.edge(edge_fn, auth, "hapus akun Auth")
    d.edge(edge_fn, firestore, "hapus profil & data")
    return d


def dfd_level1() -> Diagram:
    d = Diagram("03 DFD Level 1", 1800, 1320)

    siswa = d.node("Siswa", EXTERNAL, 40, 100, 190, 60)
    guru = d.node("Guru", EXTERNAL, 40, 330, 190, 60)
    admin = d.node("Admin / Super Admin", EXTERNAL, 40, 560, 190, 60)
    auth = d.node("Firebase Auth", EXTERNAL, 40, 790, 190, 60)
    storage = d.node("Supabase Storage", EXTERNAL, 40, 980, 190, 60)
    edge_fn = d.node("Supabase Edge Function", EXTERNAL, 40, 1160, 190, 60)

    p1 = d.node("1<br><b>Autentikasi & Profil</b>", PROCESS, 420, 90, 240, 90)
    p2 = d.node("2<br><b>Kelola Course & Materi</b>", PROCESS, 420, 230, 240, 90)
    p3 = d.node("3<br><b>Test & Penilaian</b>", PROCESS, 420, 370, 240, 90)
    p4 = d.node("4<br><b>Progress & Simulasi</b>", PROCESS, 420, 510, 240, 90)
    p5 = d.node("5<br><b>Rating & Ulasan</b>", PROCESS, 420, 650, 240, 90)
    p6 = d.node("6<br><b>Panel Admin & Pengguna</b>", PROCESS, 420, 790, 240, 90)
    p7 = d.node("7<br><b>AR & Circuit Designer</b>", PROCESS, 420, 930, 240, 90)

    d1 = d.node("D1 | users", STORE, 980, 100, 320, 48)
    d2 = d.node("D2 | courses", STORE, 980, 180, 320, 48)
    d3 = d.node("D3 | materials", STORE, 980, 260, 320, 48)
    d4 = d.node("D4 | tests & questions", STORE, 980, 360, 320, 48)
    d5 = d.node("D5 | testAttempts", STORE, 980, 440, 320, 48)
    d6 = d.node("D6 | courseProgress", STORE, 980, 540, 320, 48)
    d7 = d.node("D7 | gameResults", STORE, 980, 620, 320, 48)
    d8 = d.node("D8 | courseReviews", STORE, 980, 720, 320, 48)
    d9 = d.node("D9 | settings", STORE, 980, 800, 320, 48)
    d10 = d.node("D10 | arItems", STORE, 980, 900, 320, 48)
    d11 = d.node("D11 | deletedUsers", STORE, 980, 980, 320, 48)
    d12 = d.node("D12 | proyek circuit lokal", STORE, 980, 1060, 320, 48)

    d.edge(siswa, p1, "email / password")
    d.edge(p1, siswa, "sesi & profil")
    d.edge(p1, d1, "baca/tulis profil")
    d.edge(p1, auth, "verifikasi kredensial")
    d.edge(auth, p1, "token / status")

    d.edge(guru, p2, "course & materi")
    d.edge(guru, p3, "soal & test")
    d.edge(p2, d2, "tulis course")
    d.edge(p2, d3, "tulis materi")
    d.edge(p2, storage, "upload cover / PDF")
    d.edge(p2, siswa, "course & materi published")

    d.edge(siswa, p3, "jawaban test")
    d.edge(p3, d4, "baca soal & kunci")
    d.edge(p3, d5, "tulis attempt & nilai")
    d.edge(p3, d6, "update nilai pre/post")
    d.edge(p3, siswa, "hasil & pembahasan")

    d.edge(siswa, p4, "aktivitas materi & game")
    d.edge(p4, d6, "baca/tulis progress")
    d.edge(p4, d7, "tulis hasil game")
    d.edge(p4, siswa, "progress & rekomendasi")

    d.edge(siswa, p5, "rating & komentar")
    d.edge(p5, d8, "baca/tulis ulasan")
    d.edge(p5, siswa, "daftar ulasan")

    d.edge(admin, p6, "user, bobot, branding")
    d.edge(guru, p6, "filter export nilai")
    d.edge(p6, d1, "kelola pengguna")
    d.edge(p6, d9, "bobot & branding")
    d.edge(p6, d11, "tombstone hapus")
    d.edge(p6, edge_fn, "hapus permanen")
    d.edge(edge_fn, auth, "hapus akun Auth")
    d.edge(edge_fn, d1, "hapus profil")
    d.edge(edge_fn, d11, "tulis tombstone")
    d.edge(p6, guru, "file Excel / PDF")

    d.edge(siswa, p7, "buka AR / circuit")
    d.edge(p7, d10, "baca model AR")
    d.edge(p7, d12, "baca/tulis proyek")
    d.edge(p7, storage, "ambil model & marker")
    d.edge(p7, siswa, "3D / editor rangkaian")

    d.node(
        "Catatan: panah baca/tulis ke data store bersifat konseptual.\n"
        "Firestore adalah NoSQL, sehingga relasi tidak memakai foreign key fisik.",
        NOTE,
        420,
        1080,
        430,
        80,
    )
    return d


def erd() -> Diagram:
    d = Diagram("04 ERD", 1800, 1320)

    users = entity(
        d,
        "users",
        [
            "PK  uid",
            "    name",
            "    email (unique)",
            "    role: student|teacher|admin|superadmin",
            "    photoUrl",
            "    isActive",
            "    createdAt",
            "    lastLogin",
        ],
        40,
        40,
    )
    courses = entity(
        d,
        "courses",
        [
            "PK  courseId",
            "    title",
            "    description",
            "    thumbnailUrl",
            "    level",
            "    duration (menit)",
            "    order",
            "    objectives[]",
            "    hasGame",
            "    missionIds[]",
            "    weights",
            "    isPublished",
        ],
        480,
        40,
    )
    materials = entity(
        d,
        "materials",
        [
            "PK  materialId",
            "FK  courseId",
            "    title",
            "    content",
            "    type: text|video|pdf",
            "    mediaUrl",
            "    order",
            "    description",
            "    isPublished",
        ],
        920,
        40,
    )
    tests = entity(
        d,
        "tests",
        [
            "PK  testId",
            "FK  courseId",
            "    type: pre|post",
            "    title",
            "    questionCount",
            "    durationMinutes",
            "    isActive",
        ],
        1360,
        40,
    )
    questions = entity(
        d,
        "questions",
        [
            "PK  questionId",
            "FK  testId",
            "FK  courseId",
            "    text",
            "    options[]",
            "    points",
            "    order",
        ],
        40,
        330,
    )
    question_keys = entity(
        d,
        "questionKeys",
        [
            "PK/FK questionId",
            "    correctIndex",
            "    explanation",
        ],
        480,
        330,
    )
    attempts = entity(
        d,
        "testAttempts",
        [
            "PK  attemptId (userId_testId)",
            "FK  userId",
            "FK  courseId",
            "FK  testId",
            "    type, status",
            "    questionIds[]",
            "    answers{}",
            "    score, correctCount, wrongCount",
            "    startedAt, submittedAt, completedAt",
        ],
        920,
        330,
    )
    progress = entity(
        d,
        "courseProgress",
        [
            "PK  progressId (userId_courseId)",
            "FK  userId",
            "FK  courseId",
            "    completedMaterialIds[]",
            "    materialProgress",
            "    preTestCompleted, preTestScore",
            "    postTestCompleted, postTestScore",
            "    gameCompleted, gameScore",
            "    progressPercentage",
            "    startedAt, completedAt",
        ],
        1360,
        330,
    )
    game_results = entity(
        d,
        "gameResults",
        [
            "PK  resultId",
            "FK  userId",
            "FK  courseId",
            "    missionId",
            "    score, durationSec, errors",
            "    status",
            "    playedAt, createdAt",
            "    solution",
        ],
        40,
        600,
    )
    reviews = entity(
        d,
        "courseReviews",
        [
            "PK  reviewId (userId_courseId)",
            "FK  courseId",
            "FK  userId",
            "    userName, userPhotoUrl",
            "    rating (1..5)",
            "    comment",
            "    createdAt, updatedAt",
        ],
        480,
        600,
    )
    settings = entity(
        d,
        "settings",
        [
            "PK  docId",
            "    appName",
            "    logoUrl",
            "    progressWeights:",
            "      preTest, materials, game, postTest",
        ],
        920,
        600,
    )
    ar_items = entity(
        d,
        "arItems",
        [
            "PK  itemId",
            "    title, description",
            "    markerUrl, modelUrl",
            "    markerImageUrl",
            "    credit",
            "    scale, offsetY",
            "    rotationX/Y/Z",
            "    animate, order",
            "    isPublished",
        ],
        1360,
        600,
    )
    deleted = entity(
        d,
        "deletedUsers",
        [
            "PK  uid",
            "    name, email, role",
            "    deletedBy",
            "    deletedAt",
        ],
        40,
        880,
    )

    d.edge(users, progress, "1 : N", ER)
    d.edge(users, attempts, "1 : N", ER)
    d.edge(users, game_results, "1 : N", ER)
    d.edge(users, reviews, "1 : N", ER)
    d.edge(users, deleted, "1 : 0..1", ER)
    d.edge(courses, materials, "1 : N", ER)
    d.edge(courses, tests, "1 : N", ER)
    d.edge(courses, progress, "1 : N", ER)
    d.edge(courses, game_results, "1 : N", ER)
    d.edge(courses, reviews, "1 : N", ER)
    d.edge(tests, questions, "1 : N", ER)
    d.edge(questions, question_keys, "1 : 1", ER)
    d.edge(tests, attempts, "1 : N", ER)

    d.node(
        "Catatan: Firestore adalah NoSQL. Relasi di atas adalah model konseptual;\n"
        "ID komposit dipakai untuk progress, attempt, dan review.",
        NOTE,
        480,
        900,
        420,
        70,
    )
    return d


def flowchart_siswa() -> Diagram:
    d = Diagram("05a Flowchart Siswa", 1500, 1400)

    start = d.node("Mulai", START, 650, 30, 160, 48)
    splash = d.node("Splash / cek sesi", FLOW, 650, 110, 160, 50)
    login = d.node("Login", FLOW, 650, 190, 160, 50)
    auth_q = d.node("Kredensial valid?", DECISION, 630, 280, 200, 90)
    error = d.node("Tampilkan pesan error", FLOW, 380, 290, 180, 55)
    role_q = d.node("Role = Siswa?", DECISION, 630, 410, 200, 90)
    other = d.node("Panel staf / role lain", FLOW, 360, 420, 180, 55)
    other_end = d.node("Selesai", START, 370, 510, 160, 48)

    main = d.node(
        "MainShell Siswa\nBeranda · Kursus · Progress · LAB · Profil",
        SUBPROCESS,
        600,
        540,
        280,
        80,
    )
    menu_q = d.node("Pilih menu?", DECISION, 620, 660, 220, 100)

    course = d.node("Beranda / Kursus", FLOW, 300, 800, 200, 55)
    detail = d.node("Detail course", FLOW, 300, 890, 200, 55)
    learn = d.node(
        "Materi / Pre-Test / Post-Test /\nGame 3D / AR / Circuit Designer",
        FLOW,
        300,
        980,
        240,
        75,
    )
    progress_tab = d.node("Tab Progress", FLOW, 800, 800, 200, 55)
    lab = d.node("LAB: AR / Circuit Designer", FLOW, 800, 890, 220, 55)
    profile = d.node("Profil / Edit Profil", FLOW, 800, 980, 200, 55)

    update = d.node("Progress & riwayat diperbarui", SUBPROCESS, 600, 1110, 240, 55)
    logout_q = d.node("Logout?", DECISION, 620, 1200, 220, 90)
    landing = d.node("Landing page", FLOW, 930, 1210, 180, 50)
    end = d.node("Selesai", START, 940, 1300, 160, 48)

    d.edge(start, splash)
    d.edge(splash, login)
    d.edge(login, auth_q)
    d.edge(auth_q, error, "Tidak")
    d.edge(error, login, "coba lagi")
    d.edge(auth_q, role_q, "Ya")
    d.edge(role_q, other, "Tidak")
    d.edge(other, other_end)
    d.edge(role_q, main, "Ya")

    d.edge(main, menu_q)
    d.edge(menu_q, course, "Beranda / Kursus")
    d.edge(course, detail)
    d.edge(detail, learn)
    d.edge(learn, update)
    d.edge(menu_q, progress_tab, "Progress")
    d.edge(progress_tab, update)
    d.edge(menu_q, lab, "LAB")
    d.edge(lab, update)
    d.edge(menu_q, profile, "Profil")
    d.edge(profile, logout_q, "Logout")
    d.edge(menu_q, logout_q, "Logout")
    d.edge(update, menu_q, "kembali")
    d.edge(logout_q, landing, "Ya")
    d.edge(logout_q, main, "Tidak")
    d.edge(landing, end)
    return d


def flowchart_guru() -> Diagram:
    d = Diagram("05b Flowchart Guru", 1500, 1450)

    start = d.node("Mulai", START, 650, 30, 160, 48)
    splash = d.node("Splash / cek sesi", FLOW, 650, 110, 160, 50)
    login = d.node("Login", FLOW, 650, 190, 160, 50)
    auth_q = d.node("Kredensial valid?", DECISION, 630, 280, 200, 90)
    error = d.node("Tampilkan pesan error", FLOW, 380, 290, 180, 55)
    role_q = d.node("Role staf?", DECISION, 630, 410, 200, 90)
    other = d.node("Aplikasi siswa", FLOW, 360, 420, 180, 55)
    other_end = d.node("Selesai", START, 370, 510, 160, 48)

    shell = d.node(
        "AdminShell Guru\nDashboard · Course · Soal · Siswa · Progress",
        SUBPROCESS,
        600,
        540,
        300,
        80,
    )
    dashboard = d.node("Dashboard guru", FLOW, 640, 650, 220, 55)
    menu_q = d.node("Pilih menu?", DECISION, 620, 750, 220, 100)

    course = d.node("Kelola Course", FLOW, 250, 900, 200, 55)
    material = d.node("Kelola Materi", FLOW, 250, 990, 200, 55)
    test = d.node("Kelola Soal & Test", FLOW, 250, 1080, 200, 55)
    publish = d.node("Simpan / Publish", FLOW, 250, 1170, 200, 55)

    students = d.node("Lihat Siswa", FLOW, 550, 900, 200, 55)
    progress = d.node("Lihat Progress Siswa", FLOW, 550, 990, 200, 55)
    export = d.node("Export Nilai\nExcel / PDF", FLOW, 550, 1080, 200, 70)

    settings = d.node("Kelola AR /\nAtur Bobot", FLOW, 850, 900, 200, 70)
    save_settings = d.node("Simpan pengaturan", FLOW, 850, 990, 200, 55)

    logout_q = d.node("Logout?", DECISION, 620, 1260, 220, 90)
    landing = d.node("Landing page", FLOW, 930, 1270, 180, 50)
    end = d.node("Selesai", START, 940, 1360, 160, 48)

    d.edge(start, splash)
    d.edge(splash, login)
    d.edge(login, auth_q)
    d.edge(auth_q, error, "Tidak")
    d.edge(error, login, "coba lagi")
    d.edge(auth_q, role_q, "Ya")
    d.edge(role_q, other, "Tidak")
    d.edge(other, other_end)
    d.edge(role_q, shell, "Ya (Guru/Admin)")

    d.edge(shell, dashboard)
    d.edge(dashboard, menu_q)
    d.edge(menu_q, course, "Course")
    d.edge(course, material)
    d.edge(material, test)
    d.edge(test, publish)
    d.edge(publish, dashboard, "kembali")

    d.edge(menu_q, students, "Siswa / Progress")
    d.edge(students, progress)
    d.edge(progress, export)
    d.edge(export, dashboard, "kembali")

    d.edge(menu_q, settings, "AR / Bobot")
    d.edge(settings, save_settings)
    d.edge(save_settings, dashboard, "kembali")

    d.edge(menu_q, logout_q, "Logout")
    d.edge(logout_q, landing, "Ya")
    d.edge(logout_q, dashboard, "Tidak")
    d.edge(landing, end)
    return d


def flowchart_admin() -> Diagram:
    d = Diagram("05c Flowchart Admin", 1600, 1550)

    start = d.node("Mulai", START, 700, 30, 160, 48)
    splash = d.node("Splash / cek sesi", FLOW, 700, 110, 160, 50)
    login = d.node("Login", FLOW, 700, 190, 160, 50)
    auth_q = d.node("Kredensial valid?", DECISION, 680, 280, 200, 90)
    error = d.node("Tampilkan pesan error", FLOW, 420, 290, 180, 55)
    role_q = d.node("Role Admin /\nSuper Admin?", DECISION, 680, 410, 220, 100)
    other = d.node("Panel Guru / Siswa", FLOW, 400, 420, 180, 55)
    other_end = d.node("Selesai", START, 410, 510, 160, 48)

    shell = d.node(
        "AdminShell Admin\nDashboard · Course · Soal · Siswa · Progress · Pengguna",
        SUBPROCESS,
        650,
        550,
        340,
        85,
    )
    dashboard = d.node("Dashboard admin", FLOW, 690, 670, 220, 55)
    menu_q = d.node("Pilih menu?", DECISION, 670, 770, 240, 110)

    course = d.node("Kelola Course", FLOW, 230, 930, 190, 55)
    material = d.node("Kelola Materi", FLOW, 230, 1020, 190, 55)
    test = d.node("Kelola Soal & Test", FLOW, 230, 1110, 190, 55)
    publish = d.node("Simpan / Publish", FLOW, 230, 1200, 190, 55)

    students = d.node("Lihat Siswa", FLOW, 480, 930, 190, 55)
    progress = d.node("Lihat Progress", FLOW, 480, 1020, 190, 55)
    export = d.node("Export Nilai", FLOW, 480, 1110, 190, 55)

    settings = d.node("Bobot / AR / Branding", FLOW, 730, 930, 220, 55)
    save_settings = d.node("Simpan pengaturan", FLOW, 730, 1020, 220, 55)

    users = d.node("Kelola Pengguna", FLOW, 1030, 930, 200, 55)
    super_q = d.node("Super Admin?", DECISION, 1020, 1020, 220, 90)
    denied = d.node("Kembali ke dashboard", FLOW, 700, 1130, 220, 55)
    add_user = d.node("Tambah / Edit user", FLOW, 930, 1130, 200, 55)
    delete_user = d.node("Hapus user", FLOW, 1220, 1130, 180, 55)
    user_form = d.node("Simpan user", FLOW, 900, 1220, 200, 55)
    confirm = d.node("Konfirmasi hapus", FLOW, 1220, 1220, 180, 55)
    edge_fn = d.node("Edge Function: hapus Auth + data", SUBPROCESS, 1160, 1310, 280, 70)

    logout_q = d.node("Logout?", DECISION, 690, 1330, 220, 90)
    landing = d.node("Landing page", FLOW, 980, 1340, 180, 50)
    end = d.node("Selesai", START, 1010, 1430, 160, 48)

    d.edge(start, splash)
    d.edge(splash, login)
    d.edge(login, auth_q)
    d.edge(auth_q, error, "Tidak")
    d.edge(error, login, "coba lagi")
    d.edge(auth_q, role_q, "Ya")
    d.edge(role_q, other, "Tidak")
    d.edge(other, other_end)
    d.edge(role_q, shell, "Ya")

    d.edge(shell, dashboard)
    d.edge(dashboard, menu_q)
    d.edge(menu_q, course, "Course")
    d.edge(course, material)
    d.edge(material, test)
    d.edge(test, publish)
    d.edge(publish, dashboard, "kembali")

    d.edge(menu_q, students, "Siswa / Progress")
    d.edge(students, progress)
    d.edge(progress, export)
    d.edge(export, dashboard, "kembali")

    d.edge(menu_q, settings, "Bobot / AR / Branding")
    d.edge(settings, save_settings)
    d.edge(save_settings, dashboard, "kembali")

    d.edge(menu_q, users, "Pengguna")
    d.edge(users, super_q)
    d.edge(super_q, denied, "Tidak")
    d.edge(denied, dashboard, "kembali")
    d.edge(super_q, add_user, "Ya — tambah/edit")
    d.edge(add_user, user_form)
    d.edge(user_form, dashboard, "kembali")
    d.edge(super_q, delete_user, "Ya — hapus")
    d.edge(delete_user, confirm)
    d.edge(confirm, edge_fn)
    d.edge(edge_fn, dashboard, "kembali")

    d.edge(menu_q, logout_q, "Logout")
    d.edge(logout_q, landing, "Ya")
    d.edge(logout_q, dashboard, "Tidak")
    d.node(
        "Branding hanya untuk Admin. Manajemen pengguna hanya untuk Super Admin.",
        NOTE,
        120,
        1400,
        560,
        55,
    )
    d.edge(landing, end)
    return d


def main() -> None:
    diagrams = {
        "01-use-case-user.drawio": use_case_user(),
        "01-use-case-guru.drawio": use_case_guru(),
        "01-use-case-admin.drawio": use_case_admin(),
        "02-dfd-level-0.drawio": dfd_level0(),
        "03-dfd-level-1.drawio": dfd_level1(),
        "04-erd.drawio": erd(),
        "05-flowchart-siswa.drawio": flowchart_siswa(),
        "05-flowchart-guru.drawio": flowchart_guru(),
        "05-flowchart-admin.drawio": flowchart_admin(),
    }
    for filename, diagram in diagrams.items():
        (OUT / filename).write_text(mxfile([diagram]), encoding="utf-8")
    (OUT / "techspace-all-diagrams.drawio").write_text(
        mxfile(list(diagrams.values())), encoding="utf-8"
    )
    print("Generated:", ", ".join(diagrams))


if __name__ == "__main__":
    main()
