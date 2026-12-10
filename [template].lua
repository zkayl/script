--[[
    UI TEMPLATE - desain milik Kayl

    Gaya   : dark minimal, monokrom (abu gelap + putih) dengan satu warna aksen hijau.
    Bahasa : teks UI bahasa Inggris, status pendek tanpa prefix.
    Posisi : pojok kanan atas, bisa digeser lewat header, melayang di atas UI game
             (dipasang di gethui()/CoreGui dengan DisplayOrder tinggi).

    File ini hanya token/referensi desain. Tiap bagian diberi komentar di atasnya.
    Ganti nilai di Design.meta untuk judul, versi, dan nama GUI script baru.
]]

local Design = {}

-- =====================================================================
-- 0. META (ganti per script)
-- =====================================================================
Design.meta = {
    -- Judul besar di intro dan di notifikasi.
    title = "TITLE",

    -- Teks kecil di bawah judul intro. Biasanya versi script.
    version = "v1.0.0",

    -- Pembuat.
    author = "Kayl",

    -- Name ScreenGui. Dipakai juga untuk mengecualikan GUI sendiri saat memindai GUI game.
    guiName = "TemplateGui",
}

-- =====================================================================
-- 1. PALET WARNA
--    Nilai RGB + hex di komentar.
-- =====================================================================
Design.palette = {
    -- #0E0E10 | latar utama window DAN latar label "nimpa outline".
    -- Label field harus sama persis dengan warna ini supaya outline terlihat terpotong.
    bg = Color3.fromRGB(14, 14, 16),

    -- #161619 | latar kotak status (sedikit lebih terang dari bg).
    panel = Color3.fromRGB(22, 22, 25),

    -- #1C1C20 | latar tombol solid (cadangan; field memakai latar transparan).
    btn = Color3.fromRGB(28, 28, 32),

    -- #26262B | hover tombol solid (cadangan).
    btnHover = Color3.fromRGB(38, 38, 43),

    -- #2C2C32 | latar "pill": tombol +/- dan pill di dalam field.
    pill = Color3.fromRGB(44, 44, 50),

    -- #3C3C44 | hover pill.
    pillHover = Color3.fromRGB(60, 60, 68),

    -- #323239 | warna outline (UIStroke) semua kotak.
    stroke = Color3.fromRGB(50, 50, 57),

    -- #64646E | outline saat di-hover.
    strokeHover = Color3.fromRGB(100, 100, 110),

    -- #ECECF0 | teks utama: status, nilai, judul intro, hover tombol header.
    text = Color3.fromRGB(236, 236, 240),

    -- #8C8C96 | teks redup: versi, label field, tombol header, titik status idle,
    --           tombol yang sudah di batas, teks OFF.
    muted = Color3.fromRGB(140, 140, 150),

    -- #F0F0F4 | latar tombol utama (idle).
    white = Color3.fromRGB(240, 240, 244),

    -- #FFFFFF | hover tombol utama (idle).
    whiteHover = Color3.fromRGB(255, 255, 255),

    -- #101012 | teks di atas tombol putih.
    dark = Color3.fromRGB(16, 16, 18),

    -- #404046 | latar tombol utama saat aktif/berjalan (STOP).
    stop = Color3.fromRGB(64, 64, 70),

    -- #505058 | hover tombol utama saat aktif.
    stopHover = Color3.fromRGB(80, 80, 88),

    -- #4ADE80 | satu-satunya aksen: titik status aktif, teks "sudah dipilih", hitungan.
    ok = Color3.fromRGB(74, 222, 128),

    -- #000000 | outline teks intro.
    introOutline = Color3.fromRGB(0, 0, 0),
}

-- =====================================================================
-- 2. TIPOGRAFI
--    Keluarga Gotham, ukuran kecil (10-12) kecuali intro.
-- =====================================================================
Design.typography = {
    -- Teks isi biasa: teks status.
    body = {font = Enum.Font.Gotham, size = 10},

    -- Teks label/redup: versi, label field.
    label = {font = Enum.Font.GothamMedium, size = 10},

    -- Teks tombol/pill: tombol utama (11), nilai (11), pill (10), ikon header dan +/- (12).
    button = {font = Enum.Font.GothamBold, sizes = {primary = 11, value = 11, pill = 10, icon = 12}},

    -- Intro tengah layar: judul 28 dan teks kecil 20, keduanya GothamBold + outline hitam 2px.
    intro = {font = Enum.Font.GothamBold, titleSize = 28, subSize = 20},
}

