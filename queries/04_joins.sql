SET search_path TO travel14, public;

-- J01. Состав выездов (8 таблиц, INNER JOIN и LEFT JOIN).
SELECT t.id, c.name AS country, d.city, p.name AS package, h.name AS hotel,
       f.flight_number, tr.provider, g.full_name AS guide, t.starts_on
FROM tours t JOIN tour_packages p ON p.id=t.package_id
JOIN destinations d ON d.id=t.destination_id JOIN countries c ON c.id=d.country_id
JOIN hotels h ON h.id=p.hotel_id JOIN flights f ON f.id=p.flight_id
JOIN transport tr ON tr.id=p.transport_id LEFT JOIN guides g ON g.id=t.guide_id
WHERE t.starts_on >= CURRENT_DATE ORDER BY t.starts_on,t.id LIMIT 12;

-- J02. Платёжный баланс заявок с данными клиента и тура (LEFT JOIN в представлении).
SELECT b.id, c.full_name, p.name AS package, b.total_kzt, b.paid_kzt, b.balance_kzt
FROM booking_finance b JOIN clients c ON c.id=b.client_id
JOIN tours t ON t.id=b.tour_id JOIN tour_packages p ON p.id=t.package_id
WHERE b.status='confirmed' AND b.balance_kzt > 0 ORDER BY b.balance_kzt DESC,b.id LIMIT 12;

-- J03. Клиенты без заявок (RIGHT JOIN).
SELECT c.id, c.full_name, c.home_city FROM bookings b
RIGHT JOIN clients c ON c.id=b.client_id WHERE b.id IS NULL ORDER BY c.id LIMIT 20;

-- J04. Сверка числа поступлений и опубликованных отзывов по месяцам (FULL OUTER JOIN).
WITH p AS (
    SELECT date_trunc('month',paid_on)::date AS month, count(*) AS payments
    FROM payments GROUP BY 1
), r AS (
    SELECT date_trunc('month',posted_on)::date AS month, count(*) AS reviews
    FROM reviews GROUP BY 1
)
SELECT coalesce(p.month,r.month) AS month, coalesce(p.payments,0) AS payments,
       coalesce(r.reviews,0) AS reviews
FROM p FULL OUTER JOIN r USING (month) ORDER BY month;

-- J05. Туристы и полисы. LEFT JOIN сохраняет участников без полиса.
SELECT b.id AS booking, bp.full_name, i.policy_number, i.valid_from, i.valid_to
FROM bookings b JOIN booking_participants bp ON bp.booking_id=b.id
LEFT JOIN insurance i ON i.participant_id=bp.id AND i.status='active'
ORDER BY b.id, bp.participant_no LIMIT 16;

-- J06. Проверка плановой загрузки выездов.
SELECT t.id,t.starts_on,t.seats_total,coalesce(sum(b.seat_count),0) AS reserved,
       t.seats_total-coalesce(sum(b.seat_count),0) AS available
FROM tours t LEFT JOIN bookings b ON b.tour_id=t.id AND b.status IN ('pending','confirmed')
WHERE t.starts_on >= CURRENT_DATE GROUP BY t.id ORDER BY t.starts_on,t.id LIMIT 12;

-- J07. Применение скидок.
SELECT d.code,d.discount_pct,count(b.id) AS confirmed_bookings,
       coalesce(sum(b.seat_count*b.unit_price_kzt-b.total_kzt),0) AS discount_kzt
FROM discounts d LEFT JOIN bookings b ON b.discount_id=d.id AND b.status='confirmed'
GROUP BY d.id ORDER BY confirmed_bookings DESC,d.code;

-- J08. Заявки и отзывы клиента с объединением событий через UNION ALL.
SELECT * FROM (
    SELECT c.full_name,b.booked_on AS event_on,'Бронирование' AS event_type,b.id AS booking_id
    FROM clients c JOIN bookings b ON b.client_id=c.id
    UNION ALL
    SELECT c.full_name,r.posted_on,'Отзыв',b.id FROM reviews r
    JOIN bookings b ON b.id=r.booking_id JOIN clients c ON c.id=b.client_id
) history ORDER BY event_on DESC,booking_id,event_type LIMIT 16;
