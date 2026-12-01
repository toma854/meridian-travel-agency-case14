BEGIN;
SET LOCAL search_path TO travel14, public;

INSERT INTO countries (iso_code,name,region,currency_code) VALUES
('TR','Турция','Азия / Европа','TRY'), ('AE','ОАЭ','Азия','AED'),
('GE','Грузия','Кавказ','GEL'), ('UZ','Узбекистан','Азия','UZS'),
('TH','Таиланд','Азия','THB'), ('VN','Вьетнам','Азия','VND'),
('IT','Италия','Европа','EUR'), ('EG','Египет','Африка','EGP'),
('AZ','Азербайджан','Кавказ','AZN'), ('MY','Малайзия','Азия','MYR'),
('KR','Южная Корея','Азия','KRW'), ('JP','Япония','Азия','JPY');

INSERT INTO destinations (country_id,city,airport_code,description)
SELECT c.id,v.city,v.airport,'Международный маршрут: ' || v.city
FROM (VALUES
('TR','Стамбул','IST'), ('TR','Анталья','AYT'), ('AE','Дубай','DXB'),
('AE','Абу-Даби','AUH'), ('GE','Тбилиси','TBS'), ('GE','Батуми','BUS'),
('UZ','Ташкент','TAS'), ('UZ','Самарканд','SKD'), ('TH','Бангкок','BKK'),
('TH','Пхукет','HKT'), ('VN','Ханой','HAN'), ('VN','Дананг','DAD'),
('IT','Рим','FCO'), ('IT','Милан','MXP'), ('EG','Каир','CAI'),
('EG','Хургада','HRG'), ('AZ','Баку','GYD'), ('MY','Куала-Лумпур','KUL'),
('KR','Сеул','ICN'), ('JP','Токио','NRT')
) v(iso,city,airport) JOIN countries c ON c.iso_code=v.iso ORDER BY c.id,v.airport;

INSERT INTO clients (full_name,email,phone,home_city,joined_on)
SELECT (ARRAY['Алия','Арман','Диана','Данияр','Аружан','Тимур','Мадина','Ерлан'])[(n-1)%8+1]
       || ' ' || (ARRAY['Ахметов','Ким','Садыков','Ли','Ибраев','Омаров','Пак'])[(n-1)%7+1]
       || ' ' || lpad(n::text,3,'0'),
       'demo' || n || '@example.test', '+7000000' || lpad(n::text,4,'0'),
       (ARRAY['Алматы','Астана','Шымкент','Караганда','Актобе'])[(n-1)%5+1],
       DATE '2024-01-01' + n
FROM generate_series(1,180) AS n ORDER BY n;

INSERT INTO hotels (destination_id,name,stars,nightly_cost)
SELECT id,city || ' ' || (ARRAY['Park Hotel','Grand Hotel'])[n], n+2,
       10500+id*300+n*2200
FROM destinations CROSS JOIN generate_series(1,2) n ORDER BY id,n;

INSERT INTO flights (destination_id,flight_number,airline,origin_airport,roundtrip_cost)
SELECT id,'DK' || (100+id), 'Demo Air', 'ALA', 48000+id*2900
FROM destinations ORDER BY id;

INSERT INTO guides (destination_id,full_name,languages,daily_cost)
SELECT id,'Гид ' || city || ' ' || n,
       (ARRAY['RU / EN','EN / KZ'])[n], 8000+id*140+n*600
FROM destinations CROSS JOIN generate_series(1,2) n ORDER BY id,n;

INSERT INTO transport (destination_id,provider,vehicle_type,transfer_cost)
SELECT id,'Demo Transfer ' || city,'minibus', 5500+id*180
FROM destinations ORDER BY id;

INSERT INTO discounts (code,discount_pct,starts_on,ends_on,description)
SELECT 'TRAVEL' || n, 3+n, DATE '2025-01-01', greatest(CURRENT_DATE+365,DATE '2027-12-31'),
       'Учебная акция №' || n
FROM generate_series(1,10) n ORDER BY n;

INSERT INTO tour_packages (destination_id,name,hotel_id,flight_id,transport_id,nights,description)
SELECT d.id, d.city || ' / ' || (ARRAY['Стандарт','Комфорт'])[h.stars-2],
       h.id,f.id,tr.id, h.stars+1, 'Перелёт туда и обратно, отель и трансфер.'
FROM destinations d JOIN hotels h ON h.destination_id=d.id
JOIN flights f ON f.destination_id=d.id JOIN transport tr ON tr.destination_id=d.id
ORDER BY d.id,h.id;

