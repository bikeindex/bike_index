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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: logged_searches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.logged_searches (
    id bigint NOT NULL,
    request_at timestamp without time zone,
    request_id uuid,
    log_line text,
    endpoint integer,
    stolenness integer,
    includes_query boolean DEFAULT false,
    page integer,
    duration_ms integer,
    query_items jsonb,
    ip_address character varying,
    latitude double precision,
    longitude double precision,
    organization_id bigint,
    user_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    serial_normalized character varying,
    street character varying,
    neighborhood character varying,
    city character varying,
    country_id bigint,
    processed boolean DEFAULT false,
    postal_code character varying,
    region_record_id bigint,
    region_string character varying,
    street_2 character varying
);


--
-- Name: logged_searches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.logged_searches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: logged_searches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.logged_searches_id_seq OWNED BY public.logged_searches.id;


--
-- Name: officer_lookups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.officer_lookups (
    id bigint NOT NULL,
    uuid uuid NOT NULL,
    organization_id bigint,
    user_id bigint,
    entry_method integer,
    bikebook_model_id character varying,
    search_text character varying,
    qr_host character varying,
    manufacturer_class character varying,
    answers jsonb,
    result_class character varying,
    mismatch boolean DEFAULT false NOT NULL,
    mismatch_reasons character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    no_label boolean DEFAULT false NOT NULL,
    region character varying,
    city character varying,
    serial_checked boolean DEFAULT false NOT NULL,
    stolen_match boolean DEFAULT false NOT NULL,
    sent_to_bikebook boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: officer_lookups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.officer_lookups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: officer_lookups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.officer_lookups_id_seq OWNED BY public.officer_lookups.id;


--
-- Name: organization_statuses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_statuses (
    id bigint NOT NULL,
    organization_id bigint,
    pos_kind integer,
    kind integer,
    organization_deleted_at timestamp without time zone,
    start_at timestamp without time zone,
    end_at timestamp without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: organization_statuses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_statuses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_statuses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_statuses_id_seq OWNED BY public.organization_statuses.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: strava_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.strava_requests (
    id bigint NOT NULL,
    user_id bigint,
    strava_integration_id bigint NOT NULL,
    request_type integer NOT NULL,
    parameters jsonb DEFAULT '{}'::jsonb,
    requested_at timestamp without time zone,
    response_status integer DEFAULT 0 NOT NULL,
    rate_limit jsonb,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    priority bigint NOT NULL,
    proxy_request boolean DEFAULT false NOT NULL
);


--
-- Name: strava_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.strava_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: strava_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.strava_requests_id_seq OWNED BY public.strava_requests.id;


--
-- Name: user_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_events (
    id bigint NOT NULL,
    kind integer,
    user_id bigint,
    organization_id bigint,
    bike_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: user_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_events_id_seq OWNED BY public.user_events.id;


--
-- Name: versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.versions (
    id bigint NOT NULL,
    item_type character varying NOT NULL,
    item_id bigint NOT NULL,
    event character varying NOT NULL,
    whodunnit character varying,
    object jsonb,
    object_changes jsonb,
    created_at timestamp without time zone
);


--
-- Name: versions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.versions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: versions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.versions_id_seq OWNED BY public.versions.id;


--
-- Name: logged_searches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.logged_searches ALTER COLUMN id SET DEFAULT nextval('public.logged_searches_id_seq'::regclass);


--
-- Name: officer_lookups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.officer_lookups ALTER COLUMN id SET DEFAULT nextval('public.officer_lookups_id_seq'::regclass);


--
-- Name: organization_statuses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_statuses ALTER COLUMN id SET DEFAULT nextval('public.organization_statuses_id_seq'::regclass);


--
-- Name: strava_requests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_requests ALTER COLUMN id SET DEFAULT nextval('public.strava_requests_id_seq'::regclass);


--
-- Name: user_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_events ALTER COLUMN id SET DEFAULT nextval('public.user_events_id_seq'::regclass);


--
-- Name: versions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.versions ALTER COLUMN id SET DEFAULT nextval('public.versions_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: logged_searches logged_searches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.logged_searches
    ADD CONSTRAINT logged_searches_pkey PRIMARY KEY (id);


--
-- Name: officer_lookups officer_lookups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.officer_lookups
    ADD CONSTRAINT officer_lookups_pkey PRIMARY KEY (id);


--
-- Name: organization_statuses organization_statuses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_statuses
    ADD CONSTRAINT organization_statuses_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: strava_requests strava_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_requests
    ADD CONSTRAINT strava_requests_pkey PRIMARY KEY (id);


--
-- Name: user_events user_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_events
    ADD CONSTRAINT user_events_pkey PRIMARY KEY (id);


--
-- Name: versions versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.versions
    ADD CONSTRAINT versions_pkey PRIMARY KEY (id);


--
-- Name: index_logged_searches_on_country_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_logged_searches_on_country_id ON public.logged_searches USING btree (country_id);


--
-- Name: index_logged_searches_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_logged_searches_on_organization_id ON public.logged_searches USING btree (organization_id);


--
-- Name: index_logged_searches_on_request_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_logged_searches_on_request_id ON public.logged_searches USING btree (request_id);


--
-- Name: index_logged_searches_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_logged_searches_on_user_id ON public.logged_searches USING btree (user_id);


--
-- Name: index_officer_lookups_on_bikebook_model_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_officer_lookups_on_bikebook_model_id ON public.officer_lookups USING btree (bikebook_model_id);


--
-- Name: index_officer_lookups_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_officer_lookups_on_created_at ON public.officer_lookups USING btree (created_at);


--
-- Name: index_officer_lookups_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_officer_lookups_on_organization_id ON public.officer_lookups USING btree (organization_id);


--
-- Name: index_officer_lookups_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_officer_lookups_on_user_id ON public.officer_lookups USING btree (user_id);


--
-- Name: index_officer_lookups_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_officer_lookups_on_uuid ON public.officer_lookups USING btree (uuid);


--
-- Name: index_organization_statuses_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_statuses_on_organization_id ON public.organization_statuses USING btree (organization_id);


--
-- Name: index_strava_requests_on_requested_at_with_rate_limit; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_strava_requests_on_requested_at_with_rate_limit ON public.strava_requests USING btree (requested_at DESC) WHERE (rate_limit IS NOT NULL);


--
-- Name: index_strava_requests_on_strava_integration_id_and_requested_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_strava_requests_on_strava_integration_id_and_requested_at ON public.strava_requests USING btree (strava_integration_id, requested_at);


--
-- Name: index_strava_requests_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_strava_requests_on_user_id ON public.strava_requests USING btree (user_id);


--
-- Name: index_strava_requests_pending_on_integration_id_request_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_strava_requests_pending_on_integration_id_request_type ON public.strava_requests USING btree (strava_integration_id, request_type) WHERE (response_status = 0);


--
-- Name: index_user_events_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_events_on_bike_id ON public.user_events USING btree (bike_id);


--
-- Name: index_user_events_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_events_on_created_at ON public.user_events USING btree (created_at);


--
-- Name: index_user_events_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_events_on_organization_id ON public.user_events USING btree (organization_id);


--
-- Name: index_user_events_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_events_on_user_id ON public.user_events USING btree (user_id);


--
-- Name: index_versions_on_item_type_and_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_versions_on_item_type_and_item_id ON public.versions USING btree (item_type, item_id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261216170000'),
('20261130120000'),
('20261017210000'),
('20261017200000'),
('20261017120000'),
('20260425121709'),
('20260318174948'),
('20260306001002'),
('20260303050228'),
('20260227165150'),
('20260208234737'),
('20240702144929'),
('20231209193453'),
('20231027173606'),
('20231027162602'),
('20231025160704');

