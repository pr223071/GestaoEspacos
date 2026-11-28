-- =====================================================================
-- SGEC - Gestão de Espaços  |  SCRIPT 1 de 2: ESTRUTURA DO BANCO
--
-- cria o schema "sgec" com tudo: tabelas, chaves, indices, as funçoes e as triggers
-- (a trigger que cria o qr code do check-in quando aprova a reserva, a que gera as
-- notificaçoes e a que grava o historico de status das reservas)
--
-- como rodar:
--   1) crie um banco vazio chamado sgec   ->  CREATE DATABASE sgec;
--   2) conectado nele, rode este arquivo e depois o 02_dados.sql
--      pelo terminal:  psql -U postgres -d sgec -f 01_estrutura.sql
--      ou no pgAdmin:  Query Tool no banco sgec -> abrir o arquivo -> executar (F5)
--
-- gerado do banco que usamos no desenvolvimento (PostgreSQL 18)
-- =====================================================================

-- Dumped from database version 18.3
-- Dumped by pg_dump version 18.3

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: sgec; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA sgec;


--
-- Name: btree_gist; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA sgec;


--
-- Name: EXTENSION btree_gist; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION btree_gist IS 'support for indexing common datatypes in GiST';


--
-- Name: booking_status; Type: TYPE; Schema: sgec; Owner: -
--

CREATE TYPE sgec.booking_status AS ENUM (
    'PENDING',
    'APPROVED',
    'REJECTED',
    'CANCELLED'
);


--
-- Name: notification_channel; Type: TYPE; Schema: sgec; Owner: -
--

CREATE TYPE sgec.notification_channel AS ENUM (
    'EMAIL',
    'WHATSAPP',
    'TELEGRAM'
);


--
-- Name: space_type; Type: TYPE; Schema: sgec; Owner: -
--

CREATE TYPE sgec.space_type AS ENUM (
    'COWORKING',
    'LAB',
    'MEETING_ROOM'
);


--
-- Name: user_role; Type: TYPE; Schema: sgec; Owner: -
--

CREATE TYPE sgec.user_role AS ENUM (
    'ADMIN',
    'CLIENT',
    'RECEPTION'
);


--
-- Name: fn_bookings_after_status(); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_bookings_after_status() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_space_name spaces.name%TYPE;
    v_old        booking_status;
    v_label      TEXT;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.status = OLD.status THEN
            RETURN NULL;
        END IF;
        v_old := OLD.status;
    END IF;

    INSERT INTO booking_status_history (booking_id, old_status, new_status, changed_by, justification)
    VALUES (NEW.id, v_old, NEW.status,
            coalesce(fn_current_user_id(), CASE WHEN TG_OP = 'INSERT' THEN NEW.user_id END),
            CASE WHEN NEW.status = 'REJECTED' THEN NEW.rejection_reason END);

    SELECT name INTO v_space_name FROM spaces WHERE id = NEW.space_id;
    v_label := CASE NEW.status
                   WHEN 'PENDING'   THEN 'recebida e está aguardando análise'
                   WHEN 'APPROVED'  THEN 'APROVADA'
                   WHEN 'REJECTED'  THEN 'RECUSADA'
                   WHEN 'CANCELLED' THEN 'CANCELADA'
               END;

    INSERT INTO notifications (user_id, booking_id, subject, message)
    VALUES (NEW.user_id, NEW.id,
            format('Reserva #%s %s', NEW.id, v_label),
            format('Sua reserva do espaço "%s" em %s foi %s.%s',
                   v_space_name,
                   to_char(NEW.start_datetime AT TIME ZONE fn_local_tz(), 'DD/MM/YYYY HH24:MI'),
                   v_label,
                   CASE WHEN NEW.status = 'REJECTED' THEN ' Motivo: ' || NEW.rejection_reason ELSE '' END));

    IF NEW.status = 'APPROVED' THEN
        INSERT INTO checkins (booking_id, expires_at)
        VALUES (NEW.id, NEW.end_datetime)
        ON CONFLICT (booking_id) DO NOTHING;
    END IF;

    RETURN NULL;
END;
$$;


