SET search_path TO travel14, public;

-- F01. Страны присутствия.
SELECT DISTINCT region FROM countries ORDER BY region;

-- F02. Международные выезды в ближайшие 120 дней в заданном бюджете.
SELECT id, package_id, starts_on, price_kzt FROM tours
WHERE starts_on BETWEEN CURRENT_DATE AND CURRENT_DATE+120
  AND (price_kzt <= 240000 OR seats_total >= 18) AND NOT (guide_id IS NULL)
ORDER BY price_kzt, starts_on LIMIT 15;

-- F03. Подбор отеля по категории и стоимости.
SELECT id, name, stars, nightly_cost FROM hotels
WHERE stars IN (3,4) AND nightly_cost BETWEEN 14000 AND 18500
ORDER BY nightly_cost, id LIMIT 12;

-- F04. Ожидающие и отменённые заявки за учебный 2025 год.
SELECT id, booked_on, status, seat_count FROM bookings
WHERE status IN ('pending','cancelled')
  AND booked_on >= DATE '2025-01-01' AND booked_on < DATE '2026-01-01'
ORDER BY booked_on DESC, id LIMIT 12;

-- F05. Регистрация из Алматы.
SELECT id, full_name, joined_on FROM clients
WHERE home_city LIKE 'Алма%' ORDER BY joined_on DESC, id LIMIT 10;

-- F06. Список активных гидов со знанием английского.
SELECT id, full_name, languages FROM guides
WHERE active AND languages LIKE '%EN%' ORDER BY daily_cost, id LIMIT 10;

-- F07. Учебные промокоды.
SELECT code, discount_pct, ends_on FROM discounts
WHERE code LIKE 'TRAVEL%' AND discount_pct >= 7 AND ends_on >= CURRENT_DATE
ORDER BY discount_pct DESC, code;

-- F08. Оплаты через карту или перевод.
SELECT id, booking_id, amount_kzt, method FROM payments
WHERE method IN ('card','transfer') AND amount_kzt BETWEEN 120000 AND 300000
ORDER BY amount_kzt DESC, id LIMIT 10;
