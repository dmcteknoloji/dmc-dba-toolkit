-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  DMC DBA Toolkit                                                 ║
-- ╠══════════════════════════════════════════════════════════════════╣
-- ║  Script        : checkpoint-bgwriter-efficiency                  ║
-- ║  Engine        : PostgreSQL 13+ │ Aurora PG │ Cloud SQL PG       ║
-- ║  Category      : health                                          ║
-- ║  Impact        : 🟢 Light  (pg_stat_bgwriter scan)                ║
-- ║  Permissions   : pg_read_all_stats; SELECT on pg_stat_bgwriter   ║
-- ║  Output schema : see docs/OUTPUT_SCHEMAS.md#pg-checkpoint-bgwriter-efficiency ║
-- ║  Inspired by   : PostgreSQL official docs on checkpointer +      ║
-- ║                  bgwriter; the "tune for fewer requested          ║
-- ║                  checkpoints" guidance is widely shared in the   ║
-- ║                  PG community (Bruce Momjian talks, pganalyze    ║
-- ║                  blog) — technique credited.                      ║
-- ║  Maintainer    : Çağlar Özenç — DMC Bilgi Teknolojileri          ║
-- ║  Last updated  : 2026-12-13                                      ║
-- ║  Level         : 🦅 Expert   (writeback efficiency analysis + recommendations) ║
-- ║  Version       : 1.0.1                                           ║
-- ║  License       : MIT                                             ║
-- ╚══════════════════════════════════════════════════════════════════╝
--
-- 🇹🇷 Türkçe özet:
--   Postgres'in dirty page yazma mekanizmalarının verimliliğini
--   raporlar: checkpoint × bgwriter × backend yazma oranları,
--   timed vs requested checkpoint dağılımı, checkpoint başına
--   ortalama write/sync süresi. Sağlıklı cluster'da yazıların
--   çoğu checkpoint zamanında yapılır; backend tarafından yapılan
--   yazımlar ise (buffers_backend) %5 altında kalmalıdır. Yüksek
--   buffers_backend = checkpointer geride kalıyor → daha sık
--   checkpoint için tune et.
--
-- Why this exists:
--   pg_stat_bgwriter is the canonical view of "how is Postgres
--   actually flushing dirty pages?" — and it's nuanced. Three
--   writers compete: the checkpointer (timed bursts), the bgwriter
--   (continuous trickle), and user backends (the path nobody wants
--   to take). The ratios between them tell you whether your
--   checkpoint_timeout / max_wal_size are tuned, whether your IO
--   subsystem is healthy, and whether user queries are pausing to
--   write dirty pages themselves.