--
-- Name: fn_bookings_status_flow(); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_bookings_status_flow() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.status = OLD.status THEN
        RETURN NEW;
    END IF;

    IF NOT (
        (OLD.status = 'PENDING'  AND NEW.status IN ('APPROVED', 'REJECTED', 'CANCELLED')) OR
        (OLD.status = 'APPROVED' AND NEW.status = 'CANCELLED')
    ) THEN
        RAISE EXCEPTION 'Transição de status inválida: % -> %.', OLD.status, NEW.status
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.status IN ('APPROVED', 'REJECTED') THEN
        NEW.reviewed_by := coalesce(NEW.reviewed_by, fn_current_user_id());
        NEW.reviewed_at := now();
    END IF;

    NEW.updated_at := now();
    RETURN NEW;
END;
$$;


--
-- Name: fn_bookings_validate(); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_bookings_validate() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_space     spaces%ROWTYPE;
    v_role      user_role;
    v_local_s   TIMESTAMP;
    v_local_e   TIMESTAMP;
    v_buffer    INTERVAL;
BEGIN
    -- Reservas encerradas (recusadas/canceladas) não bloqueiam agenda
    IF NEW.status NOT IN ('PENDING', 'APPROVED') THEN
        RETURN NEW;
    END IF;

    SELECT * INTO v_space FROM spaces WHERE id = NEW.space_id;
    SELECT role INTO v_role FROM users WHERE id = NEW.user_id;

    IF NOT v_space.is_active THEN
        RAISE EXCEPTION 'O espaço "%" está inativo e não aceita reservas.', v_space.name
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.attendees > v_space.capacity THEN
        RAISE EXCEPTION 'Número de participantes (%) excede a capacidade do espaço "%" (%).',
            NEW.attendees, v_space.name, v_space.capacity
            USING ERRCODE = 'check_violation';
    END IF;

    -- Converte para o horário local para comparar com a matriz semanal
    v_local_s := NEW.start_datetime AT TIME ZONE fn_local_tz();
    v_local_e := NEW.end_datetime   AT TIME ZONE fn_local_tz();

    IF v_local_s::date <> (v_local_e - INTERVAL '1 microsecond')::date THEN
        RAISE EXCEPTION 'A reserva deve começar e terminar no mesmo dia.'
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM space_availability a
         WHERE a.space_id    = NEW.space_id
           AND a.day_of_week = extract(dow FROM v_local_s)
           AND a.start_time <= v_local_s::time
           AND (a.end_time  >= v_local_e::time OR v_local_e::time = '00:00')
           AND (a.is_external_allowed OR v_role <> 'CLIENT')
    ) THEN
        RAISE EXCEPTION 'Horário fora da disponibilidade do espaço "%" (% a %).',
            v_space.name, to_char(v_local_s, 'DD/MM HH24:MI'), to_char(v_local_e, 'HH24:MI')
            USING ERRCODE = 'check_violation';
    END IF;

    IF EXISTS (
        SELECT 1
          FROM space_blocks b
         WHERE b.space_id = NEW.space_id
           AND tstzrange(b.start_datetime, b.end_datetime) && tstzrange(NEW.start_datetime, NEW.end_datetime)
    ) THEN
        RAISE EXCEPTION 'O espaço "%" está bloqueado (manutenção/evento) neste horário.', v_space.name
            USING ERRCODE = 'check_violation';
    END IF;

    -- Buffer: considera apenas reservas vizinhas (sobreposição direta fica para a EXCLUDE)
    v_buffer := make_interval(mins => v_space.buffer_minutes);
    IF v_space.buffer_minutes > 0 AND EXISTS (
        SELECT 1
          FROM bookings o
         WHERE o.space_id = NEW.space_id
           AND o.id IS DISTINCT FROM NEW.id
           AND o.status IN ('PENDING', 'APPROVED')
           AND tstzrange(o.start_datetime - v_buffer, o.end_datetime + v_buffer) && tstzrange(NEW.start_datetime, NEW.end_datetime)
           AND NOT (tstzrange(o.start_datetime, o.end_datetime) && tstzrange(NEW.start_datetime, NEW.end_datetime))
    ) THEN
        RAISE EXCEPTION 'É necessário um intervalo de % minutos entre reservas no espaço "%".',
            v_space.buffer_minutes, v_space.name
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_current_user_id(); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_current_user_id() RETURNS bigint
    LANGUAGE sql STABLE
    AS $$
    SELECT nullif(current_setting('sgec.current_user_id', true), '')::BIGINT
