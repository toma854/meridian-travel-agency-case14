-- Выполняйте SELECT по одному, чтобы видеть каждый результат в pgAdmin.
SELECT id, name, region FROM travel14.countries ORDER BY id;

SELECT DISTINCT region FROM travel14.countries ORDER BY region;

SELECT id, full_name, home_city FROM travel14.clients ORDER BY id LIMIT 10;

SELECT id, booked_on, status, seat_count, total_kzt
FROM travel14.bookings
ORDER BY id DESC LIMIT 10;