WITH components AS (
    SELECT p.*, g.id AS guide_id,
           p.nights*h.nightly_cost + f.roundtrip_cost + tr.transfer_cost
              + round((p.nights+1)*g.daily_cost/12,2) AS unit_cost
    FROM tour_packages p
    JOIN hotels h ON h.id=p.hotel_id
    JOIN flights f ON f.id=p.flight_id
    JOIN transport tr ON tr.id=p.transport_id
    JOIN LATERAL (SELECT id,daily_cost FROM guides
                  WHERE destination_id=p.destination_id ORDER BY id OFFSET (p.id-1)%2 LIMIT 1) g ON true
)
INSERT INTO tours (package_id,destination_id,guide_id,starts_on,seats_total,price_kzt,unit_cost_kzt)
SELECT id,destination_id,guide_id,
       CASE WHEN n <= 6 THEN DATE '2025-01-12' + ((n-1)*interval '2 months')::interval + (id%12)
            * interval '1 day' ELSE greatest(CURRENT_DATE, DATE '2026-01-01') + (25+id+(n-7)*36) * interval '1 day' END,
       12, round(unit_cost * (1.12 + (id%7)*0.045),2),unit_cost
FROM components CROSS JOIN generate_series(1,8) n ORDER BY n,id;

INSERT INTO bookings (client_id,tour_id,discount_id,booked_on,status,seat_count,unit_price_kzt,unit_cost_kzt,discount_pct)
SELECT (t.id*7+n*29)%170+1,t.id,d.id,
       CASE WHEN t.id <= 240 THEN t.starts_on - (7 + n*3) ELSE CURRENT_DATE - n END,
       CASE WHEN (t.id + n*3)%13=0 THEN 'cancelled'
            WHEN t.id>240 AND (t.id+n)%3=0 THEN 'pending' ELSE 'confirmed' END,
       1+(t.id+n)%3,t.price_kzt,t.unit_cost_kzt,coalesce(d.discount_pct,0)
FROM tours t JOIN LATERAL generate_series(1,CASE
    WHEN t.id>240 THEN 1
    WHEN ((t.id-1)/40)%6 IN (2,3) THEN 3+((t.package_id-1)/2)%2
    ELSE 1+((t.package_id-1)/2)%3 END) n ON true
LEFT JOIN discounts d ON (t.id+n)%5=0 AND d.id=(t.id+n)%10+1
    AND (CASE WHEN t.id <= 240 THEN t.starts_on-(7+n*3) ELSE CURRENT_DATE-n END)
        BETWEEN d.starts_on AND d.ends_on
ORDER BY t.id,n;

INSERT INTO booking_participants (booking_id,participant_no,full_name,birth_date)
SELECT b.id, n, CASE WHEN n=1 THEN c.full_name ELSE 'Участник ' || b.id || '/' || n END,
       DATE '1980-01-01' + (b.id*37+n*251)%13000
FROM bookings b JOIN clients c ON c.id=b.client_id
CROSS JOIN LATERAL generate_series(1,b.seat_count) n ORDER BY b.id,n;

INSERT INTO payments (booking_id,amount_kzt,paid_on,method,reference)
SELECT id, CASE WHEN id%6=0 THEN round(total_kzt*0.5,2) ELSE total_kzt END,
       booked_on+(id%3), (ARRAY['card','transfer','cash'])[(id-1)%3+1], 'SEED-' || id
FROM bookings WHERE status='confirmed' AND id%17<>0 ORDER BY id;

INSERT INTO insurance (participant_id,policy_number,provider,valid_from,valid_to,premium_kzt)
SELECT bp.id,'POL-' || bp.id,'Demo Visa Assist',t.starts_on,t.starts_on+p.nights,4600+(bp.id%6)*350
FROM booking_participants bp JOIN bookings b ON b.id=bp.booking_id
JOIN tours t ON t.id=b.tour_id JOIN tour_packages p ON p.id=t.package_id
WHERE b.status='confirmed' AND bp.id%5=0
ORDER BY bp.id LIMIT 175;

INSERT INTO reviews (booking_id,rating,comment,posted_on)
SELECT b.id, 2+(b.id%7)%4, (ARRAY['Есть замечания к размещению','Удобный трансфер',
       'Понравилась работа гида','Насыщенная программа'])[(b.id%7)%4+1],
       t.starts_on + p.nights + 3
FROM bookings b JOIN tours t ON t.id=b.tour_id JOIN tour_packages p ON p.id=t.package_id
WHERE b.status='confirmed' AND t.id<=240 AND b.id%4=0
ORDER BY b.id LIMIT 180;
COMMIT;

