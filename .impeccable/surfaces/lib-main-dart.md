---
version: 1
slug: "lib-main-dart"
primary_target: "lib/main.dart"
related_targets: ["lib/app.dart"]
---

# Surface: Ruang Mode Android app (all screens, customer + admin)

Scope: whole app shell and every screen. Visitor mode: Operate. Build path: code-led.
Audience: examiners in a live tugas-akhir demo; roles pelanggan and admin carry equal weight.
Constraints: Material 3 navigation and native controls; Indonesian copy; no fabricated ratings or reviews.

## Direction contract

THESIS: The shop's paperwork is the interface. Every money moment (cart, checkout, order) is a ruled nota with a serial number and a LUNAS stamp; refuses the pink-gradient card stack and the generic white-minimal fashion template.

OWN-WORLD: White sheet on cool paper-gray ground. Ballpoint blue ink (#2337A0 family) is primary: app bars text, primary buttons, selection. Nota red (#C9452F family) is the printed-form colour: hairline column rules on nota panels, serial numbers, sale prices, the LUNAS stamp. NCR yellow copy (#FFF4BF family) tints receipt/summary sheets. Archivo for everything; condensed caps (Archivo width ~75) for form labels and column heads; tabular figures, money always right-aligned. Lists are ruled rows, not cards. Product imagery 4:5, the only colour on browse screens.

STORY: The examiner sees a store that browses like a fashion shop and settles like a real Indonesian toko: what you buy is written on a nota, and paid orders are stamped LUNAS. Admin reads orders like a ledger.

FIRST VIEWPORT (Beranda): top app bar with the Ruang Mode wordmark (ink blue, condensed caps) and search; a full-width 4:5-ish lead image of the newest featured product with its name and price set on a white strip below; category row as text tabs with counts; product grid 2-col 4:5. Bottom NavigationBar: Beranda, Katalog, Keranjang (badge), Pesanan, Akun.

SIGNATURE: NotaSheet widget: condensed caps column heads BANYAK / BARANG / JUMLAH under a red rule, ruled item rows, double-ruled TOTAL, red serial "No." top right; a rotated LUNAS (or BATAL) stamp in outline ink that stamps down (scale 1.25 to 1, 220ms, ease-out) when an order becomes paid; instant under reduced motion.

RAISES: Folio (botanical folio): every product image one fixed 4:5 ratio on one baseline. Catalog wall: browse-screen chrome stays ink-only; photos carry colour. Console: destructive actions outline-only and isolated at the bottom, never beside a primary. J-card: every running figure right-aligned tabular. Split-flap: order status restyles its ledger row in place.

FORM: candidate 7 of 7 (buku nota toko), seed:a1d510f8578b2cfe

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