-- Version handling: PostgreSQL 17 moved the checkpoint counters to
-- pg_stat_checkpointer and removed the backend write counters from
-- pg_stat_bgwriter. query_to_xml() runs only the query that matches
-- the server (needs a build with XML support). On 17+ the backend
-- figures count writes and fsyncs of 'client backend' rows in pg_stat_io on
-- relations. They are not the same counters as before 17, and
-- pg_stat_io has its own reset time.
WITH ck_xml AS MATERIALIZED (
    SELECT query_to_xml(
        CASE WHEN to_regclass('pg_catalog.pg_stat_checkpointer') IS NULL THEN
            $q$SELECT checkpoints_timed, checkpoints_req,
                      checkpoint_write_time, checkpoint_sync_time,
                      buffers_checkpoint, buffers_backend, buffers_backend_fsync
               FROM pg_catalog.pg_stat_bgwriter$q$
        ELSE
            $q$SELECT c.num_timed AS checkpoints_timed,
                      c.num_requested AS checkpoints_req,
                      c.write_time AS checkpoint_write_time,
                      c.sync_time AS checkpoint_sync_time,
                      c.buffers_written AS buffers_checkpoint,
                      io.buffers_backend, io.buffers_backend_fsync
               FROM pg_catalog.pg_stat_checkpointer AS c
               CROSS JOIN (SELECT coalesce(sum(writes), 0)::bigint AS buffers_backend,
                                  coalesce(sum(fsyncs), 0)::bigint AS buffers_backend_fsync
                           FROM pg_catalog.pg_stat_io
                           WHERE backend_type = 'client backend'
                             AND object = 'relation') AS io$q$
        END, false, true, '') AS x
),
bg AS (
    SELECT
        (xpath('/row/checkpoints_timed/text()', x))[1]::text::bigint AS checkpoints_timed,
        (xpath('/row/checkpoints_req/text()', x))[1]::text::bigint AS checkpoints_req,
        (xpath('/row/checkpoint_write_time/text()', x))[1]::text::double precision AS checkpoint_write_time,
        (xpath('/row/checkpoint_sync_time/text()', x))[1]::text::double precision AS checkpoint_sync_time,
        (xpath('/row/buffers_checkpoint/text()', x))[1]::text::bigint AS buffers_checkpoint,
        (xpath('/row/buffers_backend/text()', x))[1]::text::bigint AS buffers_backend,
        (xpath('/row/buffers_backend_fsync/text()', x))[1]::text::bigint AS buffers_backend_fsync,
        b.buffers_clean, b.maxwritten_clean, b.buffers_alloc, b.stats_reset
    FROM ck_xml CROSS JOIN pg_stat_bgwriter AS b
)
SELECT
    now()                                                         AS sample_utc,
    'CHECKPOINT_VS_BGWRITER'                                      AS section,

    -- Raw cumulative counts
    bg.checkpoints_timed                                          AS checkpoints_timed,
    bg.checkpoints_req                                            AS checkpoints_requested,
    bg.checkpoints_timed + bg.checkpoints_req                     AS checkpoints_total,

    -- Ratio of timed to total — should be > 90% on a healthy
    -- workload. Low values mean checkpoint_timeout / max_wal_size are
    -- not aligned with the workload — checkpoints fire because
    -- max_wal_size is hit before the timer elapses.
    round(100.0 * bg.checkpoints_timed
          / nullif(bg.checkpoints_timed + bg.checkpoints_req, 0), 2)
                                                                  AS pct_checkpoints_timed,

    -- Average time per checkpoint (write + sync phases)
    round(bg.checkpoint_write_time::numeric / 1000
          / nullif(bg.checkpoints_timed + bg.checkpoints_req, 0), 2)
                                                                  AS avg_checkpoint_write_secs,
    round(bg.checkpoint_sync_time::numeric / 1000
          / nullif(bg.checkpoints_timed + bg.checkpoints_req, 0), 2)
                                                                  AS avg_checkpoint_sync_secs,

    -- Buffer accounting — who actually wrote the dirty pages?
    bg.buffers_checkpoint                                         AS buffers_via_checkpoint,
    bg.buffers_clean                                              AS buffers_via_bgwriter,
    bg.buffers_backend                                            AS buffers_via_backend,
    bg.buffers_alloc                                              AS buffers_allocated,

    -- The headline ratio. Healthy: checkpoint dominant.
    round(100.0 * bg.buffers_checkpoint
          / nullif(bg.buffers_checkpoint + bg.buffers_clean
                   + bg.buffers_backend, 0), 2)
                                                                  AS pct_writes_checkpoint,
    round(100.0 * bg.buffers_clean
          / nullif(bg.buffers_checkpoint + bg.buffers_clean
                   + bg.buffers_backend, 0), 2)
                                                                  AS pct_writes_bgwriter,
    round(100.0 * bg.buffers_backend
          / nullif(bg.buffers_checkpoint + bg.buffers_clean
                   + bg.buffers_backend, 0), 2)
                                                                  AS pct_writes_backend,

    -- The backend fsync counter. > 0 is bad: backends were forced to
    -- fsync because the checkpointer's queue was full.
    bg.buffers_backend_fsync                                      AS backend_fsyncs_cum,

    -- bgwriter saturation: maxwritten_clean increments when the bgwriter
    -- hit its dirty-page-per-cycle limit. Persistent non-zero growth
    -- means bgwriter_lru_maxpages should rise.
    bg.maxwritten_clean                                           AS bgwriter_max_writes_hit,

    -- Current settings (so the alert subject can include them)
    current_setting('checkpoint_timeout')                         AS checkpoint_timeout,
    current_setting('checkpoint_completion_target')               AS checkpoint_completion_target,
    current_setting('max_wal_size')                               AS max_wal_size,
    current_setting('bgwriter_lru_maxpages')                      AS bgwriter_lru_maxpages,
    current_setting('bgwriter_delay')                             AS bgwriter_delay,

    -- Verdict — concrete tuning recommendations
    CASE
        WHEN bg.buffers_backend_fsync > 0
            THEN '🔴 backend_fsync > 0 — IO stack stressed enough to bypass checkpointer; investigate disk latency'
        WHEN round(100.0 * bg.buffers_backend
                   / nullif(bg.buffers_checkpoint + bg.buffers_clean
                            + bg.buffers_backend, 0), 2) > 20
            THEN '🔴 backends writing > 20% of dirty pages — raise checkpoint_completion_target or shorten checkpoint_timeout'
        WHEN round(100.0 * bg.checkpoints_req
                   / nullif(bg.checkpoints_timed + bg.checkpoints_req, 0), 2) > 30
            THEN '🟠 > 30% of checkpoints are requested (max_wal_size hits) — raise max_wal_size or shorten checkpoint_timeout'
        WHEN bg.maxwritten_clean > (bg.checkpoints_timed + bg.checkpoints_req)
            THEN '🟠 bgwriter saturating frequently — raise bgwriter_lru_maxpages'
        ELSE '🟢 checkpoint vs bgwriter balance looks healthy'
    END                                                           AS verdict,
    bg.stats_reset                                                AS stats_reset_at
FROM bg;
