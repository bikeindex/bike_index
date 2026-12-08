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
-- Name: fuzzystrmatch; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS fuzzystrmatch WITH SCHEMA public;


--
-- Name: EXTENSION fuzzystrmatch; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION fuzzystrmatch IS 'determine similarities and distance between strings';


--
-- Name: pg_stat_statements; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_stat_statements WITH SCHEMA public;


--
-- Name: EXTENSION pg_stat_statements; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_stat_statements IS 'track planning and execution statistics of all SQL statements executed';


--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- Name: bikes_search_vector_update(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.bikes_search_vector_update() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.search_vector :=
    setweight(to_tsvector('simple', coalesce(NEW.serial_number, '')), 'A') ||
    setweight(to_tsvector('simple', coalesce(NEW.cached_data, '')), 'B') ||
    setweight(to_tsvector('simple', coalesce(NEW.all_description, '')), 'C');
  RETURN NEW;
END
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: action_mailbox_inbound_emails; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_mailbox_inbound_emails (
    id bigint NOT NULL,
    status integer DEFAULT 0 NOT NULL,
    message_id character varying NOT NULL,
    message_checksum character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: action_mailbox_inbound_emails_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.action_mailbox_inbound_emails_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: action_mailbox_inbound_emails_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.action_mailbox_inbound_emails_id_seq OWNED BY public.action_mailbox_inbound_emails.id;


--
-- Name: action_text_rich_texts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_text_rich_texts (
    id bigint NOT NULL,
    name character varying NOT NULL,
    body text,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: action_text_rich_texts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.action_text_rich_texts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: action_text_rich_texts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.action_text_rich_texts_id_seq OWNED BY public.action_text_rich_texts.id;


--
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    key character varying NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    metadata text,
    service_name character varying NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    created_at timestamp(6) without time zone NOT NULL,
    binx_data jsonb
);


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL
);


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


--
-- Name: address_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.address_records (
    id bigint NOT NULL,
    user_id bigint,
    country_id bigint,
    region_record_id bigint,
    region_string character varying,
    street character varying,
    city character varying,
    neighborhood character varying,
    postal_code character varying,
    latitude double precision,
    longitude double precision,
    kind integer,
    publicly_visible_attribute integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    bike_id bigint,
    street_2 character varying,
    organization_id bigint
);


--
-- Name: address_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.address_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: address_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.address_records_id_seq OWNED BY public.address_records.id;


--
-- Name: ads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ads (
    id integer NOT NULL,
    title character varying(255),
    body text,
    image character varying(255),
    target_url text,
    organization_id integer,
    live boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: ads_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ads_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ads_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ads_id_seq OWNED BY public.ads.id;


--
-- Name: alert_images; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alert_images (
    id integer NOT NULL,
    stolen_record_id integer NOT NULL,
    image character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: alert_images_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alert_images_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alert_images_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alert_images_id_seq OWNED BY public.alert_images.id;


--
-- Name: ambassador_task_assignments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ambassador_task_assignments (
    id integer NOT NULL,
    user_id integer NOT NULL,
    ambassador_task_id integer NOT NULL,
    completed_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: ambassador_task_assignments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ambassador_task_assignments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ambassador_task_assignments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ambassador_task_assignments_id_seq OWNED BY public.ambassador_task_assignments.id;


--
-- Name: ambassador_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ambassador_tasks (
    id integer NOT NULL,
    description character varying DEFAULT ''::character varying NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    title character varying DEFAULT ''::character varying NOT NULL
);


--
-- Name: ambassador_tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ambassador_tasks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ambassador_tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ambassador_tasks_id_seq OWNED BY public.ambassador_tasks.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: b_params; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.b_params (
    id integer NOT NULL,
    bike_title character varying(255),
    creator_id integer,
    created_bike_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    bike_errors text,
    image character varying(255),
    image_tmp character varying(255),
    image_processed boolean DEFAULT false,
    id_token text,
    origin character varying,
    organization_id integer,
    email character varying,
    params jsonb,
    doorkeeper_app_id bigint
);


--
-- Name: b_params_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.b_params_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: b_params_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.b_params_id_seq OWNED BY public.b_params.id;


--
-- Name: bike_organization_notes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bike_organization_notes (
    id bigint NOT NULL,
    body text,
    user_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    bike_id bigint NOT NULL,
    organization_id bigint NOT NULL
);


--
-- Name: bike_organization_notes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bike_organization_notes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bike_organization_notes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bike_organization_notes_id_seq OWNED BY public.bike_organization_notes.id;


--
-- Name: bike_organizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bike_organizations (
    id integer NOT NULL,
    bike_id integer,
    organization_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    deleted_at timestamp without time zone,
    can_not_edit_claimed boolean DEFAULT false NOT NULL
);


--
-- Name: bike_organizations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bike_organizations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bike_organizations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bike_organizations_id_seq OWNED BY public.bike_organizations.id;


--
-- Name: bike_sticker_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bike_sticker_batches (
    id integer NOT NULL,
    user_id integer,
    organization_id integer,
    notes text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    code_number_length integer,
    prefix character varying
);


--
-- Name: bike_sticker_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bike_sticker_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bike_sticker_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bike_sticker_batches_id_seq OWNED BY public.bike_sticker_batches.id;


--
-- Name: bike_sticker_updates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bike_sticker_updates (
    id bigint NOT NULL,
    bike_sticker_id bigint,
    bike_id bigint,
    user_id bigint,
    organization_id bigint,
    export_id bigint,
    kind integer,
    creator_kind integer,
    organization_kind integer,
    update_number integer,
    failed_claim_errors text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    bulk_import_id bigint
);


--
-- Name: bike_sticker_updates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bike_sticker_updates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bike_sticker_updates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bike_sticker_updates_id_seq OWNED BY public.bike_sticker_updates.id;


--
-- Name: bike_stickers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bike_stickers (
    id integer NOT NULL,
    kind integer DEFAULT 0,
    code character varying,
    bike_id integer,
    organization_id integer,
    user_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    claimed_at timestamp without time zone,
    previous_bike_id integer,
    bike_sticker_batch_id integer,
    code_integer bigint,
    code_prefix character varying,
    secondary_organization_id bigint,
    code_number_length integer
);


--
-- Name: bike_stickers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bike_stickers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bike_stickers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bike_stickers_id_seq OWNED BY public.bike_stickers.id;


--
-- Name: bike_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bike_versions (
    id bigint NOT NULL,
    owner_id bigint,
    bike_id bigint,
    paint_id bigint,
    primary_frame_color_id bigint,
    secondary_frame_color_id bigint,
    tertiary_frame_color_id bigint,
    front_wheel_size_id bigint,
    rear_wheel_size_id bigint,
    rear_gear_type_id bigint,
    front_gear_type_id bigint,
    manufacturer_id bigint,
    manufacturer_other character varying,
    mnfg_name character varying,
    extra_registration_number character varying,
    name character varying,
    description text,
    frame_model text,
    year integer,
    frame_size character varying,
    frame_size_unit character varying,
    frame_size_number double precision,
    rear_tire_narrow boolean,
    front_tire_narrow boolean,
    number_of_seats integer,
    belt_drive boolean,
    coaster_brake boolean,
    frame_material integer,
    handlebar_type integer,
    cycle_type integer,
    propulsion_type integer,
    cached_data text,
    thumb_path text,
    video_embed text,
    listing_order integer,
    visibility integer DEFAULT 0,
    status integer DEFAULT 0,
    deleted_at timestamp without time zone,
    start_at timestamp without time zone,
    end_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    primary_activity_id bigint
);


--
-- Name: bike_versions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bike_versions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bike_versions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bike_versions_id_seq OWNED BY public.bike_versions.id;


--
-- Name: bikebook_models; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bikebook_models (
    id bigint NOT NULL,
    catalog_id character varying NOT NULL,
    manufacturer_id bigint NOT NULL,
    name character varying NOT NULL,
    model_slug character varying NOT NULL,
    first_year integer NOT NULL,
    final_year integer,
    markets character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    deleted_at timestamp(6) without time zone,
    data jsonb,
    data_file character varying
);


--
-- Name: bikebook_models_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bikebook_models_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bikebook_models_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bikebook_models_id_seq OWNED BY public.bikebook_models.id;


--
-- Name: bikes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bikes (
    id integer NOT NULL,
    name character varying(255),
    serial_number character varying(255) NOT NULL,
    frame_model text,
    manufacturer_id integer,
    rear_tire_narrow boolean DEFAULT true,
    number_of_seats integer,
    creation_organization_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    manufacturer_other character varying(255),
    cached_data text,
    description text,
    owner_email text,
    thumb_path text,
    video_embed text,
    year integer,
    creator_id integer,
    front_tire_narrow boolean,
    primary_frame_color_id integer,
    secondary_frame_color_id integer,
    tertiary_frame_color_id integer,
    front_wheel_size_id integer,
    rear_wheel_size_id integer,
    rear_gear_type_id integer,
    front_gear_type_id integer,
    extra_registration_number character varying(255),
    belt_drive boolean DEFAULT false NOT NULL,
    coaster_brake boolean DEFAULT false NOT NULL,
    frame_size character varying(255),
    frame_size_unit character varying(255),
    pdf character varying(255),
    paint_id integer,
    example boolean DEFAULT false NOT NULL,
    serial_normalized character varying(255),
    stock_photo_url character varying(255),
    current_stolen_record_id integer,
    listing_order integer,
    all_description text,
    mnfg_name character varying(255),
    user_hidden boolean DEFAULT false NOT NULL,
    frame_size_number double precision,
    updator_id integer,
    is_for_sale boolean DEFAULT false NOT NULL,
    made_without_serial boolean DEFAULT false NOT NULL,
    frame_material integer,
    handlebar_type integer,
    cycle_type integer DEFAULT 0,
    propulsion_type integer DEFAULT 0,
    deleted_at timestamp without time zone,
    latitude double precision,
    longitude double precision,
    status integer DEFAULT 0,
    address_set_manually boolean DEFAULT false,
    is_phone boolean DEFAULT false,
    current_impound_record_id bigint,
    current_ownership_id bigint,
    updated_by_user_at timestamp without time zone,
    occurred_at timestamp without time zone,
    serial_normalized_no_space character varying,
    credibility_score integer,
    likely_spam boolean DEFAULT false,
    serial_segments_migrated_at timestamp without time zone,
    model_audit_id bigint,
    primary_activity_id bigint,
    address_record_id bigint,
    search_vector tsvector
);


--
-- Name: bikes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bikes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bikes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bikes_id_seq OWNED BY public.bikes.id;


--
-- Name: blog_content_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blog_content_tags (
    id bigint NOT NULL,
    blog_id bigint,
    content_tag_id bigint,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: blog_content_tags_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blog_content_tags_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blog_content_tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blog_content_tags_id_seq OWNED BY public.blog_content_tags.id;


--
-- Name: blogs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blogs (
    id integer NOT NULL,
    title text,
    title_slug character varying(255),
    body text,
    body_abbr text,
    user_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    published_at timestamp without time zone,
    published boolean,
    old_title_slug character varying(255),
    description_abbr text,
    is_listicle boolean DEFAULT false NOT NULL,
    index_image text,
    index_image_id integer,
    index_image_lg text,
    language integer DEFAULT 0 NOT NULL,
    canonical_url character varying,
    is_info boolean DEFAULT false,
    secondary_title text,
    kind integer DEFAULT 0
);


--
-- Name: blogs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blogs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blogs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blogs_id_seq OWNED BY public.blogs.id;


--
-- Name: bug_report_replies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bug_report_replies (
    id bigint NOT NULL,
    bug_report_id bigint NOT NULL,
    kind integer DEFAULT 0 NOT NULL,
    email text,
    from_name text,
    body text,
    message_id text,
    notification_id bigint,
    inbound_email_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: bug_report_replies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bug_report_replies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bug_report_replies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bug_report_replies_id_seq OWNED BY public.bug_report_replies.id;


--
-- Name: bug_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bug_reports (
    id bigint NOT NULL,
    user_id bigint,
    email text,
    subject text,
    body text,
    is_member boolean DEFAULT false NOT NULL,
    is_invoiced_organization boolean DEFAULT false NOT NULL,
    is_invoiced_organization_staff boolean DEFAULT false NOT NULL,
    github_pull_request integer,
    tags text[] DEFAULT '{}'::text[] NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    received_at timestamp(6) without time zone,
    from_name text,
    inbound_email_id bigint,
    status integer DEFAULT 0 NOT NULL,
    receiver text,
    message_id text,
    feedback_id bigint
);


--
-- Name: bug_reports_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bug_reports_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bug_reports_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bug_reports_id_seq OWNED BY public.bug_reports.id;


--
-- Name: bulk_imports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bulk_imports (
    id integer NOT NULL,
    organization_id integer,
    user_id integer,
    file text,
    progress integer DEFAULT 0,
    no_notify boolean DEFAULT false,
    import_errors json DEFAULT '{}'::json,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    is_ascend boolean DEFAULT false,
    file_cleaned boolean DEFAULT false,
    kind integer,
    data jsonb
);


--
-- Name: bulk_imports_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bulk_imports_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bulk_imports_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bulk_imports_id_seq OWNED BY public.bulk_imports.id;


--
-- Name: cgroups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cgroups (
    id integer NOT NULL,
    name character varying(255),
    slug character varying(255),
    description character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    priority integer DEFAULT 1
);


--
-- Name: cgroups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cgroups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cgroups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cgroups_id_seq OWNED BY public.cgroups.id;


--
-- Name: colors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.colors (
    id integer NOT NULL,
    name character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    priority integer,
    display character varying(255)
);


--
-- Name: colors_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.colors_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: colors_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.colors_id_seq OWNED BY public.colors.id;


--
-- Name: components; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.components (
    id integer NOT NULL,
    component_model character varying(255),
    year integer,
    description text,
    manufacturer_id integer,
    ctype_id integer,
    ctype_other character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    bike_id integer,
    front boolean,
    rear boolean,
    manufacturer_other character varying(255),
    serial_number character varying(255),
    is_stock boolean DEFAULT false NOT NULL,
    bike_version_id bigint,
    mnfg_name character varying
);


--
-- Name: components_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.components_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: components_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.components_id_seq OWNED BY public.components.id;


--
-- Name: content_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_tags (
    id bigint NOT NULL,
    name character varying,
    slug character varying,
    description text,
    priority integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: content_tags_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.content_tags_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: content_tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.content_tags_id_seq OWNED BY public.content_tags.id;


--
-- Name: countries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.countries (
    id integer NOT NULL,
    name character varying(255),
    iso character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: countries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.countries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: countries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.countries_id_seq OWNED BY public.countries.id;


--
-- Name: ctypes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ctypes (
    id integer NOT NULL,
    name character varying(255),
    slug character varying(255),
    secondary_name character varying(255),
    image character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    has_multiple boolean DEFAULT false NOT NULL,
    cgroup_id integer
);


--
-- Name: ctypes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ctypes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ctypes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ctypes_id_seq OWNED BY public.ctypes.id;


--
-- Name: customer_contacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.customer_contacts (
    id integer NOT NULL,
    user_id integer,
    user_email character varying(255),
    creator_id integer,
    creator_email character varying(255),
    title character varying(255),
    body text,
    bike_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    info_hash jsonb DEFAULT '{}'::jsonb,
    kind integer DEFAULT 0 NOT NULL
);


--
-- Name: customer_contacts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.customer_contacts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: customer_contacts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.customer_contacts_id_seq OWNED BY public.customer_contacts.id;


--
-- Name: duplicate_bike_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.duplicate_bike_groups (
    id integer NOT NULL,
    ignore boolean DEFAULT false NOT NULL,
    added_bike_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: duplicate_bike_groups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.duplicate_bike_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: duplicate_bike_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.duplicate_bike_groups_id_seq OWNED BY public.duplicate_bike_groups.id;


--
-- Name: education_course_acknowledgments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.education_course_acknowledgments (
    id bigint NOT NULL,
    education_course_id bigint,
    b_param_id bigint,
    bike_id bigint,
    user_id bigint,
    owner_email character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    acknowledged_at timestamp(6) without time zone
);


--
-- Name: education_course_acknowledgments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.education_course_acknowledgments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: education_course_acknowledgments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.education_course_acknowledgments_id_seq OWNED BY public.education_course_acknowledgments.id;


--
-- Name: education_course_pages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.education_course_pages (
    id bigint NOT NULL,
    education_course_id bigint NOT NULL,
    title character varying,
    subtitle text,
    body text,
    listing_order integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    organization_specific boolean DEFAULT false NOT NULL,
    heading character varying
);


--
-- Name: education_course_pages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.education_course_pages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: education_course_pages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.education_course_pages_id_seq OWNED BY public.education_course_pages.id;


--
-- Name: education_courses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.education_courses (
    id bigint NOT NULL,
    organization_id bigint,
    start_at timestamp(6) without time zone,
    end_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    faq_url character varying,
    acknowledgment_text text,
    deleted_at timestamp(6) without time zone
);


--
-- Name: education_courses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.education_courses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: education_courses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.education_courses_id_seq OWNED BY public.education_courses.id;


--
-- Name: email_bans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_bans (
    id bigint NOT NULL,
    user_id bigint,
    start_at timestamp(6) without time zone,
    end_at timestamp(6) without time zone,
    reason integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_email_id bigint
);


--
-- Name: email_bans_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.email_bans_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: email_bans_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.email_bans_id_seq OWNED BY public.email_bans.id;


--
-- Name: email_domains; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_domains (
    id bigint NOT NULL,
    domain character varying,
    creator_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    deleted_at timestamp(6) without time zone,
    status integer DEFAULT 0,
    user_count integer,
    status_changed_at timestamp(6) without time zone,
    data jsonb
);


--
-- Name: email_domains_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.email_domains_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: email_domains_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.email_domains_id_seq OWNED BY public.email_domains.id;


--
-- Name: exchange_rates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exchange_rates (
    id bigint NOT NULL,
    "from" character varying NOT NULL,
    "to" character varying NOT NULL,
    rate double precision NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: exchange_rates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.exchange_rates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: exchange_rates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.exchange_rates_id_seq OWNED BY public.exchange_rates.id;


--
-- Name: exports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exports (
    id integer NOT NULL,
    organization_id integer,
    user_id integer,
    file text,
    file_format integer DEFAULT 0,
    kind integer DEFAULT 0,
    progress integer DEFAULT 0,
    rows integer,
    options jsonb DEFAULT '{}'::jsonb,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    deleted_at timestamp(6) without time zone
);


--
-- Name: exports_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.exports_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: exports_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.exports_id_seq OWNED BY public.exports.id;


--
-- Name: external_registry_bikes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.external_registry_bikes (
    id integer NOT NULL,
    type character varying NOT NULL,
    country_id integer NOT NULL,
    serial_number character varying NOT NULL,
    serial_normalized character varying NOT NULL,
    external_id character varying NOT NULL,
    extra_registration_number character varying,
    date_stolen timestamp without time zone,
    category character varying,
    cycle_type character varying,
    description character varying,
    frame_colors character varying,
    frame_model character varying,
    location_found character varying,
    mnfg_name character varying,
    info_hash jsonb DEFAULT '{}'::jsonb,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    status integer,
    external_updated_at timestamp without time zone
);


--
-- Name: external_registry_bikes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.external_registry_bikes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: external_registry_bikes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.external_registry_bikes_id_seq OWNED BY public.external_registry_bikes.id;


--
-- Name: external_registry_credentials; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.external_registry_credentials (
    id integer NOT NULL,
    type character varying NOT NULL,
    app_id character varying,
    access_token character varying,
    access_token_expires_at timestamp without time zone,
    refresh_token character varying,
    info_hash jsonb DEFAULT '{}'::jsonb,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: external_registry_credentials_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.external_registry_credentials_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: external_registry_credentials_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.external_registry_credentials_id_seq OWNED BY public.external_registry_credentials.id;


--
-- Name: feedbacks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feedbacks (
    id integer NOT NULL,
    name character varying(255),
    email character varying(255),
    title character varying(255),
    body text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    feedback_type character varying(255),
    user_id integer,
    feedback_hash jsonb,
    kind integer,
    mailchimp_datum_id bigint
);


--
-- Name: feedbacks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.feedbacks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: feedbacks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.feedbacks_id_seq OWNED BY public.feedbacks.id;


--
-- Name: flipper_features; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.flipper_features (
    id integer NOT NULL,
    key character varying NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: flipper_features_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.flipper_features_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: flipper_features_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.flipper_features_id_seq OWNED BY public.flipper_features.id;


--
-- Name: flipper_gates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.flipper_gates (
    id integer NOT NULL,
    feature_key character varying NOT NULL,
    key character varying NOT NULL,
    value text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: flipper_gates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.flipper_gates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: flipper_gates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.flipper_gates_id_seq OWNED BY public.flipper_gates.id;


--
-- Name: front_gear_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.front_gear_types (
    id integer NOT NULL,
    name character varying(255),
    count integer,
    internal boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    standard boolean,
    slug character varying(255)
);


--
-- Name: front_gear_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.front_gear_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: front_gear_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.front_gear_types_id_seq OWNED BY public.front_gear_types.id;


--
-- Name: graduated_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.graduated_notifications (
    id bigint NOT NULL,
    organization_id bigint,
    bike_id bigint,
    bike_organization_id bigint,
    user_id bigint,
    primary_bike_id bigint,
    primary_notification_id bigint,
    processed_at timestamp without time zone,
    marked_remaining_link_token text,
    marked_remaining_at timestamp without time zone,
    status integer DEFAULT 0,
    email character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    not_most_recent boolean DEFAULT false,
    marked_remaining_by_id bigint
);


--
-- Name: graduated_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.graduated_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: graduated_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.graduated_notifications_id_seq OWNED BY public.graduated_notifications.id;


--
-- Name: hot_sheet_configurations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.hot_sheet_configurations (
    id bigint NOT NULL,
    organization_id bigint,
    send_seconds_past_midnight integer,
    timezone_str character varying,
    search_radius_miles double precision,
    is_on boolean DEFAULT false,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: hot_sheet_configurations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.hot_sheet_configurations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: hot_sheet_configurations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.hot_sheet_configurations_id_seq OWNED BY public.hot_sheet_configurations.id;


--
-- Name: hot_sheets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.hot_sheets (
    id bigint NOT NULL,
    organization_id bigint,
    stolen_record_ids jsonb,
    recipient_ids jsonb,
    sheet_date date,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    delivery_status integer DEFAULT 0,
    delivery_error character varying,
    message_id character varying
);


--
-- Name: hot_sheets_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.hot_sheets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: hot_sheets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.hot_sheets_id_seq OWNED BY public.hot_sheets.id;


--
-- Name: impound_claims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.impound_claims (
    id bigint NOT NULL,
    impound_record_id bigint,
    organization_id bigint,
    stolen_record_id bigint,
    bike_submitting_id bigint,
    bike_claimed_id bigint,
    user_id bigint,
    message text,
    status integer,
    submitted_at timestamp without time zone,
    resolved_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    response_message text
);


--
-- Name: impound_claims_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.impound_claims_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: impound_claims_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.impound_claims_id_seq OWNED BY public.impound_claims.id;


--
-- Name: impound_configurations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.impound_configurations (
    id bigint NOT NULL,
    organization_id bigint,
    public_view boolean DEFAULT false,
    bulk_import_view boolean DEFAULT false,
    display_id_next_integer integer,
    display_id_prefix character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    email character varying,
    expiration_period_days integer
);


--
-- Name: impound_configurations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.impound_configurations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: impound_configurations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.impound_configurations_id_seq OWNED BY public.impound_configurations.id;


--
-- Name: impound_record_updates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.impound_record_updates (
    id bigint NOT NULL,
    impound_record_id bigint,
    user_id bigint,
    location_id bigint,
    kind integer,
    notes text,
    transfer_email character varying,
    processed boolean DEFAULT false,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    impound_claim_id bigint
);


--
-- Name: impound_record_updates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.impound_record_updates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: impound_record_updates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.impound_record_updates_id_seq OWNED BY public.impound_record_updates.id;


--
-- Name: impound_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.impound_records (
    id integer NOT NULL,
    bike_id integer,
    user_id integer,
    organization_id integer,
    resolved_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    display_id_integer bigint,
    status integer DEFAULT 0,
    location_id bigint,
    impounded_at timestamp without time zone,
    display_id character varying,
    display_id_prefix character varying,
    impounded_description text,
    unregistered_bike boolean DEFAULT false,
    address_record_id bigint,
    impounded_from_address_record_id bigint
);


--
-- Name: impound_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.impound_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: impound_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.impound_records_id_seq OWNED BY public.impound_records.id;


--
-- Name: invoice_organization_features; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invoice_organization_features (
    id integer NOT NULL,
    invoice_id integer,
    organization_feature_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: invoice_organization_features_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.invoice_organization_features_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: invoice_organization_features_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.invoice_organization_features_id_seq OWNED BY public.invoice_organization_features.id;


--
-- Name: invoices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invoices (
    id integer NOT NULL,
    organization_id integer,
    first_invoice_id integer,
    is_active boolean DEFAULT false NOT NULL,
    force_active boolean DEFAULT false NOT NULL,
    subscription_start_at timestamp without time zone,
    subscription_end_at timestamp without time zone,
    amount_due_cents integer,
    amount_paid_cents integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    notes text,
    child_enabled_feature_slugs jsonb,
    is_endless boolean DEFAULT false,
    currency_enum integer
);


--
-- Name: invoices_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.invoices_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: invoices_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.invoices_id_seq OWNED BY public.invoices.id;


--
-- Name: listicles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.listicles (
    id integer NOT NULL,
    list_order integer,
    body text,
    blog_id integer,
    image character varying(255),
    title text,
    body_html text,
    image_width integer,
    image_height integer,
    image_credits text,
    image_credits_html text,
    crop_top_offset integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: listicles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.listicles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: listicles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.listicles_id_seq OWNED BY public.listicles.id;


--
-- Name: locations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.locations (
    id integer NOT NULL,
    organization_id integer,
    phone character varying(255),
    email character varying(255),
    name character varying(255),
    latitude double precision,
    longitude double precision,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    deleted_at timestamp without time zone,
    shown boolean DEFAULT false,
    not_publicly_visible boolean DEFAULT false,
    impound_location boolean DEFAULT false,
    default_impound_location boolean DEFAULT false,
    address_record_id bigint
);


--
-- Name: locations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.locations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: locations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.locations_id_seq OWNED BY public.locations.id;


--
-- Name: lock_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lock_types (
    id integer NOT NULL,
    name character varying(255),
    slug character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: lock_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.lock_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: lock_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.lock_types_id_seq OWNED BY public.lock_types.id;


--
-- Name: locks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.locks (
    id integer NOT NULL,
    lock_type_id integer DEFAULT 1,
    has_key boolean DEFAULT true,
    has_combination boolean,
    combination character varying(255),
    key_serial character varying(255),
    manufacturer_id integer,
    manufacturer_other character varying(255),
    user_id integer,
    lock_model character varying(255),
    notes text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: locks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.locks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: locks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.locks_id_seq OWNED BY public.locks.id;


--
-- Name: mail_snippets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mail_snippets (
    id integer NOT NULL,
    is_enabled boolean DEFAULT false NOT NULL,
    body text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    organization_id integer,
    kind integer DEFAULT 0,
    subject text,
    doorkeeper_app_id bigint
);


--
-- Name: mail_snippets_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.mail_snippets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: mail_snippets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.mail_snippets_id_seq OWNED BY public.mail_snippets.id;


--
-- Name: mailchimp_data; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mailchimp_data (
    id bigint NOT NULL,
    user_id bigint,
    user_deleted_at timestamp without time zone,
    email character varying,
    status integer,
    data jsonb,
    mailchimp_updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: mailchimp_data_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.mailchimp_data_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: mailchimp_data_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.mailchimp_data_id_seq OWNED BY public.mailchimp_data.id;


--
-- Name: mailchimp_values; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mailchimp_values (
    id bigint NOT NULL,
    list integer,
    kind integer,
    name character varying,
    slug character varying,
    mailchimp_id character varying,
    data jsonb,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: mailchimp_values_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.mailchimp_values_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: mailchimp_values_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.mailchimp_values_id_seq OWNED BY public.mailchimp_values.id;


--
-- Name: manufacturers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.manufacturers (
    id integer NOT NULL,
    name character varying(255),
    slug character varying(255),
    website character varying(255),
    frame_maker boolean,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    total_years_active character varying(255),
    notes text,
    open_year integer,
    close_year integer,
    logo character varying(255),
    description text,
    logo_source character varying(255),
    twitter_name character varying,
    priority integer,
    motorized_only boolean DEFAULT false,
    secondary_slug character varying,
    previous_slugs character varying[] DEFAULT '{}'::character varying[] NOT NULL
);


--
-- Name: manufacturers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.manufacturers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: manufacturers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.manufacturers_id_seq OWNED BY public.manufacturers.id;


--
-- Name: marketplace_listings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.marketplace_listings (
    id bigint NOT NULL,
    seller_id bigint,
    buyer_id bigint,
    item_type character varying,
    item_id bigint,
    address_record_id bigint,
    latitude double precision,
    longitude double precision,
    published_at timestamp(6) without time zone,
    end_at timestamp(6) without time zone,
    currency_enum integer,
    amount_cents integer,
    status integer,
    condition integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    price_negotiable boolean DEFAULT false,
    description text,
    sale_id bigint,
    seller_member boolean DEFAULT false NOT NULL
);


--
-- Name: marketplace_listings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.marketplace_listings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: marketplace_listings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.marketplace_listings_id_seq OWNED BY public.marketplace_listings.id;


--
-- Name: marketplace_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.marketplace_messages (
    id bigint NOT NULL,
    marketplace_listing_id bigint,
    initial_record_id bigint,
    sender_id bigint,
    receiver_id bigint,
    subject text,
    body text,
    kind integer,
    messages_prior_count integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    blocked boolean DEFAULT false NOT NULL
);


--
-- Name: marketplace_messages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.marketplace_messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: marketplace_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.marketplace_messages_id_seq OWNED BY public.marketplace_messages.id;


--
-- Name: memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.memberships (
    id bigint NOT NULL,
    user_id bigint,
    level integer,
    status integer,
    start_at timestamp(6) without time zone,
    end_at timestamp(6) without time zone,
    creator_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: memberships_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.memberships_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: memberships_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.memberships_id_seq OWNED BY public.memberships.id;


--
-- Name: model_attestations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.model_attestations (
    id bigint NOT NULL,
    model_audit_id bigint,
    kind integer,
    user_id bigint,
    organization_id bigint,
    replaced boolean DEFAULT false,
    url text,
    info text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    file character varying,
    certification_type character varying
);


--
-- Name: model_attestations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.model_attestations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: model_attestations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.model_attestations_id_seq OWNED BY public.model_attestations.id;


--
-- Name: model_audits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.model_audits (
    id bigint NOT NULL,
    propulsion_type integer,
    cycle_type integer,
    manufacturer_id bigint,
    manufacturer_other character varying,
    mnfg_name character varying,
    frame_model character varying,
    certification_status integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    bikes_count integer
);


--
-- Name: model_audits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.model_audits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: model_audits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.model_audits_id_seq OWNED BY public.model_audits.id;


--
-- Name: normalized_serial_segments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.normalized_serial_segments (
    id integer NOT NULL,
    segment character varying(255),
    bike_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    duplicate_bike_group_id integer
);


--
-- Name: normalized_serial_segments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.normalized_serial_segments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: normalized_serial_segments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.normalized_serial_segments_id_seq OWNED BY public.normalized_serial_segments.id;


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id bigint NOT NULL,
    user_id bigint,
    kind integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    notifiable_type character varying,
    notifiable_id bigint,
    message_channel integer DEFAULT 0,
    twilio_sid text,
    bike_id bigint,
    message_channel_target character varying,
    delivery_status integer,
    delivery_error character varying,
    message_id character varying
);


--
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;


--
-- Name: oauth_access_grants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oauth_access_grants (
    id integer NOT NULL,
    resource_owner_id integer NOT NULL,
    application_id integer NOT NULL,
    token character varying(255) NOT NULL,
    expires_in integer NOT NULL,
    redirect_uri text NOT NULL,
    created_at timestamp without time zone NOT NULL,
    revoked_at timestamp without time zone,
    scopes character varying(255),
    code_challenge character varying,
    code_challenge_method character varying
);


--
-- Name: oauth_access_grants_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oauth_access_grants_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oauth_access_grants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oauth_access_grants_id_seq OWNED BY public.oauth_access_grants.id;


--
-- Name: oauth_access_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oauth_access_tokens (
    id integer NOT NULL,
    resource_owner_id integer,
    application_id integer,
    token character varying(255) NOT NULL,
    refresh_token character varying(255),
    expires_in integer,
    revoked_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    scopes character varying(255)
);


--
-- Name: oauth_access_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oauth_access_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oauth_access_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oauth_access_tokens_id_seq OWNED BY public.oauth_access_tokens.id;


--
-- Name: oauth_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oauth_applications (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    uid character varying(255) NOT NULL,
    secret character varying(255) NOT NULL,
    redirect_uri text NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    owner_id integer,
    owner_type character varying(255),
    is_internal boolean DEFAULT false NOT NULL,
    can_send_stolen_notifications boolean DEFAULT false NOT NULL,
    scopes character varying(255) DEFAULT ''::character varying NOT NULL,
    confidential boolean DEFAULT false NOT NULL,
    ownerships_count integer DEFAULT 0 NOT NULL
);


--
-- Name: oauth_applications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oauth_applications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oauth_applications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oauth_applications_id_seq OWNED BY public.oauth_applications.id;


--
-- Name: organization_features; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_features (
    id integer NOT NULL,
    kind integer DEFAULT 0,
    amount_cents integer,
    name character varying,
    description text,
    details_link character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    feature_slugs text[] DEFAULT '{}'::text[],
    currency_enum integer
);


--
-- Name: organization_features_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_features_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_features_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_features_id_seq OWNED BY public.organization_features.id;


--
-- Name: organization_landing_pages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_landing_pages (
    id bigint NOT NULL,
    organization_id bigint NOT NULL,
    body text,
    enabled boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: organization_landing_pages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_landing_pages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_landing_pages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_landing_pages_id_seq OWNED BY public.organization_landing_pages.id;


--
-- Name: organization_manufacturers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_manufacturers (
    id bigint NOT NULL,
    manufacturer_id bigint,
    organization_id bigint,
    can_view_counts boolean DEFAULT false,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: organization_manufacturers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_manufacturers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_manufacturers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_manufacturers_id_seq OWNED BY public.organization_manufacturers.id;


--
-- Name: organization_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_messages (
    id bigint NOT NULL,
    bike_id bigint NOT NULL,
    organization_id bigint NOT NULL,
    sender_id bigint NOT NULL,
    receiver_id bigint,
    receiver_email character varying,
    message text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: organization_messages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_messages_id_seq OWNED BY public.organization_messages.id;


--
-- Name: organization_model_audits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_model_audits (
    id bigint NOT NULL,
    model_audit_id bigint,
    organization_id bigint,
    certification_status integer,
    bikes_count integer DEFAULT 0,
    last_bike_created_at timestamp without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: organization_model_audits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_model_audits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_model_audits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_model_audits_id_seq OWNED BY public.organization_model_audits.id;


--
-- Name: organization_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_roles (
    id integer NOT NULL,
    organization_id integer NOT NULL,
    user_id integer,
    invited_email character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    deleted_at timestamp without time zone,
    sender_id integer,
    claimed_at timestamp without time zone,
    email_invitation_sent_at timestamp without time zone,
    created_by_magic_link boolean DEFAULT false,
    hot_sheet_notification integer DEFAULT 0,
    role integer,
    priority integer DEFAULT 0 NOT NULL
);


--
-- Name: organization_roles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_roles_id_seq OWNED BY public.organization_roles.id;


--
-- Name: organization_saml_configurations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_saml_configurations (
    id bigint NOT NULL,
    organization_id bigint NOT NULL,
    active boolean DEFAULT false NOT NULL,
    idp_entity_id character varying,
    idp_sso_target_url character varying,
    idp_slo_target_url character varying,
    idp_cert text,
    idp_cert_fingerprint character varying,
    idp_cert_multi text,
    email_attribute_name character varying,
    name_id_format character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: organization_saml_configurations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_saml_configurations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_saml_configurations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_saml_configurations_id_seq OWNED BY public.organization_saml_configurations.id;


--
-- Name: organization_signups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_signups (
    id bigint NOT NULL,
    id_token character varying NOT NULL,
    email character varying,
    name character varying,
    kind integer,
    website character varying,
    phone character varying,
    publicly_visible boolean DEFAULT true NOT NULL,
    address jsonb DEFAULT '{}'::jsonb NOT NULL,
    likely_spam boolean DEFAULT false NOT NULL,
    email_confirmation_token character varying,
    email_confirmation_sent_at timestamp(6) without time zone,
    email_confirmations_sent integer DEFAULT 0 NOT NULL,
    email_confirmed_at timestamp(6) without time zone,
    return_to character varying,
    organization_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    pos_kind integer
);


--
-- Name: organization_signups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_signups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_signups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_signups_id_seq OWNED BY public.organization_signups.id;


--
-- Name: organization_stolen_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_stolen_messages (
    id bigint NOT NULL,
    organization_id bigint,
    kind integer,
    latitude double precision,
    longitude double precision,
    search_radius_miles double precision,
    body text,
    updator_id bigint,
    is_enabled boolean DEFAULT false,
    content_added_at timestamp without time zone,
    report_url character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: organization_stolen_messages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_stolen_messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_stolen_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_stolen_messages_id_seq OWNED BY public.organization_stolen_messages.id;


--
-- Name: organizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organizations (
    id integer NOT NULL,
    name character varying(255),
    slug character varying(255) NOT NULL,
    available_invitation_count integer DEFAULT 10,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    website character varying(255),
    short_name character varying(255),
    show_on_map boolean,
    deleted_at timestamp without time zone,
    auto_user_id integer,
    access_token character varying(255),
    api_access_approved boolean DEFAULT false NOT NULL,
    approved boolean DEFAULT true,
    avatar character varying(255),
    is_invoiced boolean DEFAULT false NOT NULL,
    lock_show_on_map boolean DEFAULT false NOT NULL,
    enabled_feature_slugs jsonb,
    parent_organization_id integer,
    kind integer,
    ascend_name character varying,
    registration_field_labels jsonb DEFAULT '{}'::jsonb,
    pos_kind integer DEFAULT 0,
    previous_slug character varying,
    child_ids jsonb,
    search_radius_miles double precision DEFAULT 50 NOT NULL,
    location_latitude double precision,
    location_longitude double precision,
    regional_ids jsonb,
    manual_pos_kind integer,
    user_email_domain character varying,
    graduated_notification_interval bigint,
    lightspeed_register_with_phone boolean DEFAULT false,
    manufacturer_id bigint,
    direct_unclaimed_notifications boolean DEFAULT false,
    spam_registrations boolean DEFAULT false,
    opted_into_theft_survey_2023 boolean DEFAULT false,
    paid_money boolean DEFAULT false NOT NULL,
    send_self_registration_email boolean DEFAULT false NOT NULL
);


--
-- Name: organizations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organizations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organizations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organizations_id_seq OWNED BY public.organizations.id;


--
-- Name: ownerships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ownerships (
    id integer NOT NULL,
    bike_id integer,
    user_id integer,
    owner_email character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    creator_id integer,
    current boolean DEFAULT false,
    claimed boolean DEFAULT false,
    example boolean DEFAULT false NOT NULL,
    user_hidden boolean DEFAULT false NOT NULL,
    impound_record_id bigint,
    claimed_at timestamp without time zone,
    is_phone boolean DEFAULT false,
    token text,
    previous_ownership_id bigint,
    organization_id bigint,
    bulk_import_id bigint,
    origin integer,
    status integer,
    organization_pre_registration boolean DEFAULT false,
    owner_name character varying,
    registration_info jsonb DEFAULT '{}'::jsonb,
    pos_kind integer,
    is_new boolean DEFAULT false,
    skip_email boolean DEFAULT false,
    address_record_id bigint,
    doorkeeper_app_id bigint,
    sale_id bigint
);


--
-- Name: ownerships_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ownerships_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ownerships_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ownerships_id_seq OWNED BY public.ownerships.id;


--
-- Name: paints; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.paints (
    id integer NOT NULL,
    name character varying(255),
    color_id integer,
    manufacturer_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    secondary_color_id integer,
    tertiary_color_id integer,
    bikes_count integer DEFAULT 0 NOT NULL
);


--
-- Name: paints_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.paints_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: paints_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.paints_id_seq OWNED BY public.paints.id;


--
-- Name: parking_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.parking_notifications (
    id integer NOT NULL,
    kind integer DEFAULT 0,
    bike_id integer,
    user_id integer,
    organization_id integer,
    impound_record_id integer,
    initial_record_id integer,
    internal_notes text,
    street character varying,
    latitude double precision,
    longitude double precision,
    accuracy double precision,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    postal_code character varying,
    city character varying,
    neighborhood character varying,
    country_id bigint,
    region_record_id bigint,
    message text,
    location_from_address boolean DEFAULT false,
    unregistered_bike boolean DEFAULT false,
    status integer DEFAULT 0,
    resolved_at timestamp without time zone,
    retrieved_kind integer,
    retrieval_link_token text,
    retrieved_by_id bigint,
    image text,
    image_processing boolean DEFAULT false NOT NULL,
    repeat_number integer,
    region_string character varying
);


--
-- Name: parking_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.parking_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: parking_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.parking_notifications_id_seq OWNED BY public.parking_notifications.id;


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id integer NOT NULL,
    user_id integer,
    stripe_id character varying(255),
    paid_at timestamp without time zone,
    amount_cents integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    email character varying(255),
    payment_method integer DEFAULT 0,
    organization_id integer,
    invoice_id integer,
    kind integer,
    referral_source text,
    currency_enum integer,
    membership_id bigint,
    stripe_subscription_id bigint,
    stripe_status character varying
);


--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payments_id_seq OWNED BY public.payments.id;


--
-- Name: pghero_queries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pghero_queries (
    id bigint NOT NULL,
    query text
);


--
-- Name: pghero_queries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pghero_queries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pghero_queries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pghero_queries_id_seq OWNED BY public.pghero_queries.id;


--
-- Name: pghero_query_stats; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pghero_query_stats (
    id bigint NOT NULL,
    database text,
    "user" text,
    query_hash bigint,
    total_time double precision,
    calls bigint,
    captured_at timestamp without time zone,
    query_id bigint
);


--
-- Name: pghero_query_stats_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pghero_query_stats_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pghero_query_stats_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pghero_query_stats_id_seq OWNED BY public.pghero_query_stats.id;


--
-- Name: pos_registration_matches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pos_registration_matches (
    id bigint NOT NULL,
    duplicate_bike_group_id bigint,
    bike_id bigint NOT NULL,
    pos_bike_id bigint NOT NULL,
    status integer DEFAULT 0 NOT NULL,
    review_reasons text[] DEFAULT '{}'::text[] NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    merger_id bigint,
    merged_at timestamp(6) without time zone
);


--
-- Name: pos_registration_matches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pos_registration_matches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pos_registration_matches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pos_registration_matches_id_seq OWNED BY public.pos_registration_matches.id;


--
-- Name: primary_activities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.primary_activities (
    id bigint NOT NULL,
    name character varying,
    slug character varying,
    primary_activity_family_id bigint,
    family boolean,
    priority integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: primary_activities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.primary_activities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: primary_activities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.primary_activities_id_seq OWNED BY public.primary_activities.id;


--
-- Name: public_images; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.public_images (
    id integer NOT NULL,
    image character varying(255),
    name character varying(255),
    listing_order integer DEFAULT 0,
    imageable_id integer,
    imageable_type character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    is_private boolean DEFAULT false NOT NULL,
    external_image_url text,
    kind integer DEFAULT 0
);


--
-- Name: public_images_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.public_images_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: public_images_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.public_images_id_seq OWNED BY public.public_images.id;


--
-- Name: rear_gear_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rear_gear_types (
    id integer NOT NULL,
    name character varying(255),
    count integer,
    internal boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    standard boolean,
    slug character varying(255)
);


--
-- Name: rear_gear_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rear_gear_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rear_gear_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rear_gear_types_id_seq OWNED BY public.rear_gear_types.id;


--
-- Name: recovery_displays; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recovery_displays (
    id integer NOT NULL,
    stolen_record_id integer,
    quote text,
    quote_by character varying(255),
    recovered_at timestamp without time zone,
    link character varying(255),
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    location_string character varying
);


--
-- Name: recovery_displays_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.recovery_displays_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: recovery_displays_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.recovery_displays_id_seq OWNED BY public.recovery_displays.id;


--
-- Name: sales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sales (
    id bigint NOT NULL,
    ownership_id bigint,
    item_type character varying,
    item_id bigint,
    seller_id bigint,
    marketplace_message_id bigint,
    amount_cents integer,
    currency_enum integer,
    sold_via integer,
    sold_via_other character varying,
    sold_at timestamp(6) without time zone,
    new_owner_email character varying,
    remove_not_transfer boolean,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: sales_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sales_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sales_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sales_id_seq OWNED BY public.sales.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying(255) NOT NULL
);


--
-- Name: social_accounts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.social_accounts (
    id integer NOT NULL,
    active boolean DEFAULT false NOT NULL,
    "default" boolean DEFAULT false NOT NULL,
    "national" boolean DEFAULT false NOT NULL,
    latitude double precision,
    longitude double precision,
    address_string character varying,
    append_block character varying,
    city character varying,
    consumer_key character varying NOT NULL,
    consumer_secret character varying NOT NULL,
    language character varying,
    neighborhood character varying,
    screen_name character varying NOT NULL,
    user_secret character varying NOT NULL,
    user_token character varying NOT NULL,
    account_info jsonb DEFAULT '{}'::jsonb,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    last_error character varying,
    last_error_at timestamp without time zone,
    street character varying,
    country_id bigint,
    postal_code character varying,
    region_record_id bigint,
    region_string character varying,
    street_2 character varying
);


--
-- Name: social_accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.social_accounts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: social_accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.social_accounts_id_seq OWNED BY public.social_accounts.id;


--
-- Name: social_posts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.social_posts (
    id integer NOT NULL,
    platform_id character varying,
    platform_response json,
    body_html text,
    image character varying,
    alignment character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    social_account_id integer,
    stolen_record_id integer,
    original_post_id integer,
    kind integer,
    body text
);


--
-- Name: social_posts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.social_posts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: social_posts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.social_posts_id_seq OWNED BY public.social_posts.id;


--
-- Name: sso_identities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sso_identities (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    organization_id bigint NOT NULL,
    provider character varying NOT NULL,
    uid character varying NOT NULL,
    email character varying,
    last_sign_in_at timestamp(6) without time zone,
    name_id_format character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: sso_identities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sso_identities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sso_identities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sso_identities_id_seq OWNED BY public.sso_identities.id;


--
-- Name: states; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.states (
    id integer NOT NULL,
    name character varying(255),
    abbreviation character varying(255),
    country_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: states_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.states_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: states_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.states_id_seq OWNED BY public.states.id;


--
-- Name: stolen_bike_listings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stolen_bike_listings (
    id bigint NOT NULL,
    bike_id bigint,
    initial_listing_id bigint,
    primary_frame_color_id bigint,
    secondary_frame_color_id bigint,
    tertiary_frame_color_id bigint,
    listing_order integer,
    manufacturer_id bigint,
    manufacturer_other character varying,
    mnfg_name character varying,
    frame_model text,
    frame_size character varying,
    frame_size_unit character varying,
    frame_size_number double precision,
    listed_at timestamp without time zone,
    amount_cents integer,
    listing_text text,
    data jsonb,
    line integer,
    "group" integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    currency_enum integer
);


--
-- Name: stolen_bike_listings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stolen_bike_listings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stolen_bike_listings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stolen_bike_listings_id_seq OWNED BY public.stolen_bike_listings.id;


--
-- Name: stolen_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stolen_notifications (
    id integer NOT NULL,
    subject character varying(255),
    message text,
    sender_id integer,
    receiver_id integer,
    bike_id integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    receiver_email character varying(255),
    reference_url text,
    send_dates json,
    kind integer,
    doorkeeper_app_id bigint
);


--
-- Name: stolen_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stolen_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stolen_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stolen_notifications_id_seq OWNED BY public.stolen_notifications.id;


--
-- Name: stolen_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stolen_records (
    id integer NOT NULL,
    postal_code character varying(255),
    city character varying(255),
    theft_description text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    bike_id integer,
    current boolean DEFAULT true,
    street character varying(255),
    latitude double precision,
    longitude double precision,
    date_stolen timestamp without time zone,
    phone character varying(255),
    phone_for_everyone boolean,
    phone_for_users boolean DEFAULT true,
    phone_for_shops boolean DEFAULT true,
    phone_for_police boolean DEFAULT true,
    police_report_number character varying(255),
    locking_description character varying(255),
    lock_defeat_description character varying(255),
    country_id integer,
    police_report_department character varying(255),
    region_record_id integer,
    creation_organization_id integer,
    secondary_phone character varying(255),
    approved boolean DEFAULT false NOT NULL,
    receive_notifications boolean DEFAULT true,
    proof_of_ownership boolean,
    recovered_at timestamp without time zone,
    recovered_description text,
    index_helped_recovery boolean DEFAULT false NOT NULL,
    can_share_recovery boolean DEFAULT false NOT NULL,
    recovery_posted boolean DEFAULT false,
    recovery_tweet text,
    recovery_share text,
    create_open311 boolean DEFAULT false NOT NULL,
    tsved_at timestamp without time zone,
    estimated_value integer,
    recovery_link_token text,
    recovering_user_id integer,
    recovery_display_status integer DEFAULT 0,
    neighborhood character varying,
    no_notify boolean DEFAULT false,
    organization_stolen_message_id bigint,
    region_string character varying
);


--
-- Name: stolen_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stolen_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stolen_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stolen_records_id_seq OWNED BY public.stolen_records.id;


--
-- Name: strava_activities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.strava_activities (
    id bigint NOT NULL,
    strava_integration_id bigint NOT NULL,
    strava_id character varying NOT NULL,
    title character varying,
    description text,
    distance_meters double precision,
    moving_time_seconds integer,
    total_elevation_gain_meters double precision,
    sport_type character varying,
    private boolean DEFAULT false,
    kudos_count integer,
    gear_id character varying,
    photos jsonb,
    segment_locations jsonb,
    activity_type character varying,
    start_date timestamp(6) without time zone,
    timezone character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    average_speed double precision,
    suffer_score double precision,
    strava_data jsonb,
    enriched_at timestamp(6) without time zone,
    top_10_ranks integer[]
);


--
-- Name: strava_activities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.strava_activities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: strava_activities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.strava_activities_id_seq OWNED BY public.strava_activities.id;


--
-- Name: strava_gears; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.strava_gears (
    id bigint NOT NULL,
    strava_integration_id bigint NOT NULL,
    item_type character varying,
    item_id bigint,
    strava_id character varying NOT NULL,
    name character varying,
    gear_type integer,
    total_distance_kilometers integer,
    strava_data jsonb,
    last_updated_from_strava_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: strava_gears_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.strava_gears_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: strava_gears_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.strava_gears_id_seq OWNED BY public.strava_gears.id;


--
-- Name: strava_integrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.strava_integrations (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    access_token text NOT NULL,
    refresh_token text NOT NULL,
    token_expires_at timestamp(6) without time zone,
    strava_permissions character varying,
    strava_id character varying,
    athlete_activity_count integer,
    activities_downloaded_count integer DEFAULT 0 NOT NULL,
    status integer DEFAULT 0 NOT NULL,
    last_updated_activities_at timestamp(6) without time zone,
    deleted_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    strava_data jsonb
);


--
-- Name: strava_integrations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.strava_integrations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: strava_integrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.strava_integrations_id_seq OWNED BY public.strava_integrations.id;


--
-- Name: stripe_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stripe_events (
    id bigint NOT NULL,
    stripe_id character varying,
    name character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    payload jsonb,
    stripe_event_id character varying,
    stripe_account_id character varying,
    processed_at timestamp(6) without time zone
);


--
-- Name: stripe_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stripe_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stripe_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stripe_events_id_seq OWNED BY public.stripe_events.id;


--
-- Name: stripe_prices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stripe_prices (
    id bigint NOT NULL,
    membership_level integer,
    "interval" integer,
    stripe_id character varying,
    currency_enum integer,
    amount_cents integer,
    live boolean DEFAULT false,
    active boolean DEFAULT false,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: stripe_prices_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stripe_prices_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stripe_prices_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stripe_prices_id_seq OWNED BY public.stripe_prices.id;


--
-- Name: stripe_subscriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stripe_subscriptions (
    id bigint NOT NULL,
    membership_id bigint,
    user_id bigint,
    stripe_price_stripe_id character varying,
    stripe_id character varying,
    end_at timestamp(6) without time zone,
    start_at timestamp(6) without time zone,
    stripe_status character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    referral_source text
);


--
-- Name: stripe_subscriptions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stripe_subscriptions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stripe_subscriptions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stripe_subscriptions_id_seq OWNED BY public.stripe_subscriptions.id;


--
-- Name: superuser_abilities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.superuser_abilities (
    id bigint NOT NULL,
    user_id bigint,
    kind integer DEFAULT 0,
    controller_name character varying,
    action_name character varying,
    deleted_at timestamp without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    su_options jsonb DEFAULT '[]'::jsonb
);


--
-- Name: superuser_abilities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.superuser_abilities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: superuser_abilities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.superuser_abilities_id_seq OWNED BY public.superuser_abilities.id;


--
-- Name: suspicious_duplicates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suspicious_duplicates (
    id bigint NOT NULL,
    bike_id bigint,
    stolen_bike_id bigint,
    user_id bigint,
    confirmer_id bigint,
    evidence jsonb,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: suspicious_duplicates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.suspicious_duplicates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: suspicious_duplicates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.suspicious_duplicates_id_seq OWNED BY public.suspicious_duplicates.id;


--
-- Name: theft_alert_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.theft_alert_plans (
    id integer NOT NULL,
    name character varying DEFAULT ''::character varying NOT NULL,
    amount_cents integer NOT NULL,
    views integer NOT NULL,
    duration_days integer NOT NULL,
    description character varying DEFAULT ''::character varying NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    language integer DEFAULT 0 NOT NULL,
    amount_cents_facebook integer,
    ad_radius_miles integer,
    currency_enum integer
);


--
-- Name: theft_alert_plans_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.theft_alert_plans_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: theft_alert_plans_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.theft_alert_plans_id_seq OWNED BY public.theft_alert_plans.id;


--
-- Name: theft_alerts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.theft_alerts (
    id integer NOT NULL,
    stolen_record_id integer,
    theft_alert_plan_id integer,
    payment_id integer,
    user_id integer,
    status integer DEFAULT 0 NOT NULL,
    start_at timestamp without time zone,
    end_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    notes text,
    facebook_data jsonb,
    latitude double precision,
    longitude double precision,
    reach integer,
    bike_id bigint,
    facebook_updated_at timestamp without time zone,
    amount_cents_facebook_spent integer,
    admin boolean DEFAULT false,
    ad_radius_miles integer
);


--
-- Name: theft_alerts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.theft_alerts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: theft_alerts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.theft_alerts_id_seq OWNED BY public.theft_alerts.id;


--
-- Name: user_alerts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_alerts (
    id bigint NOT NULL,
    user_id bigint,
    bike_id bigint,
    organization_id bigint,
    message text,
    kind integer,
    resolved_at timestamp without time zone,
    dismissed_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    alertable_type character varying,
    alertable_id bigint
);


--
-- Name: user_alerts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_alerts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_alerts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_alerts_id_seq OWNED BY public.user_alerts.id;


--
-- Name: user_bans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_bans (
    id bigint NOT NULL,
    user_id bigint,
    creator_id bigint,
    reason integer,
    description text,
    deleted_at timestamp without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: user_bans_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_bans_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_bans_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_bans_id_seq OWNED BY public.user_bans.id;


--
-- Name: user_emails; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_emails (
    id integer NOT NULL,
    email character varying(255),
    user_id integer,
    old_user_id integer,
    confirmation_token text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    last_email_errored boolean DEFAULT false
);


--
-- Name: user_emails_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_emails_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_emails_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_emails_id_seq OWNED BY public.user_emails.id;


--
-- Name: user_phones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_phones (
    id bigint NOT NULL,
    user_id bigint,
    phone character varying,
    confirmation_code character varying,
    confirmed_at timestamp without time zone,
    deleted_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_phones_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_phones_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_phones_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_phones_id_seq OWNED BY public.user_phones.id;


--
-- Name: user_registration_organizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_registration_organizations (
    id bigint NOT NULL,
    user_id bigint,
    organization_id bigint,
    all_bikes boolean DEFAULT false,
    can_not_edit_claimed boolean DEFAULT false,
    registration_info jsonb,
    deleted_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_registration_organizations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_registration_organizations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_registration_organizations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_registration_organizations_id_seq OWNED BY public.user_registration_organizations.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id integer NOT NULL,
    name character varying(255),
    email character varying(255),
    password text,
    last_login_at timestamp without time zone,
    token_for_password_reset text,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    password_digest character varying(255),
    banned boolean DEFAULT false NOT NULL,
    phone character varying(255),
    twitter character varying(255),
    show_twitter boolean DEFAULT false NOT NULL,
    show_website boolean DEFAULT false NOT NULL,
    show_phone boolean DEFAULT true,
    show_bikes boolean DEFAULT false NOT NULL,
    username character varying(255),
    avatar character varying(255),
    description text,
    title text,
    terms_of_service boolean DEFAULT false NOT NULL,
    vendor_terms_of_service boolean,
    when_vendor_terms_of_service timestamp without time zone,
    confirmed boolean DEFAULT false NOT NULL,
    confirmation_token character varying(255),
    can_send_many_stolen_notifications boolean DEFAULT false NOT NULL,
    auth_token character varying(255),
    stripe_id character varying(255),
    notification_newsletters boolean DEFAULT false NOT NULL,
    developer boolean DEFAULT false NOT NULL,
    partner_data jsonb,
    latitude double precision,
    longitude double precision,
    notification_unstolen boolean DEFAULT true,
    my_bikes_hash jsonb,
    preferred_language character varying,
    last_login_ip character varying,
    magic_link_token text,
    alert_slugs jsonb DEFAULT '[]'::jsonb,
    address_set_manually boolean DEFAULT false,
    no_address boolean DEFAULT false,
    show_instagram boolean DEFAULT false,
    instagram character varying,
    no_non_theft_notification boolean DEFAULT false,
    admin_options jsonb,
    time_single_format boolean DEFAULT false,
    deleted_at timestamp without time zone,
    address_record_id bigint,
    can_send_many_marketplace_messages boolean DEFAULT false NOT NULL,
    feature_registration_show_legacy boolean DEFAULT false NOT NULL,
    passwordless_user boolean DEFAULT false NOT NULL,
    preferred_unit_system integer,
    color_scheme integer DEFAULT 2 NOT NULL
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: vehicle_specifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vehicle_specifications (
    id bigint NOT NULL,
    bike_obj_type character varying NOT NULL,
    bike_obj_id bigint NOT NULL,
    bikebook_model_id bigint,
    bikebook_market character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: vehicle_specifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.vehicle_specifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: vehicle_specifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.vehicle_specifications_id_seq OWNED BY public.vehicle_specifications.id;


--
-- Name: wheel_sizes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wheel_sizes (
    id integer NOT NULL,
    name character varying(255),
    description character varying(255),
    iso_bsd integer,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    priority integer
);


--
-- Name: wheel_sizes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.wheel_sizes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: wheel_sizes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.wheel_sizes_id_seq OWNED BY public.wheel_sizes.id;


--
-- Name: action_mailbox_inbound_emails id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_mailbox_inbound_emails ALTER COLUMN id SET DEFAULT nextval('public.action_mailbox_inbound_emails_id_seq'::regclass);


--
-- Name: action_text_rich_texts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_text_rich_texts ALTER COLUMN id SET DEFAULT nextval('public.action_text_rich_texts_id_seq'::regclass);


--
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: address_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.address_records ALTER COLUMN id SET DEFAULT nextval('public.address_records_id_seq'::regclass);


--
-- Name: ads id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ads ALTER COLUMN id SET DEFAULT nextval('public.ads_id_seq'::regclass);


--
-- Name: alert_images id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_images ALTER COLUMN id SET DEFAULT nextval('public.alert_images_id_seq'::regclass);


--
-- Name: ambassador_task_assignments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ambassador_task_assignments ALTER COLUMN id SET DEFAULT nextval('public.ambassador_task_assignments_id_seq'::regclass);


--
-- Name: ambassador_tasks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ambassador_tasks ALTER COLUMN id SET DEFAULT nextval('public.ambassador_tasks_id_seq'::regclass);


--
-- Name: b_params id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.b_params ALTER COLUMN id SET DEFAULT nextval('public.b_params_id_seq'::regclass);


--
-- Name: bike_organization_notes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_organization_notes ALTER COLUMN id SET DEFAULT nextval('public.bike_organization_notes_id_seq'::regclass);


--
-- Name: bike_organizations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_organizations ALTER COLUMN id SET DEFAULT nextval('public.bike_organizations_id_seq'::regclass);


--
-- Name: bike_sticker_batches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_sticker_batches ALTER COLUMN id SET DEFAULT nextval('public.bike_sticker_batches_id_seq'::regclass);


--
-- Name: bike_sticker_updates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_sticker_updates ALTER COLUMN id SET DEFAULT nextval('public.bike_sticker_updates_id_seq'::regclass);


--
-- Name: bike_stickers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_stickers ALTER COLUMN id SET DEFAULT nextval('public.bike_stickers_id_seq'::regclass);


--
-- Name: bike_versions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_versions ALTER COLUMN id SET DEFAULT nextval('public.bike_versions_id_seq'::regclass);


--
-- Name: bikebook_models id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bikebook_models ALTER COLUMN id SET DEFAULT nextval('public.bikebook_models_id_seq'::regclass);


--
-- Name: bikes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bikes ALTER COLUMN id SET DEFAULT nextval('public.bikes_id_seq'::regclass);


--
-- Name: blog_content_tags id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_content_tags ALTER COLUMN id SET DEFAULT nextval('public.blog_content_tags_id_seq'::regclass);


--
-- Name: blogs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blogs ALTER COLUMN id SET DEFAULT nextval('public.blogs_id_seq'::regclass);


--
-- Name: bug_report_replies id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_report_replies ALTER COLUMN id SET DEFAULT nextval('public.bug_report_replies_id_seq'::regclass);


--
-- Name: bug_reports id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_reports ALTER COLUMN id SET DEFAULT nextval('public.bug_reports_id_seq'::regclass);


--
-- Name: bulk_imports id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_imports ALTER COLUMN id SET DEFAULT nextval('public.bulk_imports_id_seq'::regclass);


--
-- Name: cgroups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cgroups ALTER COLUMN id SET DEFAULT nextval('public.cgroups_id_seq'::regclass);


--
-- Name: colors id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.colors ALTER COLUMN id SET DEFAULT nextval('public.colors_id_seq'::regclass);


--
-- Name: components id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.components ALTER COLUMN id SET DEFAULT nextval('public.components_id_seq'::regclass);


--
-- Name: content_tags id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_tags ALTER COLUMN id SET DEFAULT nextval('public.content_tags_id_seq'::regclass);


--
-- Name: countries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.countries ALTER COLUMN id SET DEFAULT nextval('public.countries_id_seq'::regclass);


--
-- Name: ctypes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ctypes ALTER COLUMN id SET DEFAULT nextval('public.ctypes_id_seq'::regclass);


--
-- Name: customer_contacts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customer_contacts ALTER COLUMN id SET DEFAULT nextval('public.customer_contacts_id_seq'::regclass);


--
-- Name: duplicate_bike_groups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_bike_groups ALTER COLUMN id SET DEFAULT nextval('public.duplicate_bike_groups_id_seq'::regclass);


--
-- Name: education_course_acknowledgments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_course_acknowledgments ALTER COLUMN id SET DEFAULT nextval('public.education_course_acknowledgments_id_seq'::regclass);


--
-- Name: education_course_pages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_course_pages ALTER COLUMN id SET DEFAULT nextval('public.education_course_pages_id_seq'::regclass);


--
-- Name: education_courses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_courses ALTER COLUMN id SET DEFAULT nextval('public.education_courses_id_seq'::regclass);


--
-- Name: email_bans id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_bans ALTER COLUMN id SET DEFAULT nextval('public.email_bans_id_seq'::regclass);


--
-- Name: email_domains id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_domains ALTER COLUMN id SET DEFAULT nextval('public.email_domains_id_seq'::regclass);


--
-- Name: exchange_rates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exchange_rates ALTER COLUMN id SET DEFAULT nextval('public.exchange_rates_id_seq'::regclass);


--
-- Name: exports id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exports ALTER COLUMN id SET DEFAULT nextval('public.exports_id_seq'::regclass);


--
-- Name: external_registry_bikes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.external_registry_bikes ALTER COLUMN id SET DEFAULT nextval('public.external_registry_bikes_id_seq'::regclass);


--
-- Name: external_registry_credentials id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.external_registry_credentials ALTER COLUMN id SET DEFAULT nextval('public.external_registry_credentials_id_seq'::regclass);


--
-- Name: feedbacks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedbacks ALTER COLUMN id SET DEFAULT nextval('public.feedbacks_id_seq'::regclass);


--
-- Name: flipper_features id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.flipper_features ALTER COLUMN id SET DEFAULT nextval('public.flipper_features_id_seq'::regclass);


--
-- Name: flipper_gates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.flipper_gates ALTER COLUMN id SET DEFAULT nextval('public.flipper_gates_id_seq'::regclass);


--
-- Name: front_gear_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.front_gear_types ALTER COLUMN id SET DEFAULT nextval('public.front_gear_types_id_seq'::regclass);


--
-- Name: graduated_notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.graduated_notifications ALTER COLUMN id SET DEFAULT nextval('public.graduated_notifications_id_seq'::regclass);


--
-- Name: hot_sheet_configurations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hot_sheet_configurations ALTER COLUMN id SET DEFAULT nextval('public.hot_sheet_configurations_id_seq'::regclass);


--
-- Name: hot_sheets id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hot_sheets ALTER COLUMN id SET DEFAULT nextval('public.hot_sheets_id_seq'::regclass);


--
-- Name: impound_claims id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_claims ALTER COLUMN id SET DEFAULT nextval('public.impound_claims_id_seq'::regclass);


--
-- Name: impound_configurations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_configurations ALTER COLUMN id SET DEFAULT nextval('public.impound_configurations_id_seq'::regclass);


--
-- Name: impound_record_updates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_record_updates ALTER COLUMN id SET DEFAULT nextval('public.impound_record_updates_id_seq'::regclass);


--
-- Name: impound_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_records ALTER COLUMN id SET DEFAULT nextval('public.impound_records_id_seq'::regclass);


--
-- Name: invoice_organization_features id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoice_organization_features ALTER COLUMN id SET DEFAULT nextval('public.invoice_organization_features_id_seq'::regclass);


--
-- Name: invoices id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices ALTER COLUMN id SET DEFAULT nextval('public.invoices_id_seq'::regclass);


--
-- Name: listicles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.listicles ALTER COLUMN id SET DEFAULT nextval('public.listicles_id_seq'::regclass);


--
-- Name: locations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.locations ALTER COLUMN id SET DEFAULT nextval('public.locations_id_seq'::regclass);


--
-- Name: lock_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lock_types ALTER COLUMN id SET DEFAULT nextval('public.lock_types_id_seq'::regclass);


--
-- Name: locks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.locks ALTER COLUMN id SET DEFAULT nextval('public.locks_id_seq'::regclass);


--
-- Name: mail_snippets id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mail_snippets ALTER COLUMN id SET DEFAULT nextval('public.mail_snippets_id_seq'::regclass);


--
-- Name: mailchimp_data id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mailchimp_data ALTER COLUMN id SET DEFAULT nextval('public.mailchimp_data_id_seq'::regclass);


--
-- Name: mailchimp_values id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mailchimp_values ALTER COLUMN id SET DEFAULT nextval('public.mailchimp_values_id_seq'::regclass);


--
-- Name: manufacturers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manufacturers ALTER COLUMN id SET DEFAULT nextval('public.manufacturers_id_seq'::regclass);


--
-- Name: marketplace_listings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.marketplace_listings ALTER COLUMN id SET DEFAULT nextval('public.marketplace_listings_id_seq'::regclass);


--
-- Name: marketplace_messages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.marketplace_messages ALTER COLUMN id SET DEFAULT nextval('public.marketplace_messages_id_seq'::regclass);


--
-- Name: memberships id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships ALTER COLUMN id SET DEFAULT nextval('public.memberships_id_seq'::regclass);


--
-- Name: model_attestations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.model_attestations ALTER COLUMN id SET DEFAULT nextval('public.model_attestations_id_seq'::regclass);


--
-- Name: model_audits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.model_audits ALTER COLUMN id SET DEFAULT nextval('public.model_audits_id_seq'::regclass);


--
-- Name: normalized_serial_segments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_serial_segments ALTER COLUMN id SET DEFAULT nextval('public.normalized_serial_segments_id_seq'::regclass);


--
-- Name: notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);


--
-- Name: oauth_access_grants id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_access_grants ALTER COLUMN id SET DEFAULT nextval('public.oauth_access_grants_id_seq'::regclass);


--
-- Name: oauth_access_tokens id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_access_tokens ALTER COLUMN id SET DEFAULT nextval('public.oauth_access_tokens_id_seq'::regclass);


--
-- Name: oauth_applications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_applications ALTER COLUMN id SET DEFAULT nextval('public.oauth_applications_id_seq'::regclass);


--
-- Name: organization_features id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_features ALTER COLUMN id SET DEFAULT nextval('public.organization_features_id_seq'::regclass);


--
-- Name: organization_landing_pages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_landing_pages ALTER COLUMN id SET DEFAULT nextval('public.organization_landing_pages_id_seq'::regclass);


--
-- Name: organization_manufacturers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_manufacturers ALTER COLUMN id SET DEFAULT nextval('public.organization_manufacturers_id_seq'::regclass);


--
-- Name: organization_messages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_messages ALTER COLUMN id SET DEFAULT nextval('public.organization_messages_id_seq'::regclass);


--
-- Name: organization_model_audits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_model_audits ALTER COLUMN id SET DEFAULT nextval('public.organization_model_audits_id_seq'::regclass);


--
-- Name: organization_roles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_roles ALTER COLUMN id SET DEFAULT nextval('public.organization_roles_id_seq'::regclass);


--
-- Name: organization_saml_configurations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_saml_configurations ALTER COLUMN id SET DEFAULT nextval('public.organization_saml_configurations_id_seq'::regclass);


--
-- Name: organization_signups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_signups ALTER COLUMN id SET DEFAULT nextval('public.organization_signups_id_seq'::regclass);


--
-- Name: organization_stolen_messages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_stolen_messages ALTER COLUMN id SET DEFAULT nextval('public.organization_stolen_messages_id_seq'::regclass);


--
-- Name: organizations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations ALTER COLUMN id SET DEFAULT nextval('public.organizations_id_seq'::regclass);


--
-- Name: ownerships id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ownerships ALTER COLUMN id SET DEFAULT nextval('public.ownerships_id_seq'::regclass);


--
-- Name: paints id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paints ALTER COLUMN id SET DEFAULT nextval('public.paints_id_seq'::regclass);


--
-- Name: parking_notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.parking_notifications ALTER COLUMN id SET DEFAULT nextval('public.parking_notifications_id_seq'::regclass);


--
-- Name: payments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments ALTER COLUMN id SET DEFAULT nextval('public.payments_id_seq'::regclass);


--
-- Name: pghero_queries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pghero_queries ALTER COLUMN id SET DEFAULT nextval('public.pghero_queries_id_seq'::regclass);


--
-- Name: pghero_query_stats id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pghero_query_stats ALTER COLUMN id SET DEFAULT nextval('public.pghero_query_stats_id_seq'::regclass);


--
-- Name: pos_registration_matches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pos_registration_matches ALTER COLUMN id SET DEFAULT nextval('public.pos_registration_matches_id_seq'::regclass);


--
-- Name: primary_activities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.primary_activities ALTER COLUMN id SET DEFAULT nextval('public.primary_activities_id_seq'::regclass);


--
-- Name: public_images id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.public_images ALTER COLUMN id SET DEFAULT nextval('public.public_images_id_seq'::regclass);


--
-- Name: rear_gear_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rear_gear_types ALTER COLUMN id SET DEFAULT nextval('public.rear_gear_types_id_seq'::regclass);


--
-- Name: recovery_displays id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recovery_displays ALTER COLUMN id SET DEFAULT nextval('public.recovery_displays_id_seq'::regclass);


--
-- Name: sales id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales ALTER COLUMN id SET DEFAULT nextval('public.sales_id_seq'::regclass);


--
-- Name: social_accounts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_accounts ALTER COLUMN id SET DEFAULT nextval('public.social_accounts_id_seq'::regclass);


--
-- Name: social_posts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_posts ALTER COLUMN id SET DEFAULT nextval('public.social_posts_id_seq'::regclass);


--
-- Name: sso_identities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sso_identities ALTER COLUMN id SET DEFAULT nextval('public.sso_identities_id_seq'::regclass);


--
-- Name: states id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.states ALTER COLUMN id SET DEFAULT nextval('public.states_id_seq'::regclass);


--
-- Name: stolen_bike_listings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stolen_bike_listings ALTER COLUMN id SET DEFAULT nextval('public.stolen_bike_listings_id_seq'::regclass);


--
-- Name: stolen_notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stolen_notifications ALTER COLUMN id SET DEFAULT nextval('public.stolen_notifications_id_seq'::regclass);


--
-- Name: stolen_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stolen_records ALTER COLUMN id SET DEFAULT nextval('public.stolen_records_id_seq'::regclass);


--
-- Name: strava_activities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_activities ALTER COLUMN id SET DEFAULT nextval('public.strava_activities_id_seq'::regclass);


--
-- Name: strava_gears id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_gears ALTER COLUMN id SET DEFAULT nextval('public.strava_gears_id_seq'::regclass);


--
-- Name: strava_integrations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_integrations ALTER COLUMN id SET DEFAULT nextval('public.strava_integrations_id_seq'::regclass);


--
-- Name: stripe_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_events ALTER COLUMN id SET DEFAULT nextval('public.stripe_events_id_seq'::regclass);


--
-- Name: stripe_prices id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_prices ALTER COLUMN id SET DEFAULT nextval('public.stripe_prices_id_seq'::regclass);


--
-- Name: stripe_subscriptions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_subscriptions ALTER COLUMN id SET DEFAULT nextval('public.stripe_subscriptions_id_seq'::regclass);


--
-- Name: superuser_abilities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.superuser_abilities ALTER COLUMN id SET DEFAULT nextval('public.superuser_abilities_id_seq'::regclass);


--
-- Name: suspicious_duplicates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suspicious_duplicates ALTER COLUMN id SET DEFAULT nextval('public.suspicious_duplicates_id_seq'::regclass);


--
-- Name: theft_alert_plans id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alert_plans ALTER COLUMN id SET DEFAULT nextval('public.theft_alert_plans_id_seq'::regclass);


--
-- Name: theft_alerts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alerts ALTER COLUMN id SET DEFAULT nextval('public.theft_alerts_id_seq'::regclass);


--
-- Name: user_alerts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_alerts ALTER COLUMN id SET DEFAULT nextval('public.user_alerts_id_seq'::regclass);


--
-- Name: user_bans id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_bans ALTER COLUMN id SET DEFAULT nextval('public.user_bans_id_seq'::regclass);


--
-- Name: user_emails id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_emails ALTER COLUMN id SET DEFAULT nextval('public.user_emails_id_seq'::regclass);


--
-- Name: user_phones id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_phones ALTER COLUMN id SET DEFAULT nextval('public.user_phones_id_seq'::regclass);


--
-- Name: user_registration_organizations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_registration_organizations ALTER COLUMN id SET DEFAULT nextval('public.user_registration_organizations_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: vehicle_specifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vehicle_specifications ALTER COLUMN id SET DEFAULT nextval('public.vehicle_specifications_id_seq'::regclass);


--
-- Name: wheel_sizes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wheel_sizes ALTER COLUMN id SET DEFAULT nextval('public.wheel_sizes_id_seq'::regclass);


--
-- Name: action_mailbox_inbound_emails action_mailbox_inbound_emails_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_mailbox_inbound_emails
    ADD CONSTRAINT action_mailbox_inbound_emails_pkey PRIMARY KEY (id);


--
-- Name: action_text_rich_texts action_text_rich_texts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_text_rich_texts
    ADD CONSTRAINT action_text_rich_texts_pkey PRIMARY KEY (id);


--
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: address_records address_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.address_records
    ADD CONSTRAINT address_records_pkey PRIMARY KEY (id);


--
-- Name: ads ads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ads
    ADD CONSTRAINT ads_pkey PRIMARY KEY (id);


--
-- Name: alert_images alert_images_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_images
    ADD CONSTRAINT alert_images_pkey PRIMARY KEY (id);


--
-- Name: ambassador_task_assignments ambassador_task_assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ambassador_task_assignments
    ADD CONSTRAINT ambassador_task_assignments_pkey PRIMARY KEY (id);


--
-- Name: ambassador_tasks ambassador_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ambassador_tasks
    ADD CONSTRAINT ambassador_tasks_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: b_params b_params_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.b_params
    ADD CONSTRAINT b_params_pkey PRIMARY KEY (id);


--
-- Name: bike_organization_notes bike_organization_notes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_organization_notes
    ADD CONSTRAINT bike_organization_notes_pkey PRIMARY KEY (id);


--
-- Name: bike_organizations bike_organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_organizations
    ADD CONSTRAINT bike_organizations_pkey PRIMARY KEY (id);


--
-- Name: bike_sticker_batches bike_sticker_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_sticker_batches
    ADD CONSTRAINT bike_sticker_batches_pkey PRIMARY KEY (id);


--
-- Name: bike_sticker_updates bike_sticker_updates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_sticker_updates
    ADD CONSTRAINT bike_sticker_updates_pkey PRIMARY KEY (id);


--
-- Name: bike_stickers bike_stickers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_stickers
    ADD CONSTRAINT bike_stickers_pkey PRIMARY KEY (id);


--
-- Name: bike_versions bike_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bike_versions
    ADD CONSTRAINT bike_versions_pkey PRIMARY KEY (id);


--
-- Name: bikebook_models bikebook_models_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bikebook_models
    ADD CONSTRAINT bikebook_models_pkey PRIMARY KEY (id);


--
-- Name: bikes bikes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bikes
    ADD CONSTRAINT bikes_pkey PRIMARY KEY (id);


--
-- Name: blog_content_tags blog_content_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_content_tags
    ADD CONSTRAINT blog_content_tags_pkey PRIMARY KEY (id);


--
-- Name: blogs blogs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blogs
    ADD CONSTRAINT blogs_pkey PRIMARY KEY (id);


--
-- Name: bug_report_replies bug_report_replies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_report_replies
    ADD CONSTRAINT bug_report_replies_pkey PRIMARY KEY (id);


--
-- Name: bug_reports bug_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_reports
    ADD CONSTRAINT bug_reports_pkey PRIMARY KEY (id);


--
-- Name: bulk_imports bulk_imports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_imports
    ADD CONSTRAINT bulk_imports_pkey PRIMARY KEY (id);


--
-- Name: cgroups cgroups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cgroups
    ADD CONSTRAINT cgroups_pkey PRIMARY KEY (id);


--
-- Name: colors colors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.colors
    ADD CONSTRAINT colors_pkey PRIMARY KEY (id);


--
-- Name: components components_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.components
    ADD CONSTRAINT components_pkey PRIMARY KEY (id);


--
-- Name: content_tags content_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_tags
    ADD CONSTRAINT content_tags_pkey PRIMARY KEY (id);


--
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (id);


--
-- Name: ctypes ctypes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ctypes
    ADD CONSTRAINT ctypes_pkey PRIMARY KEY (id);


--
-- Name: customer_contacts customer_contacts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customer_contacts
    ADD CONSTRAINT customer_contacts_pkey PRIMARY KEY (id);


--
-- Name: duplicate_bike_groups duplicate_bike_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_bike_groups
    ADD CONSTRAINT duplicate_bike_groups_pkey PRIMARY KEY (id);


--
-- Name: education_course_acknowledgments education_course_acknowledgments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_course_acknowledgments
    ADD CONSTRAINT education_course_acknowledgments_pkey PRIMARY KEY (id);


--
-- Name: education_course_pages education_course_pages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_course_pages
    ADD CONSTRAINT education_course_pages_pkey PRIMARY KEY (id);


--
-- Name: education_courses education_courses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_courses
    ADD CONSTRAINT education_courses_pkey PRIMARY KEY (id);


--
-- Name: email_bans email_bans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_bans
    ADD CONSTRAINT email_bans_pkey PRIMARY KEY (id);


--
-- Name: email_domains email_domains_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_domains
    ADD CONSTRAINT email_domains_pkey PRIMARY KEY (id);


--
-- Name: exchange_rates exchange_rates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exchange_rates
    ADD CONSTRAINT exchange_rates_pkey PRIMARY KEY (id);


--
-- Name: exports exports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exports
    ADD CONSTRAINT exports_pkey PRIMARY KEY (id);


--
-- Name: external_registry_bikes external_registry_bikes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.external_registry_bikes
    ADD CONSTRAINT external_registry_bikes_pkey PRIMARY KEY (id);


--
-- Name: external_registry_credentials external_registry_credentials_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.external_registry_credentials
    ADD CONSTRAINT external_registry_credentials_pkey PRIMARY KEY (id);


--
-- Name: feedbacks feedbacks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedbacks
    ADD CONSTRAINT feedbacks_pkey PRIMARY KEY (id);


--
-- Name: flipper_features flipper_features_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.flipper_features
    ADD CONSTRAINT flipper_features_pkey PRIMARY KEY (id);


--
-- Name: flipper_gates flipper_gates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.flipper_gates
    ADD CONSTRAINT flipper_gates_pkey PRIMARY KEY (id);


--
-- Name: front_gear_types front_gear_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.front_gear_types
    ADD CONSTRAINT front_gear_types_pkey PRIMARY KEY (id);


--
-- Name: graduated_notifications graduated_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.graduated_notifications
    ADD CONSTRAINT graduated_notifications_pkey PRIMARY KEY (id);


--
-- Name: hot_sheet_configurations hot_sheet_configurations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hot_sheet_configurations
    ADD CONSTRAINT hot_sheet_configurations_pkey PRIMARY KEY (id);


--
-- Name: hot_sheets hot_sheets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hot_sheets
    ADD CONSTRAINT hot_sheets_pkey PRIMARY KEY (id);


--
-- Name: impound_claims impound_claims_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_claims
    ADD CONSTRAINT impound_claims_pkey PRIMARY KEY (id);


--
-- Name: impound_configurations impound_configurations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_configurations
    ADD CONSTRAINT impound_configurations_pkey PRIMARY KEY (id);


--
-- Name: impound_record_updates impound_record_updates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_record_updates
    ADD CONSTRAINT impound_record_updates_pkey PRIMARY KEY (id);


--
-- Name: impound_records impound_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.impound_records
    ADD CONSTRAINT impound_records_pkey PRIMARY KEY (id);


--
-- Name: invoice_organization_features invoice_organization_features_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoice_organization_features
    ADD CONSTRAINT invoice_organization_features_pkey PRIMARY KEY (id);


--
-- Name: invoices invoices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invoices
    ADD CONSTRAINT invoices_pkey PRIMARY KEY (id);


--
-- Name: listicles listicles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.listicles
    ADD CONSTRAINT listicles_pkey PRIMARY KEY (id);


--
-- Name: locations locations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.locations
    ADD CONSTRAINT locations_pkey PRIMARY KEY (id);


--
-- Name: lock_types lock_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lock_types
    ADD CONSTRAINT lock_types_pkey PRIMARY KEY (id);


--
-- Name: locks locks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.locks
    ADD CONSTRAINT locks_pkey PRIMARY KEY (id);


--
-- Name: mail_snippets mail_snippets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mail_snippets
    ADD CONSTRAINT mail_snippets_pkey PRIMARY KEY (id);


--
-- Name: mailchimp_data mailchimp_data_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mailchimp_data
    ADD CONSTRAINT mailchimp_data_pkey PRIMARY KEY (id);


--
-- Name: mailchimp_values mailchimp_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mailchimp_values
    ADD CONSTRAINT mailchimp_values_pkey PRIMARY KEY (id);


--
-- Name: manufacturers manufacturers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manufacturers
    ADD CONSTRAINT manufacturers_pkey PRIMARY KEY (id);


--
-- Name: marketplace_listings marketplace_listings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.marketplace_listings
    ADD CONSTRAINT marketplace_listings_pkey PRIMARY KEY (id);


--
-- Name: marketplace_messages marketplace_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.marketplace_messages
    ADD CONSTRAINT marketplace_messages_pkey PRIMARY KEY (id);


--
-- Name: memberships memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_pkey PRIMARY KEY (id);


--
-- Name: model_attestations model_attestations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.model_attestations
    ADD CONSTRAINT model_attestations_pkey PRIMARY KEY (id);


--
-- Name: model_audits model_audits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.model_audits
    ADD CONSTRAINT model_audits_pkey PRIMARY KEY (id);


--
-- Name: normalized_serial_segments normalized_serial_segments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_serial_segments
    ADD CONSTRAINT normalized_serial_segments_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: oauth_access_grants oauth_access_grants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_access_grants
    ADD CONSTRAINT oauth_access_grants_pkey PRIMARY KEY (id);


--
-- Name: oauth_access_tokens oauth_access_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_access_tokens
    ADD CONSTRAINT oauth_access_tokens_pkey PRIMARY KEY (id);


--
-- Name: oauth_applications oauth_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_applications
    ADD CONSTRAINT oauth_applications_pkey PRIMARY KEY (id);


--
-- Name: organization_features organization_features_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_features
    ADD CONSTRAINT organization_features_pkey PRIMARY KEY (id);


--
-- Name: organization_landing_pages organization_landing_pages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_landing_pages
    ADD CONSTRAINT organization_landing_pages_pkey PRIMARY KEY (id);


--
-- Name: organization_manufacturers organization_manufacturers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_manufacturers
    ADD CONSTRAINT organization_manufacturers_pkey PRIMARY KEY (id);


--
-- Name: organization_messages organization_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_messages
    ADD CONSTRAINT organization_messages_pkey PRIMARY KEY (id);


--
-- Name: organization_model_audits organization_model_audits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_model_audits
    ADD CONSTRAINT organization_model_audits_pkey PRIMARY KEY (id);


--
-- Name: organization_roles organization_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_roles
    ADD CONSTRAINT organization_roles_pkey PRIMARY KEY (id);


--
-- Name: organization_saml_configurations organization_saml_configurations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_saml_configurations
    ADD CONSTRAINT organization_saml_configurations_pkey PRIMARY KEY (id);


--
-- Name: organization_signups organization_signups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_signups
    ADD CONSTRAINT organization_signups_pkey PRIMARY KEY (id);


--
-- Name: organization_stolen_messages organization_stolen_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_stolen_messages
    ADD CONSTRAINT organization_stolen_messages_pkey PRIMARY KEY (id);


--
-- Name: organizations organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_pkey PRIMARY KEY (id);


--
-- Name: ownerships ownerships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ownerships
    ADD CONSTRAINT ownerships_pkey PRIMARY KEY (id);


--
-- Name: paints paints_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paints
    ADD CONSTRAINT paints_pkey PRIMARY KEY (id);


--
-- Name: parking_notifications parking_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.parking_notifications
    ADD CONSTRAINT parking_notifications_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: pghero_queries pghero_queries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pghero_queries
    ADD CONSTRAINT pghero_queries_pkey PRIMARY KEY (id);


--
-- Name: pghero_query_stats pghero_query_stats_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pghero_query_stats
    ADD CONSTRAINT pghero_query_stats_pkey PRIMARY KEY (id);


--
-- Name: pos_registration_matches pos_registration_matches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pos_registration_matches
    ADD CONSTRAINT pos_registration_matches_pkey PRIMARY KEY (id);


--
-- Name: primary_activities primary_activities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.primary_activities
    ADD CONSTRAINT primary_activities_pkey PRIMARY KEY (id);


--
-- Name: public_images public_images_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.public_images
    ADD CONSTRAINT public_images_pkey PRIMARY KEY (id);


--
-- Name: rear_gear_types rear_gear_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rear_gear_types
    ADD CONSTRAINT rear_gear_types_pkey PRIMARY KEY (id);


--
-- Name: recovery_displays recovery_displays_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recovery_displays
    ADD CONSTRAINT recovery_displays_pkey PRIMARY KEY (id);


--
-- Name: sales sales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_pkey PRIMARY KEY (id);


--
-- Name: social_accounts social_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_accounts
    ADD CONSTRAINT social_accounts_pkey PRIMARY KEY (id);


--
-- Name: social_posts social_posts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_posts
    ADD CONSTRAINT social_posts_pkey PRIMARY KEY (id);


--
-- Name: sso_identities sso_identities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sso_identities
    ADD CONSTRAINT sso_identities_pkey PRIMARY KEY (id);


--
-- Name: states states_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.states
    ADD CONSTRAINT states_pkey PRIMARY KEY (id);


--
-- Name: stolen_records stolen_bike_descriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stolen_records
    ADD CONSTRAINT stolen_bike_descriptions_pkey PRIMARY KEY (id);


--
-- Name: stolen_bike_listings stolen_bike_listings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stolen_bike_listings
    ADD CONSTRAINT stolen_bike_listings_pkey PRIMARY KEY (id);


--
-- Name: stolen_notifications stolen_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stolen_notifications
    ADD CONSTRAINT stolen_notifications_pkey PRIMARY KEY (id);


--
-- Name: strava_activities strava_activities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_activities
    ADD CONSTRAINT strava_activities_pkey PRIMARY KEY (id);


--
-- Name: strava_gears strava_gears_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_gears
    ADD CONSTRAINT strava_gears_pkey PRIMARY KEY (id);


--
-- Name: strava_integrations strava_integrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.strava_integrations
    ADD CONSTRAINT strava_integrations_pkey PRIMARY KEY (id);


--
-- Name: stripe_events stripe_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_events
    ADD CONSTRAINT stripe_events_pkey PRIMARY KEY (id);


--
-- Name: stripe_prices stripe_prices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_prices
    ADD CONSTRAINT stripe_prices_pkey PRIMARY KEY (id);


--
-- Name: stripe_subscriptions stripe_subscriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stripe_subscriptions
    ADD CONSTRAINT stripe_subscriptions_pkey PRIMARY KEY (id);


--
-- Name: superuser_abilities superuser_abilities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.superuser_abilities
    ADD CONSTRAINT superuser_abilities_pkey PRIMARY KEY (id);


--
-- Name: suspicious_duplicates suspicious_duplicates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suspicious_duplicates
    ADD CONSTRAINT suspicious_duplicates_pkey PRIMARY KEY (id);


--
-- Name: theft_alert_plans theft_alert_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alert_plans
    ADD CONSTRAINT theft_alert_plans_pkey PRIMARY KEY (id);


--
-- Name: theft_alerts theft_alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alerts
    ADD CONSTRAINT theft_alerts_pkey PRIMARY KEY (id);


--
-- Name: user_alerts user_alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_alerts
    ADD CONSTRAINT user_alerts_pkey PRIMARY KEY (id);


--
-- Name: user_bans user_bans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_bans
    ADD CONSTRAINT user_bans_pkey PRIMARY KEY (id);


--
-- Name: user_emails user_emails_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_emails
    ADD CONSTRAINT user_emails_pkey PRIMARY KEY (id);


--
-- Name: user_phones user_phones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_phones
    ADD CONSTRAINT user_phones_pkey PRIMARY KEY (id);


--
-- Name: user_registration_organizations user_registration_organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_registration_organizations
    ADD CONSTRAINT user_registration_organizations_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: vehicle_specifications vehicle_specifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vehicle_specifications
    ADD CONSTRAINT vehicle_specifications_pkey PRIMARY KEY (id);


--
-- Name: wheel_sizes wheel_sizes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wheel_sizes
    ADD CONSTRAINT wheel_sizes_pkey PRIMARY KEY (id);


--
-- Name: index_action_mailbox_inbound_emails_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_action_mailbox_inbound_emails_uniqueness ON public.action_mailbox_inbound_emails USING btree (message_id, message_checksum);


--
-- Name: index_action_text_rich_texts_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_action_text_rich_texts_uniqueness ON public.action_text_rich_texts USING btree (record_type, record_id, name);


--
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_address_records_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_address_records_on_bike_id ON public.address_records USING btree (bike_id) WHERE (bike_id IS NOT NULL);


--
-- Name: index_address_records_on_country_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_address_records_on_country_id ON public.address_records USING btree (country_id);


--
-- Name: index_address_records_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_address_records_on_organization_id ON public.address_records USING btree (organization_id) WHERE (organization_id IS NOT NULL);


--
-- Name: index_address_records_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_address_records_on_user_id ON public.address_records USING btree (user_id) WHERE (user_id IS NOT NULL);


--
-- Name: index_alert_images_on_stolen_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_alert_images_on_stolen_record_id ON public.alert_images USING btree (stolen_record_id);


--
-- Name: index_ambassador_tasks_on_title; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_ambassador_tasks_on_title ON public.ambassador_tasks USING btree (title);


--
-- Name: index_b_params_on_bike_owner_email_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_b_params_on_bike_owner_email_trgm ON public.b_params USING gin ((((params -> 'bike'::text) ->> 'owner_email'::text)) public.gin_trgm_ops);


--
-- Name: index_b_params_on_created_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_b_params_on_created_bike_id ON public.b_params USING btree (created_bike_id);


--
-- Name: index_b_params_on_creator_id_without_bike; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_b_params_on_creator_id_without_bike ON public.b_params USING btree (creator_id) WHERE (created_bike_id IS NULL);


--
-- Name: index_b_params_on_email_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_b_params_on_email_trgm ON public.b_params USING gin (email public.gin_trgm_ops) WHERE (created_bike_id IS NULL);


--
-- Name: index_b_params_on_id_token; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_b_params_on_id_token ON public.b_params USING btree (id_token);


--
-- Name: index_b_params_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_b_params_on_organization_id ON public.b_params USING btree (organization_id);


--
-- Name: index_bike_organization_notes_on_bike_id_and_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_bike_organization_notes_on_bike_id_and_organization_id ON public.bike_organization_notes USING btree (bike_id, organization_id);


--
-- Name: index_bike_organizations_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_organizations_on_bike_id ON public.bike_organizations USING btree (bike_id);


--
-- Name: index_bike_organizations_on_bike_id_and_organization_id_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_bike_organizations_on_bike_id_and_organization_id_unique ON public.bike_organizations USING btree (bike_id, organization_id) WHERE (deleted_at IS NULL);


--
-- Name: index_bike_organizations_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_organizations_on_organization_id ON public.bike_organizations USING btree (organization_id);


--
-- Name: index_bike_sticker_updates_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_sticker_updates_on_bike_id ON public.bike_sticker_updates USING btree (bike_id);


--
-- Name: index_bike_sticker_updates_on_bike_sticker_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_sticker_updates_on_bike_sticker_id ON public.bike_sticker_updates USING btree (bike_sticker_id);


--
-- Name: index_bike_sticker_updates_on_bulk_import_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_sticker_updates_on_bulk_import_id ON public.bike_sticker_updates USING btree (bulk_import_id);


--
-- Name: index_bike_sticker_updates_on_export_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_sticker_updates_on_export_id ON public.bike_sticker_updates USING btree (export_id);


--
-- Name: index_bike_sticker_updates_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_sticker_updates_on_organization_id ON public.bike_sticker_updates USING btree (organization_id);


--
-- Name: index_bike_sticker_updates_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_sticker_updates_on_user_id ON public.bike_sticker_updates USING btree (user_id);


--
-- Name: index_bike_stickers_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_stickers_on_bike_id ON public.bike_stickers USING btree (bike_id);


--
-- Name: index_bike_stickers_on_bike_sticker_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_stickers_on_bike_sticker_batch_id ON public.bike_stickers USING btree (bike_sticker_batch_id);


--
-- Name: index_bike_stickers_on_code_integer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_stickers_on_code_integer ON public.bike_stickers USING btree (code_integer);


--
-- Name: index_bike_stickers_on_code_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_stickers_on_code_trgm ON public.bike_stickers USING gin (code public.gin_trgm_ops);


--
-- Name: index_bike_versions_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_versions_on_bike_id ON public.bike_versions USING btree (bike_id);


--
-- Name: index_bike_versions_on_manufacturer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_versions_on_manufacturer_id ON public.bike_versions USING btree (manufacturer_id);


--
-- Name: index_bike_versions_on_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_versions_on_owner_id ON public.bike_versions USING btree (owner_id);


--
-- Name: index_bike_versions_on_primary_activity_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bike_versions_on_primary_activity_id ON public.bike_versions USING btree (primary_activity_id);


--
-- Name: index_bikebook_models_on_catalog_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_bikebook_models_on_catalog_id ON public.bikebook_models USING btree (catalog_id);


--
-- Name: index_bikebook_models_on_manufacturer_id_and_model_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikebook_models_on_manufacturer_id_and_model_slug ON public.bikebook_models USING btree (manufacturer_id, model_slug);


--
-- Name: index_bikes_current_listing_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_current_listing_order ON public.bikes USING btree (listing_order DESC) WHERE ((example = false) AND (user_hidden = false) AND (likely_spam = false) AND (deleted_at IS NULL));


--
-- Name: index_bikes_current_manufacturer_listing_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_current_manufacturer_listing_order ON public.bikes USING btree (manufacturer_id, listing_order DESC) WHERE ((example = false) AND (user_hidden = false) AND (likely_spam = false) AND (deleted_at IS NULL));


--
-- Name: index_bikes_current_stolen_or_impounded_on_location; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_current_stolen_or_impounded_on_location ON public.bikes USING btree (latitude, longitude) WHERE ((status = ANY (ARRAY[1, 3])) AND (example = false) AND (user_hidden = false) AND (likely_spam = false) AND (deleted_at IS NULL));


--
-- Name: index_bikes_on_creation_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_creation_organization_id ON public.bikes USING btree (creation_organization_id) WHERE (creation_organization_id IS NOT NULL);


--
-- Name: index_bikes_on_current_ownership_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_current_ownership_id ON public.bikes USING btree (current_ownership_id);


--
-- Name: index_bikes_on_current_stolen_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_current_stolen_record_id ON public.bikes USING btree (current_stolen_record_id) WHERE (current_stolen_record_id IS NOT NULL);


--
-- Name: index_bikes_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_deleted_at ON public.bikes USING btree (deleted_at) WHERE (deleted_at IS NOT NULL);


--
-- Name: index_bikes_on_example; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_example ON public.bikes USING btree (example) WHERE (example IS NOT NULL);


--
-- Name: index_bikes_on_latitude_and_longitude; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_latitude_and_longitude ON public.bikes USING btree (latitude, longitude);


--
-- Name: index_bikes_on_listing_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_listing_order ON public.bikes USING btree (listing_order DESC);


--
-- Name: index_bikes_on_lower_frame_model; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_lower_frame_model ON public.bikes USING btree ("left"(lower(frame_model), 255));


--
-- Name: index_bikes_on_lower_mnfg_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_lower_mnfg_name ON public.bikes USING btree (lower((mnfg_name)::text));


--
-- Name: index_bikes_on_manufacturer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_manufacturer_id ON public.bikes USING btree (manufacturer_id);


--
-- Name: index_bikes_on_model_audit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_model_audit_id ON public.bikes USING btree (model_audit_id) WHERE (model_audit_id IS NOT NULL);


--
-- Name: index_bikes_on_owner_email_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_owner_email_trgm ON public.bikes USING gin (owner_email public.gin_trgm_ops);


--
-- Name: index_bikes_on_primary_activity_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_primary_activity_id ON public.bikes USING btree (primary_activity_id) WHERE (primary_activity_id IS NOT NULL);


--
-- Name: index_bikes_on_primary_frame_color_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_primary_frame_color_id ON public.bikes USING btree (primary_frame_color_id);


--
-- Name: index_bikes_on_search_vector; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_search_vector ON public.bikes USING gin (search_vector);


--
-- Name: index_bikes_on_secondary_frame_color_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_secondary_frame_color_id ON public.bikes USING btree (secondary_frame_color_id) WHERE (secondary_frame_color_id IS NOT NULL);


--
-- Name: index_bikes_on_serial_normalized_no_space_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_serial_normalized_no_space_trgm ON public.bikes USING gin (serial_normalized_no_space public.gin_trgm_ops) WHERE ((example = false) AND (user_hidden = false) AND (likely_spam = false) AND (deleted_at IS NULL));


--
-- Name: index_bikes_on_serial_normalized_tsvector; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_serial_normalized_tsvector ON public.bikes USING gin (to_tsvector('simple'::regconfig, (serial_normalized)::text)) WHERE ((example = false) AND (user_hidden = false) AND (likely_spam = false) AND (deleted_at IS NULL));


--
-- Name: index_bikes_on_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_status ON public.bikes USING btree (status);


--
-- Name: index_bikes_on_tertiary_frame_color_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_tertiary_frame_color_id ON public.bikes USING btree (tertiary_frame_color_id) WHERE (tertiary_frame_color_id IS NOT NULL);


--
-- Name: index_bikes_on_user_hidden; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bikes_on_user_hidden ON public.bikes USING btree (user_hidden) WHERE (user_hidden IS NOT NULL);


--
-- Name: index_blog_content_tags_on_blog_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blog_content_tags_on_blog_id ON public.blog_content_tags USING btree (blog_id);


--
-- Name: index_blog_content_tags_on_content_tag_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blog_content_tags_on_content_tag_id ON public.blog_content_tags USING btree (content_tag_id);


--
-- Name: index_bug_report_replies_on_bug_report_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_report_replies_on_bug_report_id ON public.bug_report_replies USING btree (bug_report_id);


--
-- Name: index_bug_report_replies_on_inbound_email_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_report_replies_on_inbound_email_id ON public.bug_report_replies USING btree (inbound_email_id);


--
-- Name: index_bug_report_replies_on_message_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_report_replies_on_message_id ON public.bug_report_replies USING btree (message_id);


--
-- Name: index_bug_report_replies_on_notification_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_report_replies_on_notification_id ON public.bug_report_replies USING btree (notification_id);


--
-- Name: index_bug_reports_on_feedback_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_feedback_id ON public.bug_reports USING btree (feedback_id);


--
-- Name: index_bug_reports_on_inbound_email_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_inbound_email_id ON public.bug_reports USING btree (inbound_email_id);


--
-- Name: index_bug_reports_on_message_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_message_id ON public.bug_reports USING btree (message_id);


--
-- Name: index_bug_reports_on_receiver; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_receiver ON public.bug_reports USING btree (receiver);


--
-- Name: index_bug_reports_on_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_status ON public.bug_reports USING btree (status);


--
-- Name: index_bug_reports_on_tags; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_tags ON public.bug_reports USING gin (tags);


--
-- Name: index_bug_reports_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bug_reports_on_user_id ON public.bug_reports USING btree (user_id);


--
-- Name: index_components_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_components_on_bike_id ON public.components USING btree (bike_id);


--
-- Name: index_components_on_bike_version_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_components_on_bike_version_id ON public.components USING btree (bike_version_id);


--
-- Name: index_components_on_manufacturer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_components_on_manufacturer_id ON public.components USING btree (manufacturer_id);


--
-- Name: index_customer_contacts_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_customer_contacts_on_bike_id ON public.customer_contacts USING btree (bike_id);


--
-- Name: index_education_course_acknowledgments_on_b_param_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_course_acknowledgments_on_b_param_id ON public.education_course_acknowledgments USING btree (b_param_id);


--
-- Name: index_education_course_acknowledgments_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_course_acknowledgments_on_bike_id ON public.education_course_acknowledgments USING btree (bike_id);


--
-- Name: index_education_course_acknowledgments_on_education_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_course_acknowledgments_on_education_course_id ON public.education_course_acknowledgments USING btree (education_course_id);


--
-- Name: index_education_course_acknowledgments_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_course_acknowledgments_on_user_id ON public.education_course_acknowledgments USING btree (user_id);


--
-- Name: index_education_course_acknowledgments_one_per_b_param; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_education_course_acknowledgments_one_per_b_param ON public.education_course_acknowledgments USING btree (b_param_id) WHERE (b_param_id IS NOT NULL);


--
-- Name: index_education_course_acknowledgments_pending; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_course_acknowledgments_pending ON public.education_course_acknowledgments USING btree (b_param_id) WHERE (acknowledged_at IS NULL);


--
-- Name: index_education_course_pages_on_education_course_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_course_pages_on_education_course_id ON public.education_course_pages USING btree (education_course_id);


--
-- Name: index_education_courses_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_courses_on_deleted_at ON public.education_courses USING btree (deleted_at);


--
-- Name: index_education_courses_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_education_courses_on_organization_id ON public.education_courses USING btree (organization_id);


--
-- Name: index_education_courses_one_active_default; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_education_courses_one_active_default ON public.education_courses USING btree (((organization_id IS NULL))) WHERE ((organization_id IS NULL) AND (start_at IS NOT NULL) AND (end_at IS NULL) AND (deleted_at IS NULL));


--
-- Name: index_education_courses_one_active_per_org; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_education_courses_one_active_per_org ON public.education_courses USING btree (organization_id) WHERE ((start_at IS NOT NULL) AND (end_at IS NULL) AND (deleted_at IS NULL));


--
-- Name: index_education_courses_one_draft_default; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_education_courses_one_draft_default ON public.education_courses USING btree (((organization_id IS NULL))) WHERE ((organization_id IS NULL) AND (start_at IS NULL) AND (deleted_at IS NULL));


--
-- Name: index_education_courses_one_draft_per_org; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_education_courses_one_draft_per_org ON public.education_courses USING btree (organization_id) WHERE ((start_at IS NULL) AND (organization_id IS NOT NULL) AND (deleted_at IS NULL));


--
-- Name: index_email_bans_on_user_email_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_email_bans_on_user_email_id ON public.email_bans USING btree (user_email_id);


--
-- Name: index_email_bans_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_email_bans_on_user_id ON public.email_bans USING btree (user_id);


--
-- Name: index_email_domains_on_domain_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_email_domains_on_domain_trgm ON public.email_domains USING gin (domain public.gin_trgm_ops);


--
-- Name: index_email_domains_on_domain_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_email_domains_on_domain_unique ON public.email_domains USING btree (domain) WHERE (deleted_at IS NULL);


--
-- Name: index_exchange_rates_on_from_and_to; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_exchange_rates_on_from_and_to ON public.exchange_rates USING btree ("from", "to");


--
-- Name: index_exports_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_exports_on_organization_id ON public.exports USING btree (organization_id);


--
-- Name: index_external_registry_bikes_on_country_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_external_registry_bikes_on_country_id ON public.external_registry_bikes USING btree (country_id);


--
-- Name: index_external_registry_bikes_on_external_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_external_registry_bikes_on_external_id ON public.external_registry_bikes USING btree (external_id);


--
-- Name: index_external_registry_bikes_on_serial_normalized; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_external_registry_bikes_on_serial_normalized ON public.external_registry_bikes USING btree (serial_normalized);


--
-- Name: index_external_registry_bikes_on_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_external_registry_bikes_on_type ON public.external_registry_bikes USING btree (type);


--
-- Name: index_feedbacks_on_mailchimp_datum_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_feedbacks_on_mailchimp_datum_id ON public.feedbacks USING btree (mailchimp_datum_id);


--
-- Name: index_feedbacks_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_feedbacks_on_user_id ON public.feedbacks USING btree (user_id);


--
-- Name: index_flipper_features_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_flipper_features_on_key ON public.flipper_features USING btree (key);


--
-- Name: index_flipper_gates_on_feature_key_and_key_and_value; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_flipper_gates_on_feature_key_and_key_and_value ON public.flipper_gates USING btree (feature_key, key, value);


--
-- Name: index_graduated_notifications_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_graduated_notifications_on_bike_id ON public.graduated_notifications USING btree (bike_id);


--
-- Name: index_graduated_notifications_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_graduated_notifications_on_organization_id ON public.graduated_notifications USING btree (organization_id);


--
-- Name: index_graduated_notifications_on_primary_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_graduated_notifications_on_primary_bike_id ON public.graduated_notifications USING btree (primary_bike_id);


--
-- Name: index_graduated_notifications_on_primary_notification_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_graduated_notifications_on_primary_notification_id ON public.graduated_notifications USING btree (primary_notification_id);


--
-- Name: index_graduated_notifications_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_graduated_notifications_on_user_id ON public.graduated_notifications USING btree (user_id);


--
-- Name: index_hot_sheet_configurations_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_hot_sheet_configurations_on_organization_id ON public.hot_sheet_configurations USING btree (organization_id);


--
-- Name: index_hot_sheets_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_hot_sheets_on_organization_id ON public.hot_sheets USING btree (organization_id);


--
-- Name: index_impound_claims_on_bike_claimed_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_claims_on_bike_claimed_id ON public.impound_claims USING btree (bike_claimed_id);


--
-- Name: index_impound_claims_on_bike_submitting_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_claims_on_bike_submitting_id ON public.impound_claims USING btree (bike_submitting_id);


--
-- Name: index_impound_claims_on_impound_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_claims_on_impound_record_id ON public.impound_claims USING btree (impound_record_id);


--
-- Name: index_impound_claims_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_claims_on_organization_id ON public.impound_claims USING btree (organization_id);


--
-- Name: index_impound_claims_on_stolen_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_claims_on_stolen_record_id ON public.impound_claims USING btree (stolen_record_id);


--
-- Name: index_impound_claims_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_claims_on_user_id ON public.impound_claims USING btree (user_id);


--
-- Name: index_impound_record_updates_on_impound_claim_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_record_updates_on_impound_claim_id ON public.impound_record_updates USING btree (impound_claim_id);


--
-- Name: index_impound_record_updates_on_impound_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_record_updates_on_impound_record_id ON public.impound_record_updates USING btree (impound_record_id);


--
-- Name: index_impound_records_on_address_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_records_on_address_record_id ON public.impound_records USING btree (address_record_id);


--
-- Name: index_impound_records_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_records_on_bike_id ON public.impound_records USING btree (bike_id);


--
-- Name: index_impound_records_on_impounded_from_address_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_records_on_impounded_from_address_record_id ON public.impound_records USING btree (impounded_from_address_record_id) WHERE (impounded_from_address_record_id IS NOT NULL);


--
-- Name: index_impound_records_on_location_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_records_on_location_id ON public.impound_records USING btree (location_id);


--
-- Name: index_impound_records_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_records_on_organization_id ON public.impound_records USING btree (organization_id);


--
-- Name: index_impound_records_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_impound_records_on_user_id ON public.impound_records USING btree (user_id);


--
-- Name: index_invoice_organization_features_on_invoice_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invoice_organization_features_on_invoice_id ON public.invoice_organization_features USING btree (invoice_id);


--
-- Name: index_invoice_organization_features_on_organization_feature_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invoice_organization_features_on_organization_feature_id ON public.invoice_organization_features USING btree (organization_feature_id);


--
-- Name: index_invoices_on_first_invoice_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invoices_on_first_invoice_id ON public.invoices USING btree (first_invoice_id);


--
-- Name: index_invoices_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invoices_on_organization_id ON public.invoices USING btree (organization_id);


--
-- Name: index_locations_on_address_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_locations_on_address_record_id ON public.locations USING btree (address_record_id);


--
-- Name: index_locks_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_locks_on_user_id ON public.locks USING btree (user_id);


--
-- Name: index_mailchimp_data_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_mailchimp_data_on_user_id ON public.mailchimp_data USING btree (user_id);


--
-- Name: index_marketplace_listings_on_address_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_listings_on_address_record_id ON public.marketplace_listings USING btree (address_record_id);


--
-- Name: index_marketplace_listings_on_buyer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_listings_on_buyer_id ON public.marketplace_listings USING btree (buyer_id);


--
-- Name: index_marketplace_listings_on_item; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_listings_on_item ON public.marketplace_listings USING btree (item_type, item_id);


--
-- Name: index_marketplace_listings_on_seller_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_listings_on_seller_id ON public.marketplace_listings USING btree (seller_id);


--
-- Name: index_marketplace_listings_on_seller_member; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_listings_on_seller_member ON public.marketplace_listings USING btree (seller_member) WHERE seller_member;


--
-- Name: index_marketplace_messages_on_initial_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_messages_on_initial_record_id ON public.marketplace_messages USING btree (initial_record_id);


--
-- Name: index_marketplace_messages_on_marketplace_listing_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_messages_on_marketplace_listing_id ON public.marketplace_messages USING btree (marketplace_listing_id);


--
-- Name: index_marketplace_messages_on_receiver_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_messages_on_receiver_id ON public.marketplace_messages USING btree (receiver_id);


--
-- Name: index_marketplace_messages_on_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_marketplace_messages_on_sender_id ON public.marketplace_messages USING btree (sender_id);


--
-- Name: index_memberships_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_memberships_on_user_id ON public.memberships USING btree (user_id);


--
-- Name: index_model_attestations_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_model_attestations_on_organization_id ON public.model_attestations USING btree (organization_id);


--
-- Name: index_model_audits_on_manufacturer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_model_audits_on_manufacturer_id ON public.model_audits USING btree (manufacturer_id);


--
-- Name: index_normalized_serial_segments_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_normalized_serial_segments_on_bike_id ON public.normalized_serial_segments USING btree (bike_id);


--
-- Name: index_normalized_serial_segments_on_duplicate_bike_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_normalized_serial_segments_on_duplicate_bike_group_id ON public.normalized_serial_segments USING btree (duplicate_bike_group_id);


--
-- Name: index_normalized_serial_segments_on_segment; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_normalized_serial_segments_on_segment ON public.normalized_serial_segments USING btree (segment);


--
-- Name: index_notifications_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_bike_id ON public.notifications USING btree (bike_id);


--
-- Name: index_notifications_on_message_channel_target_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_message_channel_target_trgm ON public.notifications USING gin (message_channel_target public.gin_trgm_ops);


--
-- Name: index_notifications_on_notifiable_type_and_notifiable_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_notifiable_type_and_notifiable_id ON public.notifications USING btree (notifiable_type, notifiable_id);


--
-- Name: index_notifications_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_user_id ON public.notifications USING btree (user_id);


--
-- Name: index_oauth_access_grants_on_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_oauth_access_grants_on_token ON public.oauth_access_grants USING btree (token);


--
-- Name: index_oauth_access_tokens_on_refresh_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_oauth_access_tokens_on_refresh_token ON public.oauth_access_tokens USING btree (refresh_token);


--
-- Name: index_oauth_access_tokens_on_resource_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_oauth_access_tokens_on_resource_owner_id ON public.oauth_access_tokens USING btree (resource_owner_id);


--
-- Name: index_oauth_access_tokens_on_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_oauth_access_tokens_on_token ON public.oauth_access_tokens USING btree (token);


--
-- Name: index_oauth_applications_on_owner_id_and_owner_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_oauth_applications_on_owner_id_and_owner_type ON public.oauth_applications USING btree (owner_id, owner_type);


--
-- Name: index_oauth_applications_on_uid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_oauth_applications_on_uid ON public.oauth_applications USING btree (uid);


--
-- Name: index_organization_landing_pages_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_organization_landing_pages_on_organization_id ON public.organization_landing_pages USING btree (organization_id);


--
-- Name: index_organization_manufacturers_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_manufacturers_on_organization_id ON public.organization_manufacturers USING btree (organization_id);


--
-- Name: index_organization_messages_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_messages_on_bike_id ON public.organization_messages USING btree (bike_id);


--
-- Name: index_organization_messages_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_messages_on_organization_id ON public.organization_messages USING btree (organization_id);


--
-- Name: index_organization_messages_on_receiver_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_messages_on_receiver_id ON public.organization_messages USING btree (receiver_id);


--
-- Name: index_organization_messages_on_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_messages_on_sender_id ON public.organization_messages USING btree (sender_id);


--
-- Name: index_organization_model_audits_on_model_audit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_model_audits_on_model_audit_id ON public.organization_model_audits USING btree (model_audit_id);


--
-- Name: index_organization_model_audits_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_model_audits_on_organization_id ON public.organization_model_audits USING btree (organization_id);


--
-- Name: index_organization_roles_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_roles_on_organization_id ON public.organization_roles USING btree (organization_id);


--
-- Name: index_organization_roles_on_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_roles_on_sender_id ON public.organization_roles USING btree (sender_id);


--
-- Name: index_organization_roles_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_roles_on_user_id ON public.organization_roles USING btree (user_id);


--
-- Name: index_organization_saml_configurations_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_organization_saml_configurations_on_organization_id ON public.organization_saml_configurations USING btree (organization_id);


--
-- Name: index_organization_signups_on_id_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_organization_signups_on_id_token ON public.organization_signups USING btree (id_token);


--
-- Name: index_organization_signups_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_signups_on_organization_id ON public.organization_signups USING btree (organization_id);


--
-- Name: index_organization_stolen_messages_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organization_stolen_messages_on_organization_id ON public.organization_stolen_messages USING btree (organization_id);


--
-- Name: index_organizations_on_location_latitude_and_location_longitude; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organizations_on_location_latitude_and_location_longitude ON public.organizations USING btree (location_latitude, location_longitude);


--
-- Name: index_organizations_on_manufacturer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organizations_on_manufacturer_id ON public.organizations USING btree (manufacturer_id);


--
-- Name: index_organizations_on_parent_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organizations_on_parent_organization_id ON public.organizations USING btree (parent_organization_id);


--
-- Name: index_organizations_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_organizations_on_slug ON public.organizations USING btree (slug);


--
-- Name: index_organizations_on_user_email_domain; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_organizations_on_user_email_domain ON public.organizations USING btree (user_email_domain);


--
-- Name: index_ownerships_on_address_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_address_record_id ON public.ownerships USING btree (address_record_id);


--
-- Name: index_ownerships_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_bike_id ON public.ownerships USING btree (bike_id);


--
-- Name: index_ownerships_on_bulk_import_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_bulk_import_id ON public.ownerships USING btree (bulk_import_id);


--
-- Name: index_ownerships_on_creator_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_creator_id ON public.ownerships USING btree (creator_id);


--
-- Name: index_ownerships_on_doorkeeper_app_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_doorkeeper_app_id ON public.ownerships USING btree (doorkeeper_app_id);


--
-- Name: index_ownerships_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_organization_id ON public.ownerships USING btree (organization_id);


--
-- Name: index_ownerships_on_owner_email_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_owner_email_trgm ON public.ownerships USING gin (owner_email public.gin_trgm_ops);


--
-- Name: index_ownerships_on_sale_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_sale_id ON public.ownerships USING btree (sale_id);


--
-- Name: index_ownerships_on_user_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ownerships_on_user_id_and_id ON public.ownerships USING btree (user_id, id) WHERE (user_id IS NOT NULL);


--
-- Name: index_parking_notifications_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_parking_notifications_on_bike_id ON public.parking_notifications USING btree (bike_id);


--
-- Name: index_parking_notifications_on_impound_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_parking_notifications_on_impound_record_id ON public.parking_notifications USING btree (impound_record_id);


--
-- Name: index_parking_notifications_on_initial_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_parking_notifications_on_initial_record_id ON public.parking_notifications USING btree (initial_record_id);


--
-- Name: index_parking_notifications_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_parking_notifications_on_organization_id ON public.parking_notifications USING btree (organization_id);


--
-- Name: index_parking_notifications_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_parking_notifications_on_user_id ON public.parking_notifications USING btree (user_id);


--
-- Name: index_payments_on_membership_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_membership_id ON public.payments USING btree (membership_id);


--
-- Name: index_payments_on_stripe_subscription_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_stripe_subscription_id ON public.payments USING btree (stripe_subscription_id);


--
-- Name: index_payments_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_user_id ON public.payments USING btree (user_id);


--
-- Name: index_pghero_queries_on_query; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pghero_queries_on_query ON public.pghero_queries USING hash (query);


--
-- Name: index_pghero_query_stats_on_database_and_captured_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pghero_query_stats_on_database_and_captured_at ON public.pghero_query_stats USING btree (database, captured_at);


--
-- Name: index_pos_registration_matches_on_bike_id_and_pos_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_pos_registration_matches_on_bike_id_and_pos_bike_id ON public.pos_registration_matches USING btree (bike_id, pos_bike_id);


--
-- Name: index_pos_registration_matches_on_duplicate_bike_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pos_registration_matches_on_duplicate_bike_group_id ON public.pos_registration_matches USING btree (duplicate_bike_group_id);


--
-- Name: index_pos_registration_matches_on_merger_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pos_registration_matches_on_merger_id ON public.pos_registration_matches USING btree (merger_id);


--
-- Name: index_pos_registration_matches_on_pos_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pos_registration_matches_on_pos_bike_id ON public.pos_registration_matches USING btree (pos_bike_id);


--
-- Name: index_primary_activities_on_primary_activity_family_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_primary_activities_on_primary_activity_family_id ON public.primary_activities USING btree (primary_activity_family_id);


--
-- Name: index_public_images_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_public_images_on_created_at ON public.public_images USING btree (created_at);


--
-- Name: index_public_images_on_imageable_id_and_imageable_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_public_images_on_imageable_id_and_imageable_type ON public.public_images USING btree (imageable_id, imageable_type);


--
-- Name: index_recovery_displays_on_stolen_record_id_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_recovery_displays_on_stolen_record_id_unique ON public.recovery_displays USING btree (stolen_record_id);


--
-- Name: index_social_accounts_on_screen_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_social_accounts_on_screen_name ON public.social_accounts USING btree (screen_name);


--
-- Name: index_social_posts_on_original_post_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_social_posts_on_original_post_id ON public.social_posts USING btree (original_post_id);


--
-- Name: index_social_posts_on_social_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_social_posts_on_social_account_id ON public.social_posts USING btree (social_account_id);


--
-- Name: index_social_posts_on_stolen_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_social_posts_on_stolen_record_id ON public.social_posts USING btree (stolen_record_id);


--
-- Name: index_sso_identities_on_organization_id_and_provider_and_uid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_sso_identities_on_organization_id_and_provider_and_uid ON public.sso_identities USING btree (organization_id, provider, uid);


--
-- Name: index_sso_identities_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sso_identities_on_user_id ON public.sso_identities USING btree (user_id);


--
-- Name: index_stolen_records_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stolen_records_on_bike_id ON public.stolen_records USING btree (bike_id);


--
-- Name: index_stolen_records_on_latitude_and_longitude; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stolen_records_on_latitude_and_longitude ON public.stolen_records USING btree (latitude, longitude);


--
-- Name: index_strava_activities_on_strava_integration_id_and_strava_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_strava_activities_on_strava_integration_id_and_strava_id ON public.strava_activities USING btree (strava_integration_id, strava_id);


--
-- Name: index_strava_gears_on_item_type_and_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_strava_gears_on_item_type_and_item_id ON public.strava_gears USING btree (item_type, item_id) WHERE (item_id IS NOT NULL);


--
-- Name: index_strava_gears_on_strava_integration_id_and_strava_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_strava_gears_on_strava_integration_id_and_strava_id ON public.strava_gears USING btree (strava_integration_id, strava_id);


--
-- Name: index_strava_integrations_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_strava_integrations_on_user_id ON public.strava_integrations USING btree (user_id) WHERE (deleted_at IS NULL);


--
-- Name: index_stripe_events_on_stripe_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stripe_events_on_stripe_event_id ON public.stripe_events USING btree (stripe_event_id);


--
-- Name: index_stripe_subscriptions_on_membership_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stripe_subscriptions_on_membership_id ON public.stripe_subscriptions USING btree (membership_id);


--
-- Name: index_stripe_subscriptions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stripe_subscriptions_on_user_id ON public.stripe_subscriptions USING btree (user_id);


--
-- Name: index_superuser_abilities_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_superuser_abilities_on_user_id ON public.superuser_abilities USING btree (user_id);


--
-- Name: index_suspicious_duplicates_on_bike_id_and_stolen_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_suspicious_duplicates_on_bike_id_and_stolen_bike_id ON public.suspicious_duplicates USING btree (bike_id, stolen_bike_id);


--
-- Name: index_suspicious_duplicates_on_stolen_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_suspicious_duplicates_on_stolen_bike_id ON public.suspicious_duplicates USING btree (stolen_bike_id);


--
-- Name: index_suspicious_duplicates_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_suspicious_duplicates_on_user_id ON public.suspicious_duplicates USING btree (user_id);


--
-- Name: index_theft_alerts_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_theft_alerts_on_bike_id ON public.theft_alerts USING btree (bike_id);


--
-- Name: index_theft_alerts_on_payment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_theft_alerts_on_payment_id ON public.theft_alerts USING btree (payment_id);


--
-- Name: index_theft_alerts_on_stolen_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_theft_alerts_on_stolen_record_id ON public.theft_alerts USING btree (stolen_record_id);


--
-- Name: index_theft_alerts_on_theft_alert_plan_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_theft_alerts_on_theft_alert_plan_id ON public.theft_alerts USING btree (theft_alert_plan_id);


--
-- Name: index_theft_alerts_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_theft_alerts_on_user_id ON public.theft_alerts USING btree (user_id);


--
-- Name: index_user_alerts_on_alertable; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_alerts_on_alertable ON public.user_alerts USING btree (alertable_type, alertable_id);


--
-- Name: index_user_alerts_on_bike_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_alerts_on_bike_id ON public.user_alerts USING btree (bike_id);


--
-- Name: index_user_alerts_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_alerts_on_user_id ON public.user_alerts USING btree (user_id);


--
-- Name: index_user_bans_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_bans_on_user_id ON public.user_bans USING btree (user_id);


--
-- Name: index_user_emails_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_emails_on_email ON public.user_emails USING btree (email);


--
-- Name: index_user_emails_on_email_confirmed; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_emails_on_email_confirmed ON public.user_emails USING btree (email) WHERE (confirmation_token IS NULL);


--
-- Name: index_user_emails_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_emails_on_user_id ON public.user_emails USING btree (user_id);


--
-- Name: index_user_phones_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_phones_on_user_id ON public.user_phones USING btree (user_id);


--
-- Name: index_user_registration_organizations_on_organization_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_registration_organizations_on_organization_id ON public.user_registration_organizations USING btree (organization_id);


--
-- Name: index_user_registration_organizations_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_registration_organizations_on_user_id ON public.user_registration_organizations USING btree (user_id);


--
-- Name: index_users_on_address_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_address_record_id ON public.users USING btree (address_record_id);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_email ON public.users USING btree (email) WHERE (deleted_at IS NULL);


--
-- Name: index_users_on_email_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_email_trgm ON public.users USING gin (email public.gin_trgm_ops) WHERE (deleted_at IS NULL);


--
-- Name: index_users_on_email_without_periods; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_email_without_periods ON public.users USING btree (replace((email)::text, '.'::text, ''::text)) WHERE (deleted_at IS NULL);


--
-- Name: index_users_on_magic_link_token_outstanding; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_magic_link_token_outstanding ON public.users USING btree (magic_link_token) WHERE (magic_link_token IS NOT NULL);


--
-- Name: index_users_on_token_for_password_reset; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_token_for_password_reset ON public.users USING btree (token_for_password_reset);


--
-- Name: index_users_on_username; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_username ON public.users USING btree (username) WHERE (deleted_at IS NULL);


--
-- Name: index_vehicle_specifications_on_bike_obj; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_vehicle_specifications_on_bike_obj ON public.vehicle_specifications USING btree (bike_obj_type, bike_obj_id);


--
-- Name: index_vehicle_specifications_on_bikebook_model_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_vehicle_specifications_on_bikebook_model_id ON public.vehicle_specifications USING btree (bikebook_model_id);


--
-- Name: unique_assignment_to_ambassador; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX unique_assignment_to_ambassador ON public.ambassador_task_assignments USING btree (user_id, ambassador_task_id);


--
-- Name: unique_schema_migrations; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX unique_schema_migrations ON public.schema_migrations USING btree (version);


--
-- Name: bikes_serial_normalized_tsvector; Type: STATISTICS; Schema: public; Owner: -
--

CREATE STATISTICS public.bikes_serial_normalized_tsvector ON to_tsvector('simple'::regconfig, serial_normalized::text) FROM public.bikes;


--
-- Name: bikes bikes_search_vector_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER bikes_search_vector_trigger BEFORE INSERT OR UPDATE OF serial_number, cached_data, all_description ON public.bikes FOR EACH ROW EXECUTE FUNCTION public.bikes_search_vector_update();


--
-- Name: bug_report_replies fk_rails_2b1aeb8a90; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_report_replies
    ADD CONSTRAINT fk_rails_2b1aeb8a90 FOREIGN KEY (bug_report_id) REFERENCES public.bug_reports(id);


--
-- Name: theft_alerts fk_rails_3c23dcdc45; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alerts
    ADD CONSTRAINT fk_rails_3c23dcdc45 FOREIGN KEY (stolen_record_id) REFERENCES public.stolen_records(id) ON DELETE CASCADE;


--
-- Name: theft_alerts fk_rails_4d1dc73022; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alerts
    ADD CONSTRAINT fk_rails_4d1dc73022 FOREIGN KEY (theft_alert_plan_id) REFERENCES public.theft_alert_plans(id) ON DELETE CASCADE;


--
-- Name: theft_alerts fk_rails_58c070cc66; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alerts
    ADD CONSTRAINT fk_rails_58c070cc66 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: ambassador_task_assignments fk_rails_6c31316b38; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ambassador_task_assignments
    ADD CONSTRAINT fk_rails_6c31316b38 FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: theft_alerts fk_rails_6dac5d87d9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.theft_alerts
    ADD CONSTRAINT fk_rails_6dac5d87d9 FOREIGN KEY (payment_id) REFERENCES public.payments(id);


--
-- Name: alert_images fk_rails_95dc479c85; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_images
    ADD CONSTRAINT fk_rails_95dc479c85 FOREIGN KEY (stolen_record_id) REFERENCES public.stolen_records(id);


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: bug_report_replies fk_rails_995726575c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_report_replies
    ADD CONSTRAINT fk_rails_995726575c FOREIGN KEY (inbound_email_id) REFERENCES public.action_mailbox_inbound_emails(id) ON DELETE SET NULL;


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: ambassador_task_assignments fk_rails_d557be2cfa; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ambassador_task_assignments
    ADD CONSTRAINT fk_rails_d557be2cfa FOREIGN KEY (ambassador_task_id) REFERENCES public.ambassador_tasks(id) ON DELETE CASCADE;


--
-- Name: bug_reports fk_rails_fd37ef25f8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bug_reports
    ADD CONSTRAINT fk_rails_fd37ef25f8 FOREIGN KEY (inbound_email_id) REFERENCES public.action_mailbox_inbound_emails(id) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261204162214'),
('20261203100000'),
('20261201170000'),
('20261128170000'),
('20261127201240'),
('20261127170000'),
('20261125171521'),
('20261125162741'),
('20261125050000'),
('20261123074039'),
('20261121050440'),
('20261119180000'),
('20261119102802'),
('20261118155803'),
('20261117051637'),
('20261116222651'),
('20261111155046'),
('20261110154720'),
('20261106120000'),
('20261102171029'),
('20261030102135'),
('20261017210000'),
('20261017200000'),
('20261017174533'),
('20261017174532'),
('20261017120000'),
('20261005170000'),
('20261005120000'),
('20261005003717'),
('20261004230843'),
('20261004225108'),
('20261004180000'),
('20261001170000'),
('20260930161510'),
('20260930161509'),
('20260926005700'),
('20260925220034'),
('20260915181500'),
('20260915110042'),
('20260912102406'),
('20260909120000'),
('20260908163548'),
('20260821100000'),
('20260819120000'),
('20260815152851'),
('20260813100000'),
('20260812200000'),
('20260811085030'),
('20260808224655'),
('20260808120000'),
('20260808100000'),
('20260807153129'),
('20260807132506'),
('20260805093756'),
('20260804100000'),
('20260801100000'),
('20260731100009'),
('20260731100008'),
('20260729180400'),
('20260729085100'),
('20260728220000'),
('20260725192133'),
('20260725155657'),
('20260725155259'),
('20260723120001'),
('20260723120000'),
('20260723000000'),
('20260722120000'),
('20260713120000'),
('20260706180000'),
('20260706164500'),
('20260706164435'),
('20260628175839'),
('20260628175838'),
('20260626162049'),
('20260528152450'),
('20260525162548'),
('20260518093158'),
('20260514182008'),
('20260514085900'),
('20260430122735'),
('20260428142526'),
('20260428000001'),
('20260425103043'),
('20260425000001'),
('20260424000002'),
('20260424000001'),
('20260412183446'),
('20260401211310'),
('20260331160943'),
('20260319153927'),
('20260318211638'),
('20260310045539'),
('20260310031750'),
('20260308002919'),
('20260305025122'),
('20260304181710'),
('20260220053202'),
('20260219190342'),
('20260218010402'),
('20260217170639'),
('20260214163159'),
('20260209164044'),
('20260209164043'),
('20260209164042'),
('20260209032356'),
('20260209031725'),
('20260206174653'),
('20260205050421'),
('20260204180206'),
('20260204054435'),
('20260204050421'),
('20260130170531'),
('20260130162732'),
('20260129220857'),
('20260129122352'),
('20260129122350'),
('20260128220133'),
('20260125184905'),
('20260124024709'),
('20251223233135'),
('20251217162136'),
('20251217161834'),
('20251214194338'),
('20251214194337'),
('20251210194656'),
('20251117204111'),
('20251101041451'),
('20250917185540'),
('20250910182759'),
('20250528154403'),
('20250519154506'),
('20250515190821'),
('20250508151610'),
('20250508151602'),
('20250421153929'),
('20250413160560'),
('20250413160556'),
('20250319024056'),
('20250319010935'),
('20250313035336'),
('20250312225116'),
('20250312171401'),
('20250311144643'),
('20250311013102'),
('20250227195412'),
('20250226182610'),
('20250217173339'),
('20250217173338'),
('20250217173337'),
('20250217173308'),
('20250216191639'),
('20250216183834'),
('20250207221053'),
('20250207193640'),
('20250205135704'),
('20250203011709'),
('20250130185756'),
('20250127224140'),
('20250127223414'),
('20250125023931'),
('20250124230102'),
('20241007164353'),
('20241003155715'),
('20240908151325'),
('20240712181117'),
('20240517161713'),
('20231212025929'),
('20231212023722'),
('20231206022455'),
('20231203021402'),
('20231115201426'),
('20231112013451'),
('20231104191652'),
('20231030150841'),
('20231029220010'),
('20231019173522'),
('20231012212343'),
('20231004171919'),
('20230906203110'),
('20230906200524'),
('20230906180600'),
('20230906000736'),
('20230831222013'),
('20230418192859'),
('20230224234148'),
('20221007123638'),
('20220921170820'),
('20220903183420'),
('20220819205834'),
('20220811174115'),
('20220801162511'),
('20220730171652'),
('20220627165205'),
('20220622004930'),
('20220527162543'),
('20220520180217'),
('20220420145734'),
('20220411165641'),
('20220405173312'),
('20220324004315'),
('20220201213958'),
('20220124192245'),
('20220121230959'),
('20220118221319'),
('20220113194041'),
('20220113194000'),
('20220107041406'),
('20220102160149'),
('20220102153706'),
('20211225005744'),
('20211224053713'),
('20211223213257'),
('20211222230922'),
('20211221010148'),
('20211220193440'),
('20211220183631'),
('20211215163717'),
('20210921181852'),
('20210820220126'),
('20210817204248'),
('20210811141935'),
('20210730172142'),
('20210727212502'),
('20210727021013'),
('20210727011722'),
('20210723222942'),
('20210709164954'),
('20210708151750'),
('20210706220349'),
('20210704190719'),
('20210702204848'),
('20210626220123'),
('20210614175711'),
('20210610185925'),
('20210604191419'),
('20210601175924'),
('20210512162607'),
('20210423200934'),
('20210421174751'),
('20210420161728'),
('20210405200829'),
('20210402214854'),
('20210402214845'),
('20210311160040'),
('20210227163837'),
('20210227162633'),
('20210208203928'),
('20210205191728'),
('20210204223335'),
('20210204191110'),
('20210204184023'),
('20210203164749'),
('20210129214432'),
('20210127191226'),
('20210127173741'),
('20210120162658'),
('20210114030113'),
('20210111220950'),
('20201208002014'),
('20201103001935'),
('20201019200213'),
('20201013204925'),
('20201009210429'),
('20201008204248'),
('20201008202006'),
('20200925175027'),
('20200921203331'),
('20200921165203'),
('20200911230445'),
('20200901181453'),
('20200901165655'),
('20200831194703'),
('20200813221439'),
('20200813154458'),
('20200810163704'),
('20200808175756'),
('20200804180457'),
('20200804172753'),
('20200727213018'),
('20200630200556'),
('20200620172241'),
('20200620171606'),
('20200620170809'),
('20200619234821'),
('20200619141947'),
('20200616144623'),
('20200616144002'),
('20200616144000'),
('20200611040757'),
('20200610194531'),
('20200524214006'),
('20200521144927'),
('20200521143231'),
('20200517001632'),
('20200429174144'),
('20200429004612'),
('20200428203014'),
('20200424222002'),
('20200422171902'),
('20200422161944'),
('20200421230336'),
('20200421191302'),
('20200420181614'),
('20200416202219'),
('20200415161915'),
('20200414055431'),
('20200414055430'),
('20200410183949'),
('20200410043813'),
('20200409201638'),
('20200403234228'),
('20200326192650'),
('20200324221906'),
('20200311160107'),
('20200212203304'),
('20200212022845'),
('20200212000416'),
('20200210234925'),
('20200210225544'),
('20200131175543'),
('20200130220100'),
('20200128144317'),
('20200109005657'),
('20200108232256'),
('20200107234030'),
('20200101211426'),
('20191216054404'),
('20191209160937'),
('20191117123105'),
('20191108195338'),
('20191106210313'),
('20191028130015'),
('20191022143755'),
('20191022123037'),
('20191018140618'),
('20191010182940'),
('20190923181352'),
('20190919145324'),
('20190918143646'),
('20190918121951'),
('20190916191514'),
('20190916190442'),
('20190916190441'),
('20190913132047'),
('20190909190050'),
('20190904161424'),
('20190903145420'),
('20190829221522'),
('20190809214414'),
('20190809200257'),
('20190806214815'),
('20190806170520'),
('20190806155914'),
('20190726183859'),
('20190726160009'),
('20190725172835'),
('20190725141309'),
('20190710230727'),
('20190710203715'),
('20190709011902'),
('20190708181605'),
('20190705230020'),
('20190703194554'),
('20190625151428'),
('20190624171627'),
('20190621183811'),
('20190620203854'),
('20190617193255'),
('20190617193251'),
('20190617174200'),
('20190614223136'),
('20190612183532'),
('20190611223723'),
('20190611203612'),
('20190607174104'),
('20190606214539'),
('20190529024835'),
('20190524191139'),
('20190517200357'),
('20190517161246'),
('20190516222221'),
('20190514155447'),
('20190424001657'),
('20190422221408'),
('20190402230848'),
('20190401233010'),
('20190329233031'),
('20190327164432'),
('20190317191821'),
('20190315213846'),
('20190315183047'),
('20190314182139'),
('20190312185621'),
('20190309021455'),
('20190308235449'),
('20190307232718'),
('20190306232544'),
('20190306223523'),
('20190301020053'),
('20190214192448'),
('20190208195902'),
('20190206044915'),
('20190201214042'),
('20190201193608'),
('20190110210704'),
('20181213224936'),
('20181205180633'),
('20181204215943'),
('20181130200131'),
('20180918220604'),
('20180911215238'),
('20180818194244'),
('20180813023344'),
('20180813020849'),
('20180813004404'),
('20180806172125'),
('20180804170624'),
('20180803003635'),
('20180802235809'),
('20180801025713'),
('20180801011704'),
('20180801010129'),
('20180731194240'),
('20180730013343'),
('20180706162137'),
('20180624211323'),
('20180624211320'),
('20180624192035'),
('20180225205617'),
('20170731023746'),
('20170618205609'),
('20170617222902'),
('20170503024611'),
('20170227012150'),
('20161222154603'),
('20160923215650'),
('20160923180542'),
('20160913155615'),
('20160910184053'),
('20160910174549'),
('20160901175004'),
('20160813191639'),
('20160808133129'),
('20160714182030'),
('20160711183247'),
('20160631175602'),
('20160630175602'),
('20160630161603'),
('20160629152210'),
('20160614112308'),
('20160529093040'),
('20160509120017'),
('20160509110049'),
('20160425185052'),
('20160406202125'),
('20160320154610'),
('20160317183354'),
('20160314144745'),
('20151122175408'),
('20150916133842'),
('20150903194549'),
('20150805160333'),
('20150701151619'),
('20150518192613'),
('20150507222158'),
('20150402051334'),
('20150325145515'),
('20150321233527'),
('20150208001048'),
('20150127220842'),
('20150123233624'),
('20150122195921'),
('20150111211009'),
('20150111193842'),
('20141231170329'),
('20141224165646'),
('20141217200937'),
('20141217191826'),
('20141210233551'),
('20141210031732'),
('20141210002148'),
('20141110174307'),
('20141105172149'),
('20141031152955'),
('20141030140601'),
('20141026172449'),
('20141025185722'),
('20141010145930'),
('20141008160942'),
('20141006184444'),
('20140916185511'),
('20140916141534'),
('20140907144150'),
('20140903191321'),
('20140902230041'),
('20140830152248'),
('20140817160101'),
('20140809102725'),
('20140720175226'),
('20140713182107'),
('20140706170329'),
('20140629170842'),
('20140629162651'),
('20140629144444'),
('20140621171727'),
('20140621013108'),
('20140615230212'),
('20140614190845'),
('20140526161223'),
('20140526141810'),
('20140525183759'),
('20140525173416'),
('20140525163552'),
('20140524183616'),
('20140523122545'),
('20140510163446'),
('20140510155037'),
('20140507023948'),
('20140504234957'),
('20140426211337'),
('20140313002428'),
('20140312191710'),
('20140301174242'),
('20140227225103'),
('20140225203114'),
('20140204162239'),
('20140122181308'),
('20140122181025'),
('20140116222529'),
('20140116214759'),
('20140115041923'),
('20140114230221'),
('20140113181408'),
('20140112004042'),
('20140111183125'),
('20140111142521'),
('20140109001625'),
('20140108203313'),
('20140108202025'),
('20140108195016'),
('20140106031356'),
('20140105181220'),
('20140104011352'),
('20140103235111'),
('20140103222943'),
('20140103161433'),
('20140103144654'),
('20131229194508'),
('20131227151833'),
('20131227135813'),
('20131227133553'),
('20131227132337'),
('20131221193910'),
('20131219182417'),
('20131218201839'),
('20131216154423'),
('20131213185845'),
('20131212161639'),
('20131211163130'),
('20131205145316'),
('20131204230644'),
('20131202181502'),
('20131117232341'),
('20131105010837'),
('20131101002019'),
('20131031222251'),
('20131030161105'),
('20131030132116'),
('20131029144536'),
('20131029004416'),
('20131018221510'),
('20131013233351'),
('20131013172625'),
('20131013171704'),
('20131009140156'),
('20130905215302'),
('20130903142657'),
('20130821230157'),
('20130821135549'),
('20130821134559'),
('20130820173657'),
('20130820150839'),
('20130820145312'),
('20130809155956'),
('20130807215021'),
('20130807173218'),
('20130802145610'),
('20130729195607'),
('20130729190514'),
('20130729190352'),
('20130725191328'),
('20130724145302'),
('20130718175528'),
('20130717195126'),
('20130716213553'),
('20130714155827'),
('20130711230226'),
('20130711201434'),
('20130711200929'),
('20130709215543'),
('20130709160337'),
('20130630190556'),
('20130629183656'),
('20130629183647'),
('20130629171337'),
('20130629165929'),
('20130629165920'),
('20130629162208'),
('20130629152508'),
('20130629152453'),
('20130628161112'),
('20130621012516'),
('20130619234253'),
('20130613153522'),
('20130613144600'),
('20130607162957'),
('20130604205407'),
('20130524164449'),
('20130522165237'),
('20130517154952'),
('20130515202608'),
('20130515140718'),
('20130515014438'),
('20130511182611'),
('20130511181304'),
('20130511175952'),
('20130510191228'),
('20130510161119'),
('20130510154536'),
('20130510144825'),
('20130509213617'),
('20130508162206'),
('20130507033150'),
('20130506194218'),
('20130506191950'),
('20130424225341'),
('20130424161125'),
('20130424155646'),
('20130424134913'),
('20130422170303'),
('20130422162432'),
('20130422162415'),
('20130422133115'),
('20130420195053'),
('20130403012755'),
('20130329212736'),
('20130318004611'),
('20130315022544'),
('20130314235254'),
('20130314214024'),
('20130314202232'),
('20130314000516'),
('20130312234622'),
('20130312214622'),
('20130308162717'),
('20130227022823'),
('20130226171603'),
('20130226170115'),
('20130226165427'),
('20130225215129'),
('20130225202426'),
('20130225180109'),
('20130220010120'),
('20130217170709'),
('20130217161945'),
('20130217161855'),
('20130214231224'),
('20130214211116'),
('20130214204648'),
('20130213230159'),
('20130212215600'),
('20130210184643'),
('20130210183940'),
('20130210182811'),
('20130206030035'),
('20130128183512'),
('20130128182738'),
('20130126010711'),
('20130126000921'),
('20130125155810'),
('20130120201311'),
('20130116160029'),
('20130111230539'),
('20130111165852'),
('20130111161224'),
('20130111143823'),
('20121223175254'),
('20121223160807'),
('20121223152831'),
('20121223151926'),
('20121218232923'),
('20121218175444'),
('20121218165048'),
('20121218163801'),
('20121218161337'),
('20121216155454'),
('20121124163916'),
('20121122183150'),
('20121117213635'),
('20121114223945'),
('20121114221424'),
('20121111190041'),
('20121108220013'),
('20121107230721'),
('20121103201904'),
('20121103160512'),
('20121102144757'),
('20121101002951'),
('20121101002812'),
('20121031234103'),
('20121031232916'),
('20121030004253'),
('20121029232446'),
('20121029020401'),
('20121028230353'),
('20121012140221'),
('20121010120352'),
('20120914221204'),
('20120914214119'),
('20120914194950'),
('20120914193704'),
('20120913164701'),
('20120912003857'),
('20120911230801'),
('20120911185927'),
('20120911184407'),
('20120911183639'),
('20120911182934');

