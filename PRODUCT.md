# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users
- Primary audience for this build: lecturers/examiners evaluating a final project (tugas akhir) in a live demo. Both roles are demoed end to end, so customer and admin flows carry equal weight.
- In-app roles: **pelanggan** (shopper browsing and buying fashion) and **admin** (store operator managing orders, products, categories, customers, reports).

## Product Purpose
Ruang Mode is the Android companion of the Ruang Mode Laravel web store (folder `../Ruang-Mode`). It shares the same database through a REST API (Sanctum token), so an order placed on the phone appears in the admin panel immediately and vice versa. Success: every flow can be demoed without dead ends, confusing states, or data inconsistencies.

## Operating Context
- Backend: Laravel REST API, online at `http://licansta.store`, or local `php artisan serve --port=8100` (emulator default `http://10.0.2.2:8100`). Server address is changeable in-app.
- Demo accounts (password `password`): admin `admin@fashionstore.id`, customers `rina@email.com`, `ahmad@email.com`, `siti@email.com`.
- Indonesian-language UI, Rupiah currency, flat shipping Rp15.000.

## Capabilities and Constraints
- Customer: browse home and catalog without login, search/filter, product detail with size/colour variants, cart stored on device, checkout (Transfer Bank / E-Wallet / COD with simulated payment reference), order history with status timeline, profile and password.
- Admin: dashboard, orders (filter, status, payment, manual order), product CRUD with image upload, category CRUD, customer CRUD, sales report with Excel export.
- Flutter + provider; packages: http, shared_preferences, cached_network_image, image_picker, share_plus, intl.

## Brand Commitments
- Name "Ruang Mode" stays. The previous pink→purple gradient identity is explicitly NOT binding (user: free to replace entirely).

## Evidence on Hand
- Product imagery comes from the store database (seeded images/URLs). No testimonials, ratings, or reviews exist; none may be fabricated.

## Product Principles
1. Every flow must finish cleanly in a live demo: no dead ends, no silent failures, no stale data.
2. Data integrity over convenience: stock, prices, and totals must agree with the server.
3. The phone is a calm tool: product imagery carries the fashion; the interface stays out of its way.
4. Indonesian copy that is plain and specific.
