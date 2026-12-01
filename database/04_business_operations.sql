BEGIN;
SET LOCAL search_path TO travel14, public;

CREATE FUNCTION place_booking(p_tour integer,p_name text,p_email text,p_phone text,
                              p_people text[],p_discount text DEFAULT NULL)
RETURNS integer
LANGUAGE plpgsql SET search_path TO travel14, public AS $$
DECLARE
    chosen tours%ROWTYPE;
    promo discounts%ROWTYPE;
    client_key integer;
    booking_key integer;
    people_count integer := cardinality(p_people);
    occupied integer;
BEGIN
    IF people_count IS NULL OR people_count NOT BETWEEN 1 AND 12
       OR EXISTS (SELECT 1 FROM unnest(p_people) n WHERE n IS NULL OR btrim(n)='') THEN
        RAISE EXCEPTION 'Укажите имена от 1 до 12 участников.';
    END IF;
    IF btrim(coalesce(p_name,''))='' OR p_email IS NULL OR p_email NOT LIKE '%_@_%._%' THEN
        RAISE EXCEPTION 'Заполните имя и электронную почту.';
    END IF;

    SELECT * INTO chosen FROM tours WHERE id=p_tour FOR UPDATE;
    IF NOT FOUND OR chosen.starts_on < CURRENT_DATE THEN
        RAISE EXCEPTION 'Выезд недоступен.';
    END IF;
    SELECT coalesce(sum(seat_count),0) INTO occupied FROM bookings
    WHERE tour_id=p_tour AND status IN ('pending','confirmed');
    IF occupied+people_count > chosen.seats_total THEN
        RAISE EXCEPTION 'На этот выезд осталось мест: %.', chosen.seats_total-occupied;
    END IF;
    IF nullif(btrim(p_discount),'') IS NOT NULL THEN
        SELECT * INTO promo FROM discounts WHERE code=upper(btrim(p_discount))
            AND CURRENT_DATE BETWEEN starts_on AND ends_on;
        IF NOT FOUND THEN RAISE EXCEPTION 'Промокод недействителен.'; END IF;
    END IF;

    INSERT INTO clients(full_name,email,phone)
    VALUES(btrim(p_name),lower(btrim(p_email)),nullif(btrim(p_phone),''))
    ON CONFLICT (email) DO NOTHING RETURNING id INTO client_key;
    IF client_key IS NULL THEN
        SELECT id INTO client_key FROM clients WHERE email=lower(btrim(p_email));
    END IF;

    INSERT INTO bookings(client_id,tour_id,discount_id,seat_count,unit_price_kzt,unit_cost_kzt,discount_pct)
    VALUES(client_key,p_tour,promo.id,people_count,chosen.price_kzt,chosen.unit_cost_kzt,coalesce(promo.discount_pct,0))
    RETURNING id INTO booking_key;
    INSERT INTO booking_participants(booking_id,participant_no,full_name)
    SELECT booking_key,n,btrim(name) FROM unnest(p_people) WITH ORDINALITY AS v(name,n);
    RETURN booking_key;
END; $$;

CREATE FUNCTION decide_booking(p_booking integer,p_status text)
RETURNS integer
LANGUAGE plpgsql SET search_path TO travel14, public AS $$
DECLARE booking_key integer;
BEGIN
    IF p_status IS NULL OR p_status NOT IN ('confirmed','cancelled') THEN
        RAISE EXCEPTION 'Выберите подтверждение или отмену.';
    END IF;
    UPDATE bookings SET status=p_status WHERE id=p_booking AND status='pending'
    RETURNING id INTO booking_key;
    IF booking_key IS NULL THEN RAISE EXCEPTION 'Заявка уже обработана или отсутствует.'; END IF;
    RETURN booking_key;
END; $$;

CREATE FUNCTION issue_insurance(p_participant integer,p_number text,p_provider text,p_premium numeric)
RETURNS integer
LANGUAGE plpgsql SET search_path TO travel14, public AS $$
DECLARE
    policy_id integer;
BEGIN
    INSERT INTO insurance(participant_id,policy_number,provider,valid_from,valid_to,premium_kzt)
    SELECT bp.id,btrim(p_number),btrim(p_provider),t.starts_on,t.starts_on+p.nights,p_premium
    FROM booking_participants bp JOIN bookings b ON b.id=bp.booking_id
    JOIN tours t ON t.id=b.tour_id JOIN tour_packages p ON p.id=t.package_id
    WHERE bp.id=p_participant AND b.status='confirmed' AND t.starts_on>=CURRENT_DATE
          AND btrim(p_number)<>'' AND btrim(p_provider)<>''
    RETURNING id INTO policy_id;
    IF policy_id IS NULL THEN RAISE EXCEPTION 'Выберите участника подтверждённой будущей поездки и заполните данные полиса.'; END IF;
    RETURN policy_id;
END; $$;
COMMIT;

