SET search_path TO travel14, public;

-- A01. Спрос по странам за 2025 год по датам выездов.
SELECT c.name AS country,count(*) AS bookings,sum(b.seat_count) AS travelers,
       sum(b.total_kzt) AS sales_kzt
FROM bookings b JOIN tours t ON t.id=b.tour_id JOIN destinations d ON d.id=t.destination_id
JOIN countries c ON c.id=d.country_id
WHERE b.status='confirmed' AND t.starts_on >= DATE '2025-01-01' AND t.starts_on < DATE '2026-01-01'
GROUP BY c.id HAVING count(*) >= 5 ORDER BY travelers DESC,country;

-- A02. Популярные направления за 2025 год.
SELECT c.name AS country,d.city,count(*) AS bookings,sum(b.seat_count) AS travelers,
       round(avg(b.total_kzt),2) AS average_kzt
FROM bookings b JOIN tours t ON t.id=b.tour_id JOIN destinations d ON d.id=t.destination_id
JOIN countries c ON c.id=d.country_id
WHERE b.status='confirmed' AND t.starts_on >= DATE '2025-01-01' AND t.starts_on < DATE '2026-01-01'
GROUP BY c.id,d.id HAVING count(*) >= 4 ORDER BY travelers DESC,country,d.city;

-- A03. Рентабельность пакетов по подтверждённым заявкам на выезды 2025 года.
-- Выручка после скидок, прямые издержки из бронирования; страховая премия отдельно.
SELECT p.name,count(*) AS bookings,sum(b.total_kzt) AS sales_kzt,
       sum(b.gross_profit_kzt) AS gross_profit,
       round(100*sum(b.gross_profit_kzt)/nullif(sum(b.total_kzt),0),2) AS margin_pct
FROM booking_finance b JOIN tours t ON t.id=b.tour_id JOIN tour_packages p ON p.id=t.package_id
WHERE b.status='confirmed' AND t.starts_on >= DATE '2025-01-01' AND t.starts_on < DATE '2026-01-01'
GROUP BY p.id HAVING count(*) >= 3 ORDER BY gross_profit DESC,p.name;

-- A04. Сезонная активность по кварталу оформления заявок (все статусы).
SELECT extract(quarter FROM b.booked_on)::int AS quarter, count(*) AS bookings,
       count(DISTINCT b.client_id) AS active_clients, sum(b.seat_count) AS requested_seats
FROM bookings b WHERE b.booked_on >= DATE '2025-01-01' AND b.booked_on < DATE '2026-01-01'
GROUP BY 1 HAVING count(*) >= 5 ORDER BY quarter;

-- A05. Качество по направлениям с двумя и более отзывами.
SELECT d.city, count(*) AS reviews, round(avg(r.rating),2) AS rating,
       min(r.rating) AS min_rating,max(r.rating) AS max_rating
FROM reviews r JOIN bookings b ON b.id=r.booking_id
JOIN tours t ON t.id=b.tour_id JOIN destinations d ON d.id=t.destination_id
WHERE r.posted_on >= DATE '2025-01-01'
GROUP BY d.id HAVING count(*) >= 2 ORDER BY rating,d.city;