$$;


--
-- Name: fn_local_tz(); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_local_tz() RETURNS text
    LANGUAGE sql STABLE
    AS $$
    SELECT coalesce(nullif(current_setting('sgec.timezone', true), ''), 'America/Sao_Paulo')
$$;


--
-- Name: fn_occupancy_rate(date, date); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_occupancy_rate(p_from date, p_to date) RETURNS TABLE(espaco character varying, tipo sgec.space_type, horas_disponiveis numeric, horas_reservadas numeric, taxa_ocupacao_pct numeric)
    LANGUAGE sql STABLE
    AS $$
    WITH dias AS (
        SELECT d::date AS dia FROM generate_series(p_from, p_to, INTERVAL '1 day') d
    ), disponivel AS (
        SELECT a.space_id,
               sum(extract(epoch FROM (a.end_time - a.start_time)) / 3600.0) AS horas
          FROM dias
          JOIN space_availability a ON a.day_of_week = extract(dow FROM dias.dia)
         WHERE a.is_external_allowed
         GROUP BY a.space_id
    ), reservado AS (
        SELECT b.space_id,
               sum(extract(epoch FROM (b.end_datetime - b.start_datetime)) / 3600.0) AS horas
          FROM bookings b
         WHERE b.status = 'APPROVED'
           AND (b.start_datetime AT TIME ZONE fn_local_tz())::date BETWEEN p_from AND p_to
         GROUP BY b.space_id
    )
    SELECT s.name, s.type,
           round(coalesce(d.horas, 0), 1),
           round(coalesce(r.horas, 0), 1),
           CASE WHEN coalesce(d.horas, 0) = 0 THEN NULL
                ELSE round(100 * coalesce(r.horas, 0) / d.horas, 1) END
      FROM spaces s
      LEFT JOIN disponivel d ON d.space_id = s.id
      LEFT JOIN reservado  r ON r.space_id = s.id
     WHERE s.is_active
     ORDER BY 5 DESC NULLS LAST
$$;


--
-- Name: fn_space_agenda(bigint, date, integer); Type: FUNCTION; Schema: sgec; Owner: -
--

CREATE FUNCTION sgec.fn_space_agenda(p_space_id bigint, p_day date, p_slot_minutes integer DEFAULT 60) RETURNS TABLE(slot_inicio time without time zone, slot_fim time without time zone, situacao text, booking_id bigint)
    LANGUAGE sql STABLE
    AS $$
    WITH windows AS (
        SELECT a.start_time, a.end_time
          FROM space_availability a
         WHERE a.space_id = p_space_id
           AND a.day_of_week = extract(dow FROM p_day)
           AND a.is_external_allowed
    ), slots AS (
        SELECT gs::time                                          AS s_ini,
               (gs + make_interval(mins => p_slot_minutes))::time AS s_fim,
               (p_day + gs::time) AT TIME ZONE fn_local_tz()                                          AS ts_ini,
               (p_day + gs::time + make_interval(mins => p_slot_minutes)) AT TIME ZONE fn_local_tz() AS ts_fim
          FROM windows w,
               generate_series(p_day + w.start_time,
                               p_day + w.end_time - make_interval(mins => p_slot_minutes),
                               make_interval(mins => p_slot_minutes)) AS gs
    )
    SELECT sl.s_ini, sl.s_fim,
           CASE
               WHEN bl.id IS NOT NULL         THEN 'BLOQUEADO'
               WHEN bk.status = 'APPROVED'    THEN 'OCUPADO'
               WHEN bk.status = 'PENDING'     THEN 'PENDENTE'
               ELSE 'LIVRE'
           END,
           bk.id
      FROM slots sl
      LEFT JOIN LATERAL (
          SELECT b.id, b.status FROM bookings b
           WHERE b.space_id = p_space_id
             AND b.status IN ('PENDING', 'APPROVED')
             AND tstzrange(b.start_datetime, b.end_datetime) && tstzrange(sl.ts_ini, sl.ts_fim)
           LIMIT 1) bk ON TRUE
      LEFT JOIN LATERAL (
          SELECT x.id FROM space_blocks x
           WHERE x.space_id = p_space_id
             AND tstzrange(x.start_datetime, x.end_datetime) && tstzrange(sl.ts_ini, sl.ts_fim)
           LIMIT 1) bl ON TRUE
     ORDER BY sl.s_ini
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: booking_equipment; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.booking_equipment (
    booking_id bigint NOT NULL,
    equipment_id bigint NOT NULL,
    quantity integer DEFAULT 1 NOT NULL,
    CONSTRAINT ck_booking_equipment_qty CHECK ((quantity > 0))
);