-- =====================================================================
-- 3. PENAMAAN
-- =====================================================================
Design.naming = {
    -- Variabel lokal memakai camelCase.
    locals = "camelCase (root, header, statusBox, mainBtn, valueLbl)",

    -- Konstanta/pengaturan di bagian atas file memakai UPPER_SNAKE_CASE.
    constants = "UPPER_SNAKE (MAX_ROUNDS, WAIT_TIME, COOLDOWN)",

    -- Akhiran nama menunjukkan jenis elemen.
    suffixes = {
        Btn    = "TextButton (mainBtn, minBtn, closeBtn, plusBtn, minusBtn)",
        Box    = "wadah/kotak ber-outline (statusBox, fieldBox)",
        Val    = "pill/teks nilai di dalam kotak (countVal, modeVal)",
        Lbl    = "TextLabel judul (statusLabel, fieldLbl)",
        Stroke = "UIStroke milik elemen (fieldStroke)",
        Dot    = "indikator bulat (statusDot)",
    },

    -- Helper pembangun UI: kata kerja pendek.
    helpers = {"mk", "corner", "stroke", "pad", "hover", "field", "headBtn", "stepBtn", "tw"},

    -- Fungsi pembaruan tampilan: awalan paint/refresh/set.
    painters = {"paintMain", "paintToggle", "refreshCount", "setStatus", "setRunning"},

    -- Format versi: "vMAJOR.MINOR.PATCH" (tampil di header UI dan intro).
    versionFormat = "v1.0.0",
}

-- =====================================================================
-- 4. JENIS UI (class Instance yang dipakai)
-- =====================================================================
Design.instances = {
    -- Wadah root layar. ResetOnSpawn = false, DisplayOrder = 999.
    -- Parent: gethui() -> CoreGui -> PlayerGui (urutan fallback).
    "ScreenGui",

    -- Window utama. Dipilih supaya bisa fade-in lewat GroupTransparency.
    "CanvasGroup",

    -- Wadah biasa: header, kotak status, titik status, body, holder field, wadah intro.
    "Frame",

    -- Semua teks: versi, status, label field, nilai, pill, judul intro.
    "TextLabel",

    -- Semua yang bisa diklik: tombol utama, -/x header, +/-, kotak field yang berupa tombol.
    "TextButton",

    -- Sudut membulat (radius di bagian 5).
    "UICorner",

    -- Outline 1px (Border mode); pada teks intro: 2px mode Contextual, warna hitam.
    "UIStroke",

    -- Padding: root (8 semua sisi), label field (5 kiri/kanan).
    "UIPadding",

    -- Susunan vertikal: root dan body, jarak antar baris 6px, urut LayoutOrder.
    "UIListLayout",

    -- Bukan instance, tapi dipakai untuk semua animasi: TweenService.
    -- Tidak memakai ImageLabel, ScrollingFrame, UIGradient, atau ikon gambar.
}

-- =====================================================================
-- 5. UKURAN & TATA LETAK
-- =====================================================================
Design.layout = {
    -- Window: lebar 132px, tinggi otomatis (AutomaticSize.Y).
    -- Anchor kanan-atas, jarak 16px dari tepi kanan dan atas.
    root = {width = 132, padding = 8, gap = 6, radius = 10, anchor = Vector2.new(1, 0), offset = {x = -16, y = 16}},

    -- Baris dari atas ke bawah, tinggi dalam px.
    rows = {
        header = 16,    -- versi (kiri) + tombol "-" dan "x" (kanan, masing-masing 16x16)
        status = 24,    -- kotak status, radius 6, titik 6x6 di x=8, teks mulai x=20
        primary = 28,   -- tombol utama, radius 6
        field = 34 + 7, -- field: kotak 34 + setengah tinggi label (7)
    },

    -- Radius sudut (px).
    radius = {root = 10, box = 6, pill = 5, dot = 3},

    -- Elemen kecil di dalam field.
    parts = {
        stepButton = Vector2.new(20, 20),  -- tombol +/-; kiri offset 6, kanan offset -6
        valueLabel = Vector2.new(36, 20),  -- angka di tengah
        pill = {widthInset = -12, height = 20}, -- pill selebar kotak dikurangi 12px
        contentYOffset = 3,                -- isi field diturunkan 3px agar tidak mepet label
    },

    -- Digeser dengan menahan header. Tombol "-" menyembunyikan body.
    interaction = {drag = "header", minimize = "body.Visible"},
}

