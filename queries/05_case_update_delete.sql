SET search_path TO travel14, public;

-- C01. Состояние оплаты.
SELECT id,total_kzt,paid_kzt,
       CASE WHEN status='cancelled' THEN 'Отменено' WHEN paid_kzt=0 THEN 'Без оплаты'
            WHEN balance_kzt>0 THEN 'Частично' ELSE 'Оплачено' END AS payment_status
FROM booking_finance ORDER BY id LIMIT 16;

-- C02. Сегмент клиентов по частоте подтверждённых заявок 2025 года.
SELECT c.id,c.full_name,count(b.id) AS bookings,
       CASE WHEN count(b.id)>=3 THEN 'Постоянный' WHEN count(b.id)>=1 THEN 'Активный'
            ELSE 'Без покупок' END AS segment
FROM clients c LEFT JOIN bookings b ON b.client_id=c.id AND b.status='confirmed'
    AND b.booked_on>=DATE '2025-01-01' AND b.booked_on<DATE '2026-01-01'
GROUP BY c.id ORDER BY bookings DESC,c.id LIMIT 14;

-- C03. Контроль полиса по датам маршрута.
SELECT i.policy_number,t.starts_on,i.valid_to,
       CASE WHEN i.status='cancelled' THEN 'Аннулирован'
            WHEN i.valid_from<=t.starts_on AND i.valid_to>=t.starts_on+p.nights THEN 'Покрытие на весь тур'
            ELSE 'Проверить даты' END AS coverage
FROM insurance i JOIN booking_participants bp ON bp.id=i.participant_id
JOIN bookings b ON b.id=bp.booking_id JOIN tours t ON t.id=b.tour_id
JOIN tour_packages p ON p.id=t.package_id ORDER BY i.id LIMIT 12;

-- C04. Загрузка группы.
SELECT t.id,t.seats_total,coalesce(sum(b.seat_count),0) AS reserved,
       CASE WHEN coalesce(sum(b.seat_count),0) >= t.seats_total*0.8 THEN 'Высокая'
            WHEN coalesce(sum(b.seat_count),0) >= t.seats_total*0.5 THEN 'Средняя'
            ELSE 'Низкая' END AS occupancy
FROM tours t LEFT JOIN bookings b ON b.tour_id=t.id AND b.status IN ('pending','confirmed')
GROUP BY t.id ORDER BY reserved DESC,t.id LIMIT 14;

-- Все команды демонстрационные. Итоговый ROLLBACK сохраняет данные.
BEGIN;
SET LOCAL search_path TO travel14, public;

UPDATE clients SET phone='+70000000000' WHERE id=1 RETURNING id,phone;
UPDATE guides SET active=false WHERE id=1 RETURNING id,active;

CREATE TEMP TABLE review_demo AS SELECT id,rating,comment FROM reviews WHERE id<=5;
ALTER TABLE review_demo ADD COLUMN audit_note text DEFAULT 'demo';
ALTER TABLE review_demo RENAME COLUMN comment TO review_text;
DELETE FROM review_demo WHERE id=1 RETURNING id,rating;
SELECT * FROM review_demo ORDER BY id;
DROP TABLE review_demo;
ROLLBACK;