--
-- Name: booking_status_history; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.booking_status_history (
    id bigint NOT NULL,
    booking_id bigint NOT NULL,
    old_status sgec.booking_status,
    new_status sgec.booking_status NOT NULL,
    changed_by bigint,
    justification text,
    changed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: booking_status_history_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.booking_status_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: booking_status_history_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.booking_status_history_id_seq OWNED BY sgec.booking_status_history.id;


--
-- Name: bookings; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.bookings (
    id bigint NOT NULL,
    space_id bigint NOT NULL,
    user_id bigint NOT NULL,
    start_datetime timestamp with time zone NOT NULL,
    end_datetime timestamp with time zone NOT NULL,
    attendees integer DEFAULT 1 NOT NULL,
    status sgec.booking_status DEFAULT 'PENDING'::sgec.booking_status NOT NULL,
    notes text,
    rejection_reason text,
    reviewed_by bigint,
    reviewed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_bookings_attendees CHECK ((attendees > 0)),
    CONSTRAINT ck_bookings_period CHECK ((end_datetime > start_datetime)),
    CONSTRAINT ck_bookings_rejection_reason CHECK (((status <> 'REJECTED'::sgec.booking_status) OR (length(TRIM(BOTH FROM COALESCE(rejection_reason, ''::text))) > 0)))
);


--
-- Name: bookings_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.bookings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bookings_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.bookings_id_seq OWNED BY sgec.bookings.id;


--
-- Name: checkins; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.checkins (
    id bigint NOT NULL,
    booking_id bigint NOT NULL,
    qr_token uuid DEFAULT gen_random_uuid() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    checkin_at timestamp with time zone,
    checkout_at timestamp with time zone,
    validated_by bigint,
    CONSTRAINT ck_checkins_order CHECK (((checkout_at IS NULL) OR ((checkin_at IS NOT NULL) AND (checkout_at > checkin_at))))
);


--
-- Name: checkins_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.checkins_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: checkins_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.checkins_id_seq OWNED BY sgec.checkins.id;


--
-- Name: companies; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.companies (
    id bigint NOT NULL,
    corporate_name character varying(150) NOT NULL,
    trade_name character varying(150),
    cnpj character(14) NOT NULL,
    phone character varying(20),
    legal_rep_name character varying(120) NOT NULL,
    legal_rep_cpf character(11) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_companies_cnpj_digits CHECK ((cnpj ~ '^[0-9]{14}$'::text)),
    CONSTRAINT ck_companies_rep_cpf_digits CHECK ((legal_rep_cpf ~ '^[0-9]{11}$'::text))
);


--
-- Name: companies_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.companies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: companies_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.companies_id_seq OWNED BY sgec.companies.id;


--
-- Name: equipment; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.equipment (
    id bigint NOT NULL,
    space_id bigint NOT NULL,
    name character varying(120) NOT NULL,
    description text,
    quantity integer DEFAULT 1 NOT NULL,
    CONSTRAINT ck_equipment_quantity CHECK ((quantity >= 0))
);


--
-- Name: equipment_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.equipment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: equipment_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.equipment_id_seq OWNED BY sgec.equipment.id;


--
-- Name: notifications; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.notifications (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    booking_id bigint,
    channel sgec.notification_channel DEFAULT 'EMAIL'::sgec.notification_channel NOT NULL,
    subject character varying(200) NOT NULL,
    message text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    sent_at timestamp with time zone
);


--
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.notifications_id_seq OWNED BY sgec.notifications.id;


--
-- Name: space_availability; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.space_availability (
    id bigint NOT NULL,
    space_id bigint NOT NULL,
    day_of_week smallint NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    is_external_allowed boolean DEFAULT true NOT NULL,
    CONSTRAINT ck_availability_dow CHECK (((day_of_week >= 0) AND (day_of_week <= 6))),
    CONSTRAINT ck_availability_period CHECK ((end_time > start_time))
);


--
-- Name: space_availability_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.space_availability_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: space_availability_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.space_availability_id_seq OWNED BY sgec.space_availability.id;


--
-- Name: space_blocks; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.space_blocks (
    id bigint NOT NULL,
    space_id bigint NOT NULL,
    start_datetime timestamp with time zone NOT NULL,
    end_datetime timestamp with time zone NOT NULL,
    reason character varying(200) NOT NULL,
    created_by bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_blocks_period CHECK ((end_datetime > start_datetime))
);


--
-- Name: space_blocks_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.space_blocks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: space_blocks_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.space_blocks_id_seq OWNED BY sgec.space_blocks.id;


--
-- Name: spaces; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.spaces (
    id bigint NOT NULL,
    name character varying(120) NOT NULL,
    type sgec.space_type NOT NULL,
    capacity integer NOT NULL,
    description text,
    terms_of_use text,
    buffer_minutes integer DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_spaces_buffer CHECK (((buffer_minutes >= 0) AND (buffer_minutes <= 240))),
    CONSTRAINT ck_spaces_capacity CHECK ((capacity > 0))
);


--
-- Name: spaces_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.spaces_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: spaces_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.spaces_id_seq OWNED BY sgec.spaces.id;


--
-- Name: users; Type: TABLE; Schema: sgec; Owner: -
--

CREATE TABLE sgec.users (
    id bigint NOT NULL,
    name character varying(120) NOT NULL,
    email character varying(160) NOT NULL,
    password_hash character varying(255) NOT NULL,
    role sgec.user_role DEFAULT 'CLIENT'::sgec.user_role NOT NULL,
    cpf character(11),
    phone character varying(20),
    company_id bigint,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_users_client_identified CHECK (((role <> 'CLIENT'::sgec.user_role) OR (cpf IS NOT NULL) OR (company_id IS NOT NULL))),
    CONSTRAINT ck_users_cpf_digits CHECK (((cpf IS NULL) OR (cpf ~ '^[0-9]{11}$'::text))),
    CONSTRAINT ck_users_email CHECK (((email)::text ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: sgec; Owner: -
--

CREATE SEQUENCE sgec.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: sgec; Owner: -
--

ALTER SEQUENCE sgec.users_id_seq OWNED BY sgec.users.id;


--
-- Name: vw_peak_hours; Type: VIEW; Schema: sgec; Owner: -
--

CREATE VIEW sgec.vw_peak_hours AS
 SELECT h.hora,
    count(b.id) AS reservas_aprovadas
   FROM (generate_series(0, 23) h(hora)
     LEFT JOIN sgec.bookings b ON (((b.status = 'APPROVED'::sgec.booking_status) AND ((h.hora)::numeric >= EXTRACT(hour FROM (b.start_datetime AT TIME ZONE sgec.fn_local_tz()))) AND ((h.hora)::numeric < (EXTRACT(hour FROM (b.end_datetime AT TIME ZONE sgec.fn_local_tz())) + (
        CASE
            WHEN (EXTRACT(minute FROM (b.end_datetime AT TIME ZONE sgec.fn_local_tz())) > (0)::numeric) THEN 1
            ELSE 0
        END)::numeric)))))
  GROUP BY h.hora
 HAVING (count(b.id) > 0)
  ORDER BY h.hora;


--
-- Name: vw_pending_queue; Type: VIEW; Schema: sgec; Owner: -
--

CREATE VIEW sgec.vw_pending_queue AS
 SELECT b.id AS booking_id,
    b.created_at AS solicitado_em,
    s.name AS espaco,
    s.type AS tipo,
    u.name AS solicitante,
    COALESCE(c.trade_name, c.corporate_name) AS empresa,
    (b.start_datetime AT TIME ZONE sgec.fn_local_tz()) AS inicio,
    (b.end_datetime AT TIME ZONE sgec.fn_local_tz()) AS fim,
    b.attendees AS participantes,
    b.notes AS observacoes
   FROM (((sgec.bookings b
     JOIN sgec.spaces s ON ((s.id = b.space_id)))
     JOIN sgec.users u ON ((u.id = b.user_id)))
     LEFT JOIN sgec.companies c ON ((c.id = u.company_id)))
  WHERE (b.status = 'PENDING'::sgec.booking_status)
  ORDER BY b.created_at;


--
-- Name: vw_usage_by_requester; Type: VIEW; Schema: sgec; Owner: -
--

CREATE VIEW sgec.vw_usage_by_requester AS
 SELECT COALESCE(c.trade_name, c.corporate_name, (((u.name)::text || ' (PF)'::text))::character varying) AS solicitante,
        CASE
            WHEN (c.id IS NULL) THEN 'PF'::text
            ELSE 'PJ'::text
        END AS tipo_pessoa,
    count(*) AS total_solicitacoes,
    count(*) FILTER (WHERE (b.status = 'APPROVED'::sgec.booking_status)) AS aprovadas,
    count(*) FILTER (WHERE (b.status = 'REJECTED'::sgec.booking_status)) AS recusadas,
    count(*) FILTER (WHERE (b.status = 'CANCELLED'::sgec.booking_status)) AS canceladas,
    round(sum((EXTRACT(epoch FROM (b.end_datetime - b.start_datetime)) / 3600.0)) FILTER (WHERE (b.status = 'APPROVED'::sgec.booking_status)), 1) AS horas_utilizadas
   FROM ((sgec.bookings b
     JOIN sgec.users u ON ((u.id = b.user_id)))
     LEFT JOIN sgec.companies c ON ((c.id = u.company_id)))
  GROUP BY COALESCE(c.trade_name, c.corporate_name, (((u.name)::text || ' (PF)'::text))::character varying),
        CASE
            WHEN (c.id IS NULL) THEN 'PF'::text
            ELSE 'PJ'::text
        END
  ORDER BY (round(sum((EXTRACT(epoch FROM (b.end_datetime - b.start_datetime)) / 3600.0)) FILTER (WHERE (b.status = 'APPROVED'::sgec.booking_status)), 1)) DESC NULLS LAST;


--
-- Name: vw_user_bookings; Type: VIEW; Schema: sgec; Owner: -
--

CREATE VIEW sgec.vw_user_bookings AS
 SELECT b.user_id,
    b.id AS booking_id,
    s.name AS espaco,
    (b.start_datetime AT TIME ZONE sgec.fn_local_tz()) AS inicio,
    (b.end_datetime AT TIME ZONE sgec.fn_local_tz()) AS fim,
    b.status,
    b.rejection_reason AS motivo_recusa,
    ck.qr_token,
    b.created_at AS solicitado_em
   FROM ((sgec.bookings b
     JOIN sgec.spaces s ON ((s.id = b.space_id)))
     LEFT JOIN sgec.checkins ck ON ((ck.booking_id = b.id)));


--
-- Name: booking_status_history id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_status_history ALTER COLUMN id SET DEFAULT nextval('sgec.booking_status_history_id_seq'::regclass);


--
-- Name: bookings id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.bookings ALTER COLUMN id SET DEFAULT nextval('sgec.bookings_id_seq'::regclass);


--
-- Name: checkins id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.checkins ALTER COLUMN id SET DEFAULT nextval('sgec.checkins_id_seq'::regclass);


--
-- Name: companies id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.companies ALTER COLUMN id SET DEFAULT nextval('sgec.companies_id_seq'::regclass);


--
-- Name: equipment id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.equipment ALTER COLUMN id SET DEFAULT nextval('sgec.equipment_id_seq'::regclass);


--
-- Name: notifications id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.notifications ALTER COLUMN id SET DEFAULT nextval('sgec.notifications_id_seq'::regclass);


--
-- Name: space_availability id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_availability ALTER COLUMN id SET DEFAULT nextval('sgec.space_availability_id_seq'::regclass);


--
-- Name: space_blocks id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_blocks ALTER COLUMN id SET DEFAULT nextval('sgec.space_blocks_id_seq'::regclass);


--
-- Name: spaces id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.spaces ALTER COLUMN id SET DEFAULT nextval('sgec.spaces_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.users ALTER COLUMN id SET DEFAULT nextval('sgec.users_id_seq'::regclass);


--
-- Name: booking_equipment booking_equipment_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_equipment
    ADD CONSTRAINT booking_equipment_pkey PRIMARY KEY (booking_id, equipment_id);


--
-- Name: booking_status_history booking_status_history_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_status_history
    ADD CONSTRAINT booking_status_history_pkey PRIMARY KEY (id);


--
-- Name: bookings bookings_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.bookings
    ADD CONSTRAINT bookings_pkey PRIMARY KEY (id);


--
-- Name: checkins checkins_booking_id_key; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.checkins
    ADD CONSTRAINT checkins_booking_id_key UNIQUE (booking_id);


--
-- Name: checkins checkins_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.checkins
    ADD CONSTRAINT checkins_pkey PRIMARY KEY (id);


--
-- Name: checkins checkins_qr_token_key; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.checkins
    ADD CONSTRAINT checkins_qr_token_key UNIQUE (qr_token);


--
-- Name: companies companies_cnpj_key; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.companies
    ADD CONSTRAINT companies_cnpj_key UNIQUE (cnpj);


--
-- Name: companies companies_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.companies
    ADD CONSTRAINT companies_pkey PRIMARY KEY (id);


--
-- Name: equipment equipment_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.equipment
    ADD CONSTRAINT equipment_pkey PRIMARY KEY (id);


--
-- Name: space_availability ex_availability_no_overlap; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_availability
    ADD CONSTRAINT ex_availability_no_overlap EXCLUDE USING gist (space_id WITH =, day_of_week WITH =, tsrange(('2000-01-01'::date + start_time), ('2000-01-01'::date + end_time), '[)'::text) WITH &&);


--
-- Name: bookings ex_bookings_no_overlap; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.bookings
    ADD CONSTRAINT ex_bookings_no_overlap EXCLUDE USING gist (space_id WITH =, tstzrange(start_datetime, end_datetime, '[)'::text) WITH &&) WHERE ((status = ANY (ARRAY['PENDING'::sgec.booking_status, 'APPROVED'::sgec.booking_status])));


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: space_availability space_availability_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_availability
    ADD CONSTRAINT space_availability_pkey PRIMARY KEY (id);


--
-- Name: space_blocks space_blocks_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_blocks
    ADD CONSTRAINT space_blocks_pkey PRIMARY KEY (id);


--
-- Name: spaces spaces_name_key; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.spaces
    ADD CONSTRAINT spaces_name_key UNIQUE (name);


--
-- Name: spaces spaces_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.spaces
    ADD CONSTRAINT spaces_pkey PRIMARY KEY (id);


--
-- Name: equipment uq_equipment_space_name; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.equipment
    ADD CONSTRAINT uq_equipment_space_name UNIQUE (space_id, name);


--
-- Name: users users_cpf_key; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.users
    ADD CONSTRAINT users_cpf_key UNIQUE (cpf);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: ix_blocks_space_period; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_blocks_space_period ON sgec.space_blocks USING btree (space_id, start_datetime);


--
-- Name: ix_bookings_pending; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_bookings_pending ON sgec.bookings USING btree (created_at) WHERE (status = 'PENDING'::sgec.booking_status);


--
-- Name: ix_bookings_space_period; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_bookings_space_period ON sgec.bookings USING btree (space_id, start_datetime);


--
-- Name: ix_bookings_user; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_bookings_user ON sgec.bookings USING btree (user_id);


--
-- Name: ix_history_booking; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_history_booking ON sgec.booking_status_history USING btree (booking_id, changed_at);


--
-- Name: ix_notifications_unsent; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_notifications_unsent ON sgec.notifications USING btree (created_at) WHERE (sent_at IS NULL);


--
-- Name: ix_users_company; Type: INDEX; Schema: sgec; Owner: -
--

CREATE INDEX ix_users_company ON sgec.users USING btree (company_id);


--
-- Name: ux_users_email_lower; Type: INDEX; Schema: sgec; Owner: -
--

CREATE UNIQUE INDEX ux_users_email_lower ON sgec.users USING btree (lower((email)::text));


--
-- Name: bookings trg_bookings_after_status; Type: TRIGGER; Schema: sgec; Owner: -
--

CREATE TRIGGER trg_bookings_after_status AFTER INSERT OR UPDATE OF status ON sgec.bookings FOR EACH ROW EXECUTE FUNCTION sgec.fn_bookings_after_status();


--
-- Name: bookings trg_bookings_status_flow; Type: TRIGGER; Schema: sgec; Owner: -
--

CREATE TRIGGER trg_bookings_status_flow BEFORE UPDATE OF status ON sgec.bookings FOR EACH ROW EXECUTE FUNCTION sgec.fn_bookings_status_flow();


--
-- Name: bookings trg_bookings_validate; Type: TRIGGER; Schema: sgec; Owner: -
--

CREATE TRIGGER trg_bookings_validate BEFORE INSERT OR UPDATE OF space_id, user_id, start_datetime, end_datetime, attendees ON sgec.bookings FOR EACH ROW EXECUTE FUNCTION sgec.fn_bookings_validate();


--
-- Name: booking_equipment booking_equipment_booking_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_equipment
    ADD CONSTRAINT booking_equipment_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES sgec.bookings(id) ON DELETE CASCADE;


--
-- Name: booking_equipment booking_equipment_equipment_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_equipment
    ADD CONSTRAINT booking_equipment_equipment_id_fkey FOREIGN KEY (equipment_id) REFERENCES sgec.equipment(id);


--
-- Name: booking_status_history booking_status_history_booking_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_status_history
    ADD CONSTRAINT booking_status_history_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES sgec.bookings(id) ON DELETE CASCADE;


--
-- Name: booking_status_history booking_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.booking_status_history
    ADD CONSTRAINT booking_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES sgec.users(id);


--
-- Name: bookings bookings_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.bookings
    ADD CONSTRAINT bookings_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES sgec.users(id);


--
-- Name: bookings bookings_space_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.bookings
    ADD CONSTRAINT bookings_space_id_fkey FOREIGN KEY (space_id) REFERENCES sgec.spaces(id);


--
-- Name: bookings bookings_user_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.bookings
    ADD CONSTRAINT bookings_user_id_fkey FOREIGN KEY (user_id) REFERENCES sgec.users(id);


--
-- Name: checkins checkins_booking_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.checkins
    ADD CONSTRAINT checkins_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES sgec.bookings(id) ON DELETE CASCADE;


--
-- Name: checkins checkins_validated_by_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.checkins
    ADD CONSTRAINT checkins_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES sgec.users(id);


--
-- Name: equipment equipment_space_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.equipment
    ADD CONSTRAINT equipment_space_id_fkey FOREIGN KEY (space_id) REFERENCES sgec.spaces(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_booking_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.notifications
    ADD CONSTRAINT notifications_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES sgec.bookings(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES sgec.users(id) ON DELETE CASCADE;


--
-- Name: space_availability space_availability_space_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_availability
    ADD CONSTRAINT space_availability_space_id_fkey FOREIGN KEY (space_id) REFERENCES sgec.spaces(id) ON DELETE CASCADE;


--
-- Name: space_blocks space_blocks_created_by_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_blocks
    ADD CONSTRAINT space_blocks_created_by_fkey FOREIGN KEY (created_by) REFERENCES sgec.users(id);


--
-- Name: space_blocks space_blocks_space_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.space_blocks
    ADD CONSTRAINT space_blocks_space_id_fkey FOREIGN KEY (space_id) REFERENCES sgec.spaces(id) ON DELETE CASCADE;


--
-- Name: users users_company_id_fkey; Type: FK CONSTRAINT; Schema: sgec; Owner: -
--

ALTER TABLE ONLY sgec.users
    ADD CONSTRAINT users_company_id_fkey FOREIGN KEY (company_id) REFERENCES sgec.companies(id) ON DELETE SET NULL;