-- =====================================================================
-- 6. KOMPONEN
-- =====================================================================
Design.components = {
    -- Window utama: latar bg, outline stroke 1px, radius 10, padding 8.
    window = "CanvasGroup + UICorner(10) + UIStroke + UIPadding(8) + UIListLayout(6)",

    -- Header: versi muted di kiri; "-" dan "x" muted, berubah text saat di-hover.
    header = "Frame transparan 16px; TextLabel versi + dua TextButton transparan",

    -- Kotak status: latar panel, outline stroke, titik 6px (muted idle -> ok saat aktif).
    statusBox = "Frame(panel) + UICorner(6) + UIStroke; teks Gotham 10, terpotong '...' di ujung",

    -- Tombol utama. Idle: latar white, teks dark, hover whiteHover.
    --               Aktif: latar stop, teks text, hover stopHover. Tanpa outline.
    primaryButton = "TextButton 28px, GothamBold 11, UICorner(6)",

    -- "Fieldset": outline kotak yang terpotong oleh judulnya di tengah atas.
    --   - Kotak: transparan, outline stroke, radius 6, mulai 7px dari atas holder.
    --   - Label: ditaruh di tengah atas, latar = bg (menutup outline), ZIndex 3,
    --            padding kiri/kanan 5, teks muted GothamMedium 10.
    --   - Isi: di bawah label, tinggi tengah +3px.
    field = "holder Frame + box (Frame/TextButton transparan) + TextLabel judul menimpa outline",

    -- Field stepper: [ - ]  nilai  [ + ]. Tombol redup (muted) saat sudah di batas.
    stepperField = "stepBtn pill kiri/kanan + nilai tengah GothamBold 11",

    -- Field aksi: kotak seluruhnya tombol; pill selebar kotak.
    --   Belum dipilih = teks text, sudah dipilih = teks ok (hijau).
    --   Hover: outline jadi strokeHover dan pill jadi pillHover.
    actionField = "TextButton transparan + TextLabel pill",

    -- Field toggle: bentuk sama dengan field aksi.
    --   OFF = muted; nilai/hitungan = ok (hijau); '--' = data tidak ditemukan.
    --   Outline TIDAK berubah warna saat ON, hanya hover seperti field lain.
    toggleField = "TextButton transparan + pill 'OFF' / nilai / '--'",
}

-- =====================================================================
-- 7. ANIMASI
-- =====================================================================
Design.animation = {
    -- Intro: tanpa latar, teks di tengah layar (anchor 0.5, 0.4).
    --   1. Judul muncul huruf per huruf (MaxVisibleGraphemes), 0.07 detik/huruf.
    --   2. Teks kecil (versi) fade-in 0.4 detik sambil naik 4px, gaya sama dengan judul.
    --   3. Tahan 1.1 detik.
    --   4. Semua fade-out 0.3 detik (teks dan outline).
    intro = "typewriter + fade, outline hitam 2px, tanpa background",

    -- Window muncul setelah intro: GroupTransparency 1 -> 0 dalam 0.4 detik,
    -- gerak naik dari y=32 ke y=16, easing Back, Out.
    reveal = "TweenInfo(0.4, Back, Out)",

    -- Default semua tween helper tw(): Quad, Out.
    defaultEasing = "TweenInfo(t, Quad, Out)",

    -- Notifikasi bawaan Roblox saat script dimuat (isi dari Design.meta).
    notification = 'StarterGui:SetCore("SendNotification", {Title = meta.title, Text = "by " .. meta.author, Duration = 4})',
}

-- =====================================================================
-- 8. TEKS STATUS
-- =====================================================================
Design.statusText = {
    -- Aturan: pendek, tanpa prefix, satu-dua kata. Contoh keadaan standar.
    rules = {"Idle", "Working", "Done", "Error: <pesan>"},

    -- Bila ada hitungan, tambahkan di belakang dalam kurung siku: "Working [0/3]".
    counterFormat = "Text [current/total]",
}

return Design