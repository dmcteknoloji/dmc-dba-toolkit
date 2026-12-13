# Output Schemas

Every column returned by every script in this toolkit is documented here. This is what makes downstream automation — dashboards, exports, monitoring pipelines — possible.

Anchors below match the `Output schema` field in each script header.

---

# 🟦 SQL Server

## top-cpu-queries

Returns the top resource-consuming queries currently in the plan cache, ranked by total worker time.

| Column                   | Type             | Description                                                                                  |
| ------------------------ | ---------------- | -------------------------------------------------------------------------------------------- |
| `rank`                   | `int`            | Position in the ranking (1 = highest CPU consumer).                                          |
| `query_hash`             | `binary(8)`      | Stable identifier for the normalized query text. Equal across plan recompiles.              |
| `executions`             | `bigint`         | Total executions of the query since plan cache entry was created.                            |
| `total_cpu_ms`           | `bigint`         | Cumulative CPU time across all executions, in milliseconds.                                  |
| `avg_cpu_ms`             | `decimal(18,2)`  | Mean CPU time per execution.                                                                 |
| `total_elapsed_ms`       | `bigint`         | Cumulative wall-clock duration.                                                              |
| `avg_elapsed_ms`         | `decimal(18,2)`  | Mean elapsed time per execution.                                                             |
| `total_logical_reads`    | `bigint`         | Cumulative logical page reads.                                                               |
| `avg_logical_reads`      | `bigint`         | Mean logical reads per execution.                                                            |
| `last_execution_time`    | `datetime`       | Timestamp of the most recent execution.                                                      |
| `database_name`          | `nvarchar(128)`  | Database the query was compiled against. May be `NULL` for ad-hoc queries.                  |
| `query_text`             | `nvarchar(max)`  | Text of the statement, not truncated. Sensitive literals are still present, handle with care. |

## wait-stats-summary

| Column              | Type            | Description                                                                                   |
| ------------------- | --------------- | --------------------------------------------------------------------------------------------- |
| `category`          | `nvarchar(64)`  | High-level wait category (CPU, IO, Lock, Latch, Memory, Network, Compilation, Other).        |
| `wait_type`         | `nvarchar(60)`  | Raw wait type from `sys.dm_os_wait_stats`.                                                    |
| `wait_time_sec`     | `decimal(18,2)` | Total wait time in seconds since instance startup or last `DBCC SQLPERF` reset.              |
| `pct_of_total`      | `decimal(5,2)`  | Percentage of total non-benign wait time this row represents.                                |
| `signal_wait_sec`   | `decimal(18,2)` | Time waiting for CPU after the wait condition was satisfied.                                 |
| `signal_pct`        | `decimal(5,2)`  | `signal_wait_sec / wait_time_sec`. Above ~25% = look at CPU.                                 |
| `waiting_tasks`     | `bigint`        | Number of tasks that hit this wait type.                                                     |
| `avg_wait_ms`       | `decimal(18,2)` | Mean wait per task, in milliseconds.                                                         |

## missing-indexes

| Column                  | Type             | Description                                                                                |
| ----------------------- | ---------------- | ------------------------------------------------------------------------------------------ |
| `rank`                  | `int`            | Position in the ranking by `impact_score`.                                                 |
| `database_name`         | `nvarchar(128)`  | Database the missing-index suggestion applies to.                                          |
| `schema_name`           | `nvarchar(128)`  | Schema of the target table.                                                                |
| `table_name`            | `nvarchar(128)`  | Target table.                                                                              |
| `user_seeks`            | `bigint`         | Number of seek operations the optimiser would have used the index for.                     |
| `user_scans`            | `bigint`         | Number of scans the optimiser would have used the index for.                               |
| `avg_total_user_cost`   | `decimal(18,2)`  | Average cost of operations that would benefit from this index.                             |
| `avg_user_impact_pct`   | `decimal(5,2)`   | Optimizer's estimate of the % cost reduction from the index.                               |
| `impact_score`          | `decimal(18,2)`  | `user_seeks * avg_total_user_cost * (avg_user_impact / 100)` — the canonical ranking.     |
| `last_user_seek`        | `datetime`       | Most recent time the optimiser would have used this index.                                |
| `equality_columns`      | `nvarchar(max)`  | Columns the optimiser wants for equality predicates.                                       |
| `inequality_columns`    | `nvarchar(max)`  | Columns the optimiser wants for range predicates.                                          |
| `included_columns`      | `nvarchar(max)`  | Columns the optimiser wants as `INCLUDE`.                                                  |

## blocking-chain

| Column                | Type            | Description                                                                                   |
| --------------------- | --------------- | --------------------------------------------------------------------------------------------- |
| `chain_depth`         | `int`           | 0 for the lead blocker; 1, 2, ... for victims at each level.                                 |
| `is_lead_blocker`     | `bit`           | `1` for the head of a blocking chain; `0` otherwise.                                         |
| `session_id`          | `smallint`      | Session ID of this row.                                                                       |
| `blocking_session_id` | `smallint`      | Session blocking this one. `0` if not blocked.                                                |
| `wait_time_ms`        | `int`           | Time the session has been waiting on its current resource.                                    |
| `wait_type`           | `nvarchar(60)`  | Wait type (typically `LCK_M_*`).                                                              |
| `wait_resource`       | `nvarchar(256)` | Resource being waited on.                                                                     |
| `database_name`       | `nvarchar(128)` | Database where the blocking is occurring.                                                     |
| `login_name`          | `nvarchar(128)` | Login that owns the session.                                                                  |
| `host_name`           | `nvarchar(128)` | Client host name.                                                                             |
| `program_name`        | `nvarchar(128)` | Application name.                                                                             |
| `query_text`          | `nvarchar(max)` | Currently executing batch text for the session.                                               |

## db-file-growth

| Column                | Type            | Description                                                                                |
| --------------------- | --------------- | ------------------------------------------------------------------------------------------ |
| `database_name`       | `nvarchar(128)` | Database name.                                                                             |
| `file_type`           | `nvarchar(8)`   | `DATA` or `LOG`.                                                                           |
| `logical_name`        | `nvarchar(128)` | Logical file name.                                                                         |
| `physical_path`       | `nvarchar(260)` | OS path of the file.                                                                       |
| `size_mb`             | `decimal(18,2)` | Current allocated file size, in megabytes.                                                 |
| `used_mb`             | `decimal(18,2)` | Used space within the file. Filled only on Azure SQL Database, `NULL` elsewhere.          |
| `free_mb`             | `decimal(18,2)` | Unused space within the file. Filled only on Azure SQL Database.                           |
| `pct_used`            | `decimal(5,2)`  | `used_mb / size_mb * 100`. Filled only on Azure SQL Database.                              |
| `growth_setting`      | `nvarchar(32)`  | Autogrowth setting expressed as `+128 MB` or `+10%`.                                       |
| `max_size_mb`         | `decimal(18,2)` | Configured maximum size. `NULL` if unlimited.                                              |

## instance-overview

| Column           | Type            | Description                                                                                    |
| ---------------- | --------------- | ---------------------------------------------------------------------------------------------- |
| `section`        | `nvarchar(32)`  | `IDENTITY`, `RESOURCES`, `UPTIME`, `WORKLOAD`, `BACKUPS`.                                     |
| `metric`         | `nvarchar(64)`  | Name of the metric within the section.                                                         |
| `value`          | `nvarchar(256)` | Stringified value.                                                                             |
| `note`           | `nvarchar(256)` | Optional context (e.g. `last full backup is more than 7 days old`).                            |

## index-fragmentation

Lists indexes over a page-count threshold with their fragmentation and a concrete REORGANIZE/REBUILD verdict. Read-only; the suggested command is text.

| Column | Type | Description |
| --- | --- | --- |
| `database_name` | `sysname` | Current database. |
| `schema_name` | `sysname` | Schema of the table. |
| `table_name` | `sysname` | Table the index belongs to. |
| `index_name` | `sysname` | Index name. |
| `index_type` | `nvarchar(60)` | CLUSTERED / NONCLUSTERED. |
| `page_count` | `bigint` | Pages in the index (8 KB each). |
| `size_mb` | `decimal(18,1)` | Index size in MB. |
| `frag_pct` | `decimal(5,2)` | Average fragmentation percent (LIMITED scan). |
| `fragment_count` | `bigint` | Number of fragments. |
| `fill_factor` | `int` | Configured fill factor (0 = server default). |
| `suggested_action` | `nvarchar(max)` | REORGANIZE/REBUILD statement, or NULL. Text only. |
| `verdict` | `nvarchar(200)` | Plain-language recommendation. |

## statistics-health

Ranks statistics by staleness (rows modified since last update versus table size) and flags UPDATE STATISTICS candidates. Read-only.

| Column | Type | Description |
| --- | --- | --- |
| `database_name` | `sysname` | Current database. |
| `schema_name` | `sysname` | Schema of the table. |
| `table_name` | `sysname` | Table the statistics object belongs to. |
| `stats_name` | `sysname` | Statistics object name. |
| `last_updated` | `datetime2` | When statistics were last updated (NULL = never). |
| `days_since_update` | `int` | Days since the last update. |
| `table_rows` | `bigint` | Row count at last update. |
| `rows_sampled` | `bigint` | Rows sampled for the histogram. |
| `rows_modified` | `bigint` | Modification counter since last update. |
| `pct_modified` | `decimal(6,2)` | Modified rows as percent of table rows. |
| `suggested_action` | `nvarchar(max)` | UPDATE STATISTICS statement, or NULL. Text only. |
| `verdict` | `nvarchar(200)` | Plain-language recommendation. |

## mssql-deadlock-graph-parser

The 20 most recent `xml_deadlock_report` events in the `system_health` ring buffer, newest first. One row per deadlock.

| Column | Type | Description |
| --- | --- | --- |
| `deadlock_time_utc` | `datetime2(3)` | Event timestamp. |
| `victim_process_id` | `nvarchar(50)` | `id` of the first process in the victim list. |
| `process_count` | `int` | Number of processes in the deadlock graph. |
| `resource_count` | `int` | Number of resources in the deadlock graph. |
| `victim_priority` | `int` | Deadlock priority of the victim. |
| `victim_database` | `nvarchar(128)` | Database name resolved from the victim's `currentdb`. |
| `victim_wait_resource` | `nvarchar(256)` | Resource the victim was waiting on. |
| `victim_lock_mode` | `nvarchar(20)` | Lock mode the victim requested. |
| `victim_transaction` | `nvarchar(128)` | Transaction name. |
| `victim_host` | `nvarchar(128)` | Client host name. |
| `victim_clientapp` | `nvarchar(256)` | Client application name. |
| `victim_login` | `nvarchar(128)` | Login name. |
| `victim_inputbuf` | `nvarchar(max)` | First 4000 characters of the victim's input buffer. May contain sensitive literals. |
| `deadlock_xml` | `xml` | The full deadlock graph. |

## ag-status

Returns a single `INFO` row (`section`, `message`) when Always On is not enabled. Otherwise it returns three result sets.

**`AG` result set.** One row per availability group whose primary replica state is visible from this instance.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `AG`. |
| `ag_name` | `sysname` | Availability group name. |
| `failure_cond_level` | `int` | Failure condition level. |
| `health_check_timeout_ms` | `int` | Health check timeout. |
| `backup_preference` | `nvarchar(60)` | Automated backup preference. |
| `cluster_type` | `nvarchar(60)` | Cluster type. |
| `primary_replica` | `nvarchar(256)` | Server name of the primary replica. |

**`REPLICA` result set.** One row per replica state.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `REPLICA`. |
| `ag_name` | `sysname` | Availability group name. |
| `replica` | `nvarchar(256)` | Replica server name. |
| `role` | `nvarchar(60)` | Replica role. |
| `connected_state` | `nvarchar(60)` | Connection state. |
| `sync_health` | `nvarchar(60)` | Synchronization health. |
| `availability_mode` | `nvarchar(60)` | Synchronous or asynchronous commit. |
| `failover_mode` | `nvarchar(60)` | Failover mode. |
| `session_timeout_sec` | `int` | Session timeout. |
| `operational_state` | `nvarchar(60)` | Operational state. |
| `note` | `nvarchar` | Warning when the replica is not healthy or is disconnected, otherwise `NULL`. |

**`DB` result set.** One row per database replica state.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `DB`. |
| `ag_name` | `sysname` | Availability group name. |
| `replica` | `nvarchar(256)` | Replica server name. |
| `database_name` | `nvarchar(128)` | Database name. |
| `sync_state` | `nvarchar(60)` | Synchronization state. |
| `sync_health` | `nvarchar(60)` | Synchronization health. |
| `suspend_reason` | `nvarchar(60)` | Reason data movement is suspended, if it is. |
| `log_send_queue_kb` | `bigint` | Log not yet sent to the secondary. |
| `redo_queue_kb` | `bigint` | Log not yet redone on the secondary. |
| `last_sent_time`, `last_received_time`, `last_hardened_time`, `last_redone_time` | `datetime` | Latest timestamps at each replication stage. |
| `note` | `nvarchar` | Warning for a database that is not synchronizing, or a send or redo queue above 100000 KB. |

## backup-chain-health

One row per online user database, built from `msdb.dbo.backupset`. Databases with no full backup come first, then those older than 7 days.

| Column | Type | Description |
| --- | --- | --- |
| `database_name` | `sysname` | Database name. |
| `recovery_model` | `nvarchar(60)` | Recovery model. |
| `state` | `nvarchar(60)` | Database state. |
| `last_full` | `datetime` | Finish time of the latest full backup. |
| `last_full_age_hours` | `int` | Hours since `last_full`. |
| `last_diff` | `datetime` | Finish time of the latest differential backup. |
| `last_diff_age_hours` | `int` | Hours since `last_diff`. |
| `last_log` | `datetime` | Finish time of the latest log backup. |
| `last_log_age_minutes` | `int` | Minutes since `last_log`. |
| `note` | `nvarchar` | No full backup, full backup older than 7 days, stale log backup under FULL or BULK_LOGGED, or log backup history on a SIMPLE database. Otherwise `NULL`. |

## error-log-last-24h

Lines from the current SQL Server error log for the last 24 hours that match the script's filter patterns, in chronological order.

| Column | Type | Description |
| --- | --- | --- |
| `log_date` | `datetime` | Time of the log entry. |
| `process_info` | `nvarchar(64)` | Source process or SPID. |
| `classification` | `nvarchar` | Severity 17+, login failure, IO/storage warning, memory pressure, deadlock, backup/restore failure or startup/recovery. Two spaces when no class matches. |
| `log_text` | `nvarchar(max)` | Message text. |

## mssql-getting-started

Four result sets, each with a `section` column.

**`IDENTITY`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `IDENTITY`. |
| `product_version` | `sql_variant` | `SERVERPROPERTY('ProductVersion')`. |
| `edition` | `sql_variant` | Edition. |
| `product_level` | `sql_variant` | Product level, for example RTM. |
| `collation` | `sql_variant` | Server collation. |
| `server_name` | `nvarchar(128)` | `@@SERVERNAME`. |
| `current_database` | `nvarchar(128)` | Database the script ran in. |

**`UPTIME`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `UPTIME`. |
| `started_at_utc` | `datetime` | `sqlserver_start_time` from `sys.dm_os_sys_info`. |
| `uptime_minutes` | `int` | Minutes between that value and `SYSUTCDATETIME()`. |
| `uptime_pretty` | `varchar` | The same figure as days, hours and minutes. |

**`SESSIONS`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `SESSIONS`. |
| `user_sessions` | `int` | User sessions. |
| `distinct_logins` | `int` | Distinct login names among them. |
| `distinct_hosts` | `int` | Distinct client hosts among them. |

**`DATABASES`** (one row per user database)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `DATABASES`. |
| `database_name` | `sysname` | Database name. |
| `state` | `nvarchar(60)` | Database state. |
| `recovery_model` | `nvarchar(60)` | Recovery model. |
| `create_date` | `datetime` | Creation date. |

## mssql-page-life-and-memory-pressure

Three result sets. Before script version 1.0.1, the `total_server_memory_mb` and `target_server_memory_mb` metrics read 8 times higher than the real size.

**`PLE_PER_NODE`** (one row per NUMA node)

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `section` | `varchar` | Always `PLE_PER_NODE`. |
| `object_name` | `nvarchar` | Performance counter object. |
| `numa_node` | `nchar(128)` | Counter instance name. |
| `page_life_expectancy_secs` | `bigint` | Page Life Expectancy. |
| `verdict` | `nvarchar` | Warning below 600 or 300 seconds, otherwise `NULL`. |

**`MEMORY_CLERKS`** (clerks holding more than 1024 KB, largest first)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `MEMORY_CLERKS`. |
| `clerk_type` | `nvarchar(60)` | Clerk type. |
| `clerk_name` | `nvarchar(256)` | Clerk name. |
| `memory_node_id` | `smallint` | Memory node. |
| `pages_kb`, `virtual_memory_reserved_kb`, `virtual_memory_committed_kb`, `awe_allocated_kb` | `bigint` | Memory held by the clerk, in KB. |
| `pages_mb` | `decimal(18,2)` | `pages_kb` in MB. |
| `pct_of_total` | `decimal(5,2)` | Share of the pages held by the listed clerks. |

**`HEADLINE`** (one row per metric)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `HEADLINE`. |
| `metric` | `varchar` | `total_server_memory_mb`, `target_server_memory_mb`, `max_workspace_kb`, `memory_grants_pending`, `granted_workspace_memory_kb` or `memory_pressure_signal`. |
| `value` | `nvarchar` | Value as a string. |
| `note` | `nvarchar` | Short explanation. |

## mssql-blocking-snapshot

Always one row describing the blocking situation at the sample time.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `blocked_sessions` | `int` | Requests with a blocker. |
| `lead_blockers` | `int` | Distinct requests that block others and are not blocked. A blocker with no active request is not counted. |
| `longest_block_wait_ms` | `int` | Longest current blocked wait. |
| `top_lead_session_id` | `smallint` | Lead blocker with the highest wait time of its own. |
| `top_lead_wait_ms` | `int` | Its wait time. |
| `top_lead_host` | `nvarchar(128)` | Its client host. |
| `top_lead_program` | `nvarchar(128)` | Its application name. |
| `top_lead_login` | `nvarchar(128)` | Its login. |
| `top_lead_query_preview` | `nvarchar` | First 200 characters of its statement. |
| `dominant_wait_type` | `nvarchar(60)` | Most frequent wait type among blocked requests. |

## mssql-health-snapshot

One row, meant to be collected on a schedule. Before script version 1.0.1, `server_memory_mb` and `target_memory_mb` read 8 times higher than the real size.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `cpu_signal_wait_pct` | `decimal(5,2)` | Signal wait as a share of wait time for `SOS_SCHEDULER_YIELD` only. |
| `server_memory_mb` | `bigint` | Total Server Memory (KB) counter in MB. |
| `target_memory_mb` | `bigint` | Target Server Memory (KB) counter in MB. |
| `page_life_expectancy_secs` | `bigint` | Buffer Manager Page Life Expectancy. |
| `user_sessions` | `int` | User sessions. |
| `active_requests` | `int` | Requests with `session_id > 50`. |
| `blocked_sessions` | `int` | Requests with a blocker. |
| `active_transactions` | `int` | Rows in `sys.dm_tran_active_transactions`. |
| `batch_requests_cumulative` | `bigint` | Batch requests since startup. |
| `sql_compilations_cumulative` | `bigint` | Compilations since startup. |

## mssql-io-stall-snapshot

One row per database file, ordered by total IO stall.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `database_name` | `nvarchar(128)` | Database. |
| `file_id` | `smallint` | File ID. |
| `logical_name` | `sysname` | Logical file name. |
| `physical_path` | `nvarchar(260)` | OS path. |
| `file_type` | `nvarchar(60)` | ROWS, LOG and so on. |
| `reads_cumulative`, `writes_cumulative` | `bigint` | IO counts. |
| `bytes_read_cumulative`, `bytes_written_cumulative` | `bigint` | Bytes transferred. |
| `read_stall_ms_cumulative`, `write_stall_ms_cumulative`, `total_stall_ms_cumulative` | `bigint` | Time spent waiting for IO. |
| `read_stall_avg_ms_per_io`, `write_stall_avg_ms_per_io` | `decimal(18,2)` | Mean latency per IO. |
| `avg_read_kb_per_io`, `avg_write_kb_per_io` | `decimal(18,2)` | Mean IO size. |
| `verdict` | `nvarchar` | Latency warning above 20 or 50 ms per IO, otherwise `NULL`. |

## mssql-memory-grant-snapshot

Two result sets.

**`HEADLINE`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `section` | `varchar` | Always `HEADLINE`. |
| `grants_total_now`, `grants_granted_now`, `grants_waiting_now` | `int` | Current memory grant requests: all, granted, waiting. |
| `total_granted_kb_now`, `total_requested_kb_now`, `total_used_kb_now`, `total_max_used_kb_now` | `bigint` | Sums over current requests. `NULL` when there are none. |
| `perf_grants_pending`, `perf_grants_outstanding` | `bigint` | Memory Manager counters. |
| `max_workspace_kb` | `bigint` | Maximum workspace memory. |

**`GRANT_DETAIL`** (one row per grant request, waiting ones first)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `GRANT_DETAIL`. |
| `session_id` | `smallint` | Session. |
| `request_id`, `scheduler_id` | `int` | Request and scheduler. |
| `request_age_secs` | `int` | Seconds since the grant was requested. |
| `resource_semaphore_queue` | `smallint` | Semaphore queue ID. |
| `requested_memory_kb`, `granted_memory_kb`, `minimum_required_kb`, `used_memory_kb`, `max_used_memory_kb`, `ideal_memory_kb` | `bigint` | Grant sizes in KB. |
| `grant_time` | `datetime` | `NULL` while waiting. |
| `grant_timeout_sec` | `int` | Grant timeout. |
| `host_name`, `program_name`, `login_name` | `nvarchar(128)` | Session details. |
| `database_name` | `nvarchar(128)` | Database. |
| `query_preview` | `nvarchar` | First 200 characters of the batch text. |
| `verdict` | `nvarchar` | Long wait, grant below required, or grant far above use. Otherwise `NULL`. |

## mssql-query-throughput-snapshot

One row of SQL Statistics counters.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `uptime_secs` | `bigint` | Seconds since startup. |
| `batch_requests_cumulative`, `sql_compilations_cumulative`, `sql_recompilations_cumulative`, `auto_param_attempts_cumulative`, `auto_param_failures_cumulative` | `bigint` | Counter values since startup. |
| `batch_requests_per_sec_avg`, `compilations_per_sec_avg` | `decimal(18,2)` | Averages over the whole uptime. |
| `compile_to_batch_pct` | `decimal(5,2)` | Compilations per 100 batches. |
| `recompile_to_compile_pct` | `decimal(5,2)` | Recompilations per 100 compilations. |

## mssql-tempdb-pressure-snapshot

On Azure SQL Database it returns a single `INFO` row (`section`, `message`). Otherwise it returns one row.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `tempdb_file_count` | `int` | Number of data files. |
| `total_size_mb` | `decimal(18,2)` | Total data file size. |
| `free_mb`, `user_objects_mb`, `internal_objects_mb`, `version_store_mb`, `mixed_pages_mb` | `decimal(18,2)` | Space breakdown from `tempdb.sys.dm_db_file_space_usage`. |
| `pct_used` | `decimal(5,2)` | User, internal and version store space as a share of the total. |
| `pages_in_alloc_wait_now` | `int` | Waiting tasks in `PAGELATCH_*` on tempdb. |
| `pfs_wait_ms_now`, `gam_wait_ms_now`, `sgam_wait_ms_now` | `bigint` | Current wait time on resources ending in page 1, 2 and 3. |
| `verdict` | `nvarchar` | Space or allocation contention warning, otherwise `NULL`. |

## mssql-wait-pressure-snapshot

One row of cumulative wait time per category, with benign wait types removed.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime2` | Sample time. |
| `server_name` | `nvarchar(128)` | Server name. |
| `wait_cpu_ms_cumulative`, `wait_lock_ms_cumulative`, `wait_latch_ms_cumulative`, `wait_buffer_io_ms_cumulative`, `wait_buffer_latch_ms_cumulative`, `wait_io_ms_cumulative`, `wait_memory_ms_cumulative`, `wait_network_ms_cumulative`, `wait_compilation_ms_cumulative`, `wait_other_ms_cumulative` | `bigint` | Wait time per category, in milliseconds. |
| `wait_total_ms_cumulative` | `bigint` | Sum of all categories. |
| `signal_wait_ms_cumulative` | `bigint` | Total signal wait. |
| `signal_wait_pct` | `decimal(5,2)` | Signal wait as a share of the total. |

## mssql-failed-login-analysis

One result set built from `error_reported` events with error 18456 in the `system_health` ring buffer over the last 24 hours. The `section` column separates three views.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | `BY_LOGIN_AND_HOST`, `PATTERN_ONE_IP_MANY_USERS` (more than 3 logins from one host) or `PATTERN_MANY_IPS_ONE_USER` (one login from more than 3 hosts). |
| `attempted_login` | `nvarchar(256)` | Login tried. `NULL` in the one-host pattern. |
| `client_host` | `nvarchar(256)` | Client host. `NULL` in the many-hosts pattern. |
| `attempts` | `int` | Failed attempts. |
| `distinct_state_codes` | `int` | Distinct error states in `BY_LOGIN_AND_HOST`. In the pattern sections the same column holds the distinct login count and the distinct host count. |
| `first_seen_utc`, `last_seen_utc` | `datetime2(3)` | First and last attempt. |
| `verdict` | `nvarchar` | Triage label, otherwise `NULL`. |
| `sample_state` | `nvarchar` | One state description. `NULL` in pattern sections. |
| `sample_message` | `nvarchar` | First 200 characters of one message. `NULL` in pattern sections. |

## orphaned-users

Database users with no matching server login, across online read-write user databases.

| Column | Type | Description |
| --- | --- | --- |
| `database_name` | `sysname` | Database. |
| `user_name` | `sysname` | Database user. |
| `user_type` | `nvarchar(60)` | SQL_USER, WINDOWS_USER or WINDOWS_GROUP. |
| `user_sid_hex` | `varchar(258)` | SID in hexadecimal. |
| `create_date`, `modify_date` | `datetime` | User creation and last change. |
| `note` | `nvarchar` | Likely cause for that user type. |

## sysadmin-audit

On Azure SQL Database it returns a single `INFO` row (`section`, `message`). Otherwise it lists members of `sysadmin`, including members reached through nested roles.

| Column | Type | Description |
| --- | --- | --- |
| `principal_name` | `sysname` | Server principal. |
| `principal_type` | `nvarchar(60)` | Principal type. |
| `reached_via` | `sysname` | `sysadmin` or the intermediate role. |
| `nesting_depth` | `int` | 0 for direct members. |
| `is_disabled` | `bit` | Login is disabled. |
| `create_date`, `modify_date` | `datetime` | Principal creation and last change. |
| `note` | `nvarchar` | Remark for disabled or AD principals, otherwise `NULL`. |

## tde-status

**First result set.** One row per database that has a database encryption key.

| Column | Type | Description |
| --- | --- | --- |
| `database_name` | `nvarchar(128)` | Database. |
| `encryption_state` | `int` | State code. |
| `state_description` | `nvarchar` | State in words. |
| `key_algorithm` | `nvarchar(32)` | Key algorithm. |
| `key_length_bits` | `int` | Key length. |
| `encryptor_type` | `nvarchar(32)` | Encryptor type. |
| `encryptor_thumbprint` | `varbinary` | Encryptor thumbprint. |
| `create_date`, `regenerate_date`, `set_date`, `opened_date` | `datetime` | Key dates. |
| `note` | `nvarchar` | Stuck encryption or running decryption warning, otherwise `NULL`. |

**Second result set** (not returned on Azure SQL Database). One row per certificate in `master`, soonest expiry first.

| Column | Type | Description |
| --- | --- | --- |
| `cert_name` | `sysname` | Certificate name. |
| `subject` | `nvarchar` | Subject. |
| `thumbprint` | `varbinary` | Thumbprint. |
| `issuer_name` | `nvarchar` | Issuer. |
| `start_date`, `expiry_date` | `datetime` | Validity window. |
| `days_to_expiry` | `int` | Negative once expired. |
| `pvt_key_encryption_type_desc` | `nvarchar(60)` | How the private key is protected. |
| `note` | `nvarchar` | Expired or expiring within 90 days, otherwise `NULL`. |

---

# 🟪 PostgreSQL

## pg-top-queries

| Column             | Type      | Description                                                                          |
| ------------------ | --------- | ------------------------------------------------------------------------------------ |
| `rank`             | `bigint`  | Position by `total_exec_ms`.                                                         |
| `queryid`          | `bigint`  | Stable digest from `pg_stat_statements`.                                             |
| `database_name`    | `name`    | Database the query is associated with.                                               |
| `role_name`        | `name`    | Role that executed the query.                                                        |
| `calls`            | `bigint`  | Cumulative call count.                                                               |
| `total_exec_ms`    | `numeric` | Cumulative execution time in milliseconds.                                           |
| `avg_exec_ms`      | `numeric` | Mean execution time per call.                                                        |
| `min_exec_ms`      | `numeric` | Minimum execution time observed.                                                     |
| `max_exec_ms`      | `numeric` | Maximum execution time observed.                                                     |
| `stddev_exec_ms`   | `numeric` | Standard deviation. Useful to spot bimodal distributions (e.g. cache hit/miss).      |
| `total_rows`       | `bigint`  | Cumulative rows returned/affected.                                                   |
| `shared_blks_hit`  | `bigint`  | Buffer cache hits.                                                                   |
| `shared_blks_read` | `bigint`  | Buffer cache misses (read from OS / disk).                                           |
| `cache_hit_pct`    | `numeric` | `100 * hit / (hit + read)` — a quick "cold or warm" indicator per query.            |
| `query_preview`    | `text`    | First 200 chars of the (already normalized) query text.                              |

## pg-wait-events-summary

| Column                  | Type      | Description                                                       |
| ----------------------- | --------- | ----------------------------------------------------------------- |
| `wait_event_type`       | `text`    | Category (Lock, LWLock, IO, Client, Activity, ...). `CPU/Running` synthetic for non-waiting. |
| `wait_event`            | `text`    | Specific event name.                                              |
| `state`                 | `text`    | Backend state (`active`, `idle`, `idle in transaction`, ...).     |
| `sessions`              | `bigint`  | Sessions matching this combination.                               |
| `state_age_seconds_max` | `numeric` | Oldest age in this state — flags stuck sessions.                  |
| `databases`             | `text`    | Comma-separated list of databases involved.                       |
| `users`                 | `text`    | Comma-separated list of users.                                    |
| `applications`          | `text`    | Comma-separated list of `application_name`s.                      |

## pg-blocking-chain

| Column                | Type        | Description                                                                |
| --------------------- | ----------- | -------------------------------------------------------------------------- |
| `chain_depth`         | `integer`   | 0 for the lead blocker; 1, 2, ... for victims.                             |
| `is_lead_blocker`     | `boolean`   | `true` for chain heads.                                                    |
| `pid`                 | `integer`   | Backend PID.                                                               |
| `blocked_by_pid`      | `integer`   | Parent in the chain. `NULL` for lead blockers.                             |
| `database_name`       | `name`      | Database where the lock is.                                                |
| `user_name`           | `name`      | Backend user.                                                              |
| `application_name`    | `text`      | Application identifier from connection string.                             |
| `client_addr`         | `inet`      | Client IP.                                                                 |
| `state`               | `text`      | Backend state.                                                             |
| `wait_event_type`     | `text`      | Wait event category.                                                       |
| `wait_event`          | `text`      | Specific wait event.                                                       |
| `xact_age_seconds`    | `numeric`   | Age of the transaction.                                                    |
| `query_age_seconds`   | `numeric`   | Age of the current query within the transaction.                           |
| `query_preview`       | `text`      | First 300 chars of the current query.                                      |

## pg-table-bloat-est

| Column                | Type      | Description                                                                                |
| --------------------- | --------- | ------------------------------------------------------------------------------------------ |
| `schemaname`          | `name`    | Schema name.                                                                               |
| `tablename`           | `name`    | Table name.                                                                                |
| `actual_size`         | `text`    | On-disk size, pretty-printed.                                                              |
| `expected_size`       | `text`    | Estimated minimum size for the row count, pretty-printed.                                  |
| `estimated_bloat`     | `text`    | `actual − expected`, pretty-printed.                                                       |
| `bloat_pct`           | `numeric` | Bloat as a percentage of actual size.                                                      |
| `row_count_estimate`  | `numeric` | `pg_class.reltuples` — planner's estimate, accurate if `ANALYZE` was run recently.        |

## pg-replication-status

Single union-shaped table, sectioned by `section` discriminator.

| Column     | Type   | Description                                                                            |
| ---------- | ------ | -------------------------------------------------------------------------------------- |
| `section`  | `text` | `ROLE`, `STANDBYS`, or `SLOTS`.                                                        |
| `metric`   | `text` | Per-section: PRIMARY/STANDBY (ROLE), `application_name` (STANDBYS), `slot_name` (SLOTS). |
| `value`    | `text` | ROLE: LSN. STANDBYS: client address and state. SLOTS: slot type, active flag and `restart_lsn`.                                    |
| `note`     | `text` | Human-readable context, e.g. `inactive slot — retains WAL forever, can fill the disk`. |

## pg-instance-overview

| Column     | Type   | Description                                                  |
| ---------- | ------ | ------------------------------------------------------------ |
| `section`  | `text` | `IDENTITY`, `WORKLOAD`.                                      |
| `metric`   | `text` | Metric name within the section.                              |
| `value`    | `text` | Value as a string.                                           |
| `note`     | `text` | Optional context (e.g. autovacuum-off warning).              |

## pg-autovacuum-and-analyze-health

One row per user table: dead-tuple ratio, rows changed since last analyze, last (auto)vacuum / (auto)analyze times, and a verdict on tables falling behind. Read-only.

| Column | Type | Description |
| --- | --- | --- |
| `schema_name` | `name` | Schema. |
| `table_name` | `name` | Table. |
| `live_tuples` | `bigint` | Estimated live rows (n_live_tup). |
| `dead_tuples` | `bigint` | Estimated dead rows (n_dead_tup). |
| `dead_pct` | `numeric` | Dead tuples as percent of live + dead. |
| `rows_changed_since_analyze` | `bigint` | n_mod_since_analyze. |
| `last_autovacuum` | `timestamptz` | Last autovacuum run. |
| `last_manual_vacuum` | `timestamptz` | Last manual VACUUM. |
| `last_autoanalyze` | `timestamptz` | Last autoanalyze run. |
| `last_manual_analyze` | `timestamptz` | Last manual ANALYZE. |
| `autovacuum_runs` | `bigint` | Cumulative autovacuum count. |
| `autoanalyze_runs` | `bigint` | Cumulative autoanalyze count. |
| `verdict` | `text` | Plain-language recommendation. |

## pg-object-privilege-grants

Table and schema grants on user objects, with PUBLIC and re-grantable rights floated to the top. Read-only.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `TABLE_GRANT`. |
| `schema_name` | `name` | Schema of the object. |
| `object_name` | `name` | Table the grant applies to. |
| `grantee` | `name` | Role the privilege was granted to (`PUBLIC` = everyone). |
| `privilege` | `text` | SELECT / INSERT / UPDATE / DELETE / etc. |
| `is_grantable` | `text` | YES if the grantee can re-grant it. |
| `granted_by` | `name` | Role that issued the grant. |
| `verdict` | `text` | Plain-language risk note. |

## pg-connection-security

Security-relevant connection settings plus live SSL usage, one row per item. Read-only.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | `SETTING` or `CONNECTIONS`. |
| `item` | `text` | Setting name, or `encrypted_sessions`. |
| `value` | `text` | The setting value, or `<encrypted> of <total>` sessions. |
| `verdict` | `text` | Plain-language posture note. |

## pg-lock-mode-conflict-matrix

One row per waiter and holder pair whose lock modes conflict.

| Column | Type | Description |
| --- | --- | --- |
| `waiter_pid`, `holder_pid` | `integer` | Waiting and holding backends. |
| `object_name` | `text` | Relation name, or `<txn-id wait>`. |
| `schema_name` | `text` | Schema name, or `<txn-id wait>`. |
| `wait_lock_type` | `text` | Lock type being waited on. |
| `waiter_wants` | `text` | Requested mode. |
| `holder_holds` | `text` | Held mode. |
| `modes_conflict` | `boolean` | Always `true`, since only conflicting pairs are returned. |
| `waiter_user`, `holder_user` | `name` | Roles. |
| `waiter_app`, `holder_app` | `text` | Application names. |
| `waiter_state`, `holder_state` | `text` | Backend states. |
| `waiter_query_age_secs` | `numeric` | Age of the waiting query. |
| `holder_xact_age_secs` | `numeric` | Age of the holder's transaction. |
| `note` | `text` | Likely explanation, otherwise `NULL`. |
| `waiter_query`, `holder_query` | `text` | First 200 characters of each query. May contain sensitive literals. |

## pg-checkpoint-bgwriter-efficiency

One row. Checkpoint counters come from `pg_stat_bgwriter` before PostgreSQL 17 and from `pg_stat_checkpointer` from 17 on. It reads the checkpoint counters through `query_to_xml()`, so the server must be built with XML support.

On PostgreSQL 17 and later, `buffers_via_backend` and `backend_fsyncs_cum` are the writes and fsyncs of `client backend` rows in `pg_stat_io` on relations. They are not the same counter as the removed `buffers_backend` columns, so do not compare values across the upgrade. The shares and the verdict mix counters whose statistics can be reset separately. `stats_reset_at` is the `pg_stat_bgwriter` reset time.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `timestamptz` | Sample time. |
| `section` | `text` | Always `CHECKPOINT_VS_BGWRITER`. |
| `checkpoints_timed`, `checkpoints_requested`, `checkpoints_total` | `bigint` | Checkpoint counts. |
| `pct_checkpoints_timed` | `numeric` | Share of timed checkpoints. |
| `avg_checkpoint_write_secs`, `avg_checkpoint_sync_secs` | `numeric` | Mean write and sync time per checkpoint. |
| `buffers_via_checkpoint`, `buffers_via_bgwriter`, `buffers_via_backend`, `buffers_allocated` | `bigint` | Buffer counts. |
| `pct_writes_checkpoint`, `pct_writes_bgwriter`, `pct_writes_backend` | `numeric` | Share of written buffers by writer. |
| `backend_fsyncs_cum` | `bigint` | Fsyncs done by backends. |
| `bgwriter_max_writes_hit` | `bigint` | `maxwritten_clean`. |
| `checkpoint_timeout`, `checkpoint_completion_target`, `max_wal_size`, `bgwriter_lru_maxpages`, `bgwriter_delay` | `text` | Current settings. |
| `verdict` | `text` | Tuning hint or a healthy label. |
| `stats_reset_at` | `timestamptz` | Last statistics reset. |

## pg-connection-pressure

Three result sets.

**`HEADROOM`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `HEADROOM`. |
| `max_connections` | `integer` | Configured limit. |
| `superuser_reserved` | `integer` | Reserved slots. |
| `connections_now` | `bigint` | Rows in `pg_stat_activity`. |
| `available_now` | `bigint` | Limit minus current. |
| `pct_used` | `numeric` | Share of the limit in use. |
| `note` | `text` | Warning above 60% or 85%, otherwise `NULL`. |

**`BY_GROUP`** (one row per database, user, application and state)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `BY_GROUP`. |
| `database_name`, `user_name` | `name` | Database and role. |
| `application` | `text` | Application name. |
| `state` | `text` | Backend state. |
| `connections` | `bigint` | Sessions in the group. |
| `avg_state_age_secs`, `max_state_age_secs` | `numeric` | Time in the current state. |

**`IDLE_IN_XACT`** (one row per idle-in-transaction backend)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `IDLE_IN_XACT`. |
| `pid` | `integer` | Backend. |
| `database_name`, `user_name` | `name` | Database and role. |
| `application_name` | `text` | Application name. |
| `client_addr` | `inet` | Client address. |
| `state` | `text` | Backend state. |
| `xact_age_secs` | `numeric` | Transaction age. |
| `last_query` | `text` | First 300 characters of the last query. |

## pg-getting-started

Five result sets, each with a `section` column.

**`IDENTITY`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `IDENTITY`. |
| `pg_version` | `text` | `version()`. |
| `current_db`, `current_user_name` | `name` | Session database and role. |
| `server_addr` | `inet` | Server address. `NULL` over a local socket. |
| `is_standby` | `boolean` | In recovery. |
| `cluster_name` | `text` | Cluster name or `<not set>`. |

**`UPTIME`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `UPTIME`. |
| `started_at` | `timestamptz` | Postmaster start time. |
| `uptime` | `interval` | Time since start. |
| `uptime_seconds` | `integer` | The same in seconds. |

**`CONNECTIONS`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `CONNECTIONS`. |
| `connections_total`, `active`, `idle`, `idle_in_xact` | `bigint` | Sessions by state, excluding this one. |
| `distinct_databases`, `distinct_users` | `bigint` | Distinct databases and roles. |

**`DATABASES`** (one row per non-template database, largest first)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `DATABASES`. |
| `database_name` | `name` | Database. |
| `size` | `text` | Pretty-printed size. |
| `encoding` | `name` | Encoding. |
| `collation` | `text` | Collation. |

**`EXTENSIONS`** (one row per installed extension)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `EXTENSIONS`. |
| `extension_name` | `name` | Extension. |
| `version` | `text` | Installed version. |
| `toolkit_relevance` | `text` | Set for `pg_stat_statements`, `pgstattuple` and `pg_buffercache`. |

## pg-health-snapshot

One row, meant to be collected on a schedule. It reads the checkpoint counters through `query_to_xml()`, so the server must be built with XML support. On PostgreSQL 17 and later, the backend part of `bg_buffers_written_cumulative` is the writes of `client backend` rows in `pg_stat_io` on relations, which is not the same counter as before 17.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `timestamptz` | Sample time. |
| `server_addr` | `inet` | Server address. |
| `database_name` | `name` | Current database. |
| `conn_total`, `conn_active`, `conn_idle_in_xact` | `bigint` | Sessions, excluding this one. |
| `max_connections` | `integer` | Configured limit. |
| `xact_commit_cumulative`, `xact_rollback_cumulative` | `numeric` | Cluster-wide totals. |
| `cache_hit_pct` | `numeric` | Buffer cache hit ratio. |
| `total_block_reads_cumulative` | `numeric` | Cache hits plus disk reads. |
| `oldest_xact_secs` | `numeric` | Age of the oldest non-idle transaction. |
| `replay_lag_bytes` | `numeric` | Received minus replayed WAL on a standby, otherwise `NULL`. |
| `bg_buffers_written_cumulative` | `bigint` | Buffers written by checkpoints, bgwriter and backends. |

## pg-io-and-buffer-snapshot

Two result sets. It reads the checkpoint counters through `query_to_xml()`, so the server must be built with XML support. The second set has no rows on PostgreSQL 13 to 15, which have no `pg_stat_io`. On PostgreSQL 17 and later, `buffers_via_backend` and `backend_fsyncs` are the writes and fsyncs of `client backend` rows in `pg_stat_io` on relations, which are not the same counters as before 17.

**`HEADLINE`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `timestamptz` | Sample time. |
| `server_addr` | `inet` | Server address. |
| `section` | `text` | Always `HEADLINE`. |
| `cache_hit_pct` | `numeric` | Buffer cache hit ratio. |
| `blks_hit_cum`, `blks_read_cum` | `numeric` | Cluster-wide totals. |
| `checkpoints_timed`, `checkpoints_requested` | `bigint` | Checkpoint counts. |
| `checkpoint_write_ms`, `checkpoint_sync_ms` | `double precision` | Time spent writing and syncing. |
| `buffers_via_checkpoint`, `buffers_via_bgwriter`, `buffers_via_backend` | `bigint` | Buffers written. |
| `backend_fsyncs`, `bgwriter_stops` | `bigint` | Backend fsyncs and `maxwritten_clean`. |
| `backend_write_pct` | `numeric` | Share of buffers written by backends. |
| `verdict` | `text` | Warning, otherwise `NULL`. |

**`PG_STAT_IO`** (rows with any reads, writes or extends)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `PG_STAT_IO`. |
| `backend_type`, `object`, `context` | `text` | `pg_stat_io` dimensions. |
| `reads`, `writes`, `extends`, `hits`, `evictions`, `reuses`, `fsyncs` | `bigint` | Operation counts. |
| `avg_read_ms_per_io`, `avg_write_ms_per_io` | `numeric` | Mean latency. Zero unless `track_io_timing` is on. |
| `stats_reset` | `timestamptz` | Last statistics reset. |

## pg-query-throughput-snapshot

One row of cumulative counters. It reads the checkpoint counters through `query_to_xml()`, so the server must be built with XML support. On PostgreSQL 17 and later, `buffers_checkpoint_cum` comes from `pg_stat_checkpointer` and `buffers_backend_cum` is the writes of `client backend` rows in `pg_stat_io` on relations, which is not the same counter as before 17.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `timestamptz` | Sample time. |
| `server_addr` | `inet` | Server address. |
| `stats_reset_at` | `timestamptz` | Earliest database statistics reset. |
| `stats_window_secs` | `bigint` | Seconds since that reset. |
| `commits_cum`, `rollbacks_cum`, `blks_hit_cum`, `blks_read_cum`, `tup_returned_cum`, `tup_fetched_cum`, `tup_inserted_cum`, `tup_updated_cum`, `tup_deleted_cum`, `deadlocks_cum`, `temp_files_cum`, `temp_bytes_cum` | `numeric` | Totals over all databases. |
| `commits_per_sec_avg`, `rollbacks_per_sec_avg` | `numeric` | Averages over the window. |
| `cache_hit_pct`, `rollback_pct` | `numeric` | Ratios. |
| `buffers_checkpoint_cum`, `buffers_clean_cum`, `buffers_backend_cum`, `bg_maxwritten_clean_cum` | `bigint` | Background writer counters. |
| `connections_now`, `connections_active_now` | `bigint` | Sessions, excluding this one. |

## pg-replication-lag-snapshot

One row.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `timestamptz` | Sample time. |
| `primary_addr` | `inet` | Address of the server queried. |
| `is_standby` | `boolean` | In recovery. |
| `connected_standbys` | `bigint` | Rows in `pg_stat_replication`. |
| `worst_replay_lag_bytes` | `numeric` | Largest replay lag in bytes. |
| `worst_write_lag_secs`, `worst_flush_lag_secs`, `worst_replay_lag_secs` | `numeric(18,2)` | Largest lag intervals in seconds. |
| `total_slots`, `active_slots`, `inactive_slots` | `bigint` | Replication slot counts. |
| `max_wal_retained_bytes` | `numeric` | Most WAL held by one slot. |
| `local_replay_lag_bytes` | `numeric` | Received minus replayed WAL on a standby, otherwise `NULL`. |
| `verdict` | `text` | Inactive slot or lag warning, otherwise `NULL`. |

## pg-vacuum-pressure-snapshot

One row for the current database. Table figures cover tables with more than 1000 live tuples.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `timestamptz` | Sample time. |
| `database_name` | `name` | Current database. |
| `worst_dead_ratio` | `numeric` | Highest dead to live tuple ratio. |
| `worst_dead_ratio_table` | `name` | Table with that ratio. |
| `total_dead_tuples`, `total_live_tuples` | `numeric` | Sums. |
| `oldest_xid_age` | `integer` | `age(datfrozenxid)` of the current database. |
| `oldest_xmin_holder` | `text` | Oldest `backend_xmin` transaction ID (not a PID). |
| `oldest_xmin_xact_age_secs` | `numeric` | Age of the oldest transaction that has a `backend_xmin`. |
| `vacuums_running_now`, `vacuums_scanning_heap` | `bigint` | Rows in `pg_stat_progress_vacuum`. |
| `autovacuum_setting`, `autovacuum_max_workers` | `text` | Current settings. |
| `verdict` | `text` | Wraparound, dead tuple or long transaction warning, otherwise `NULL`. |

## pg-unused-indexes

All user indexes, unused non-unique ones first, larger before smaller.

| Column | Type | Description |
| --- | --- | --- |
| `schemaname` | `name` | Schema. |
| `table_name` | `name` | Table. |
| `index_name` | `name` | Index. |
| `index_size` | `text` | Pretty-printed size. |
| `index_size_bytes` | `bigint` | Size in bytes. |
| `scans_since_reset` | `bigint` | `idx_scan`. |
| `tuples_read`, `tuples_fetched` | `bigint` | Index tuple counters. |
| `reset_age_days` | `bigint` | Days since the statistics reset. `NULL` if never reset. |
| `verdict` | `text` | Keep, wait, drop candidate or active. |

## pg-role-audit

Two result sets.

**`ELEVATED`** (roles with a powerful attribute)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `ELEVATED`. |
| `role_name` | `name` | Role. |
| `is_superuser`, `can_create_role`, `can_create_db`, `bypasses_rls`, `can_replicate`, `can_login` | `boolean` | Role attributes. |
| `valid_until` | `timestamptz` | Password expiry. |
| `note` | `text` | Most severe attribute explained. |

**`NESTED`** (login roles that reach SUPERUSER, CREATEROLE or BYPASSRLS through membership)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `text` | Always `NESTED`. |
| `effective_user` | `name` | Login role. |
| `reaches_role` | `name` | Powerful role reached. |
| `nesting_depth` | `integer` | Membership hops. |
| `effective_attribute` | `text` | Attribute reached. |

---

# 🟧 MySQL

## mysql-top-queries

| Column                    | Type        | Description                                                              |
| ------------------------- | ----------- | ------------------------------------------------------------------------ |
| `rank`                    | `bigint`    | Position by `total_latency_ms`.                                          |
| `query_digest`            | `varchar`   | Stable digest hash from `events_statements_summary_by_digest`.           |
| `schema_name`             | `varchar`   | Schema the digest was observed in.                                       |
| `executions`              | `bigint`    | `COUNT_STAR`.                                                            |
| `total_latency_ms`        | `decimal`   | Cumulative latency.                                                      |
| `avg_latency_ms`          | `decimal`   | Mean latency.                                                            |
| `min_latency_ms`          | `decimal`   | Minimum observed latency.                                                |
| `max_latency_ms`          | `decimal`   | Maximum observed latency.                                                |
| `total_rows_examined`     | `bigint`    | Sum of rows examined across executions.                                  |
| `avg_rows_examined`       | `bigint`    | Mean rows examined.                                                      |
| `total_rows_sent`         | `bigint`    | Sum of rows actually returned.                                           |
| `total_errors`            | `bigint`    | Errors raised across executions.                                         |
| `exec_no_index_used`      | `bigint`    | Executions where no index was used (full scan).                          |
| `exec_no_good_index_used` | `bigint`    | Executions where indexes existed but optimizer chose not to use them.    |
| `first_seen`, `last_seen` | `timestamp` | Window of observation.                                                   |
| `query_preview`           | `varchar`   | First 200 chars of normalized query text.                                |

## mysql-innodb-row-lock-waits

Two result sets with different columns.

**`CUMULATIVE`** (one row per status variable)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `CUMULATIVE`. |
| `metric` | `varchar` | `Innodb_row_lock_*` status variable name. |
| `value` | `varchar` | Status value. |

**`PER_TABLE`** (25 largest groups in `performance_schema.data_locks`)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `PER_TABLE`. |
| `schema_name`, `table_name` | `varchar` | Locked table. |
| `LOCK_TYPE`, `LOCK_MODE`, `LOCK_STATUS` | `varchar` | Lock attributes. |
| `lock_rows` | `bigint` | Number of lock rows in the group. |

## mysql-blocking-chain

| Column                  | Type      | Description                                              |
| ----------------------- | --------- | -------------------------------------------------------- |
| `wait_age_secs`         | `bigint`  | Seconds the waiter has been blocked.                     |
| `schema_name`           | `varchar` | Schema of the locked table.                              |
| `table_name`            | `varchar` | Table being contended on.                                |
| `index_name`            | `varchar` | Index where the lock is taken (NULL = row/gap on heap).  |
| `lock_type`             | `varchar` | `RECORD`, `TABLE`, etc.                                  |
| `waiting_pid`           | `bigint`  | Waiter process id.                                       |
| `waiting_query`         | `text`    | Query text the waiter is running.                        |
| `waiting_lock_mode`     | `varchar` | Mode requested.                                          |
| `blocking_pid`          | `bigint`  | Blocker process id.                                      |
| `blocking_query`        | `text`    | Query text of the blocker (NULL when blocker is idle).   |
| `blocking_lock_mode`    | `varchar` | Mode held.                                               |
| `waiting_host`, `waiting_user`, `blocking_host`, `blocking_user` | `varchar` | Connection identifiers from `processlist`. |

## mysql-largest-tables

| Column               | Type      | Description                                                              |
| -------------------- | --------- | ------------------------------------------------------------------------ |
| `rank`               | `bigint`  | Position by total_mb.                                                    |
| `schema_name`        | `varchar` | Schema name.                                                             |
| `table_name`         | `varchar` | Table name.                                                              |
| `engine`             | `varchar` | Storage engine (InnoDB, MyISAM, ...).                                    |
| `row_count_estimate` | `bigint`  | InnoDB sampled estimate; not exact.                                      |
| `data_mb`            | `decimal` | Data length in MB.                                                       |
| `index_mb`           | `decimal` | Index length in MB.                                                      |
| `total_mb`           | `decimal` | Sum of data + index.                                                     |
| `data_free_mb`       | `decimal` | Reported free space in the table's allocated segment.                    |
| `data_free_pct`      | `decimal` | `data_free / data * 100` — fragmentation proxy for InnoDB.              |
| `row_format`         | `varchar` | `Compact`, `Dynamic`, `Compressed`, ...                                  |
| `create_time`, `update_time` | `datetime` | Filesystem-level timestamps.                                    |

## mysql-replication-status

Four result sets with different columns.

**`CONNECTION`** (one row per channel)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `CONNECTION`. |
| `CHANNEL_NAME` | `char` | Channel. |
| `service_state` | `enum` | I/O thread state. |
| `source_endpoint` | `varchar` | `host:port` of the source. |
| `replication_user` | `char` | Replication account. |
| `connection_settings` | `varchar` | GTID auto-position and SSL setting. |
| `last_heartbeat` | `timestamp` | Latest heartbeat. |
| `last_error_no` | `int` | Last connection error number. |
| `last_error_msg` | `varchar` | Last connection error message. |

**`APPLIER`** (one row per channel)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `APPLIER`. |
| `CHANNEL_NAME` | `char` | Channel. |
| `coord_state` | `enum` | Applier state. |
| `remaining_delay` | `int` | Remaining configured delay. |
| `last_error_no` | `int` | Highest worker error number, 0 when none. |
| `last_error_msg` | `varchar` | Worker error message. |

**`APPLIER_LAG`** (one row per channel)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `APPLIER_LAG`. |
| `CHANNEL_NAME` | `char` | Channel. |
| `workers_running`, `workers_total` | `bigint` | Worker counts. |
| `last_apply_ts` | `timestamp` | End of the latest apply. |
| `lag_seconds` | `bigint` | Seconds since the original commit of the latest applied transaction. |

**`GROUP_REPL`** (one row per group member)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `GROUP_REPL`. |
| `member_id`, `member_host`, `member_port` | `varchar` | Member identity. |
| `member_state`, `member_role`, `member_version` | `varchar` | Member status. |

## mysql-instance-overview

| Column     | Type      | Description                                            |
| ---------- | --------- | ------------------------------------------------------ |
| `section`  | `varchar` | `IDENTITY`, `UPTIME`, `WORKLOAD`, `INNODB`.            |
| `metric`   | `varchar` | Metric within the section.                             |
| `value`    | `varchar` | Stringified value.                                     |
| `note`     | `varchar` | Optional context.                                      |

## mysql-table-fragmentation

Ranks tables by reclaimable space (data_free), absolute and as a share of the table, with an OPTIMIZE TABLE suggestion. Read-only; data_free is an estimate for file-per-table tablespaces.

| Column | Type | Description |
| --- | --- | --- |
| `schema_name` | `varchar` | Database (schema). |
| `table_name` | `varchar` | Table. |
| `engine` | `varchar` | Storage engine. |
| `approx_rows` | `bigint` | Approximate row count (information_schema estimate). |
| `size_mb` | `decimal` | data_length + index_length, in MB. |
| `free_mb` | `decimal` | data_free in MB (reclaimable estimate). |
| `free_pct` | `decimal` | Free space as percent of total. |
| `suggested_action` | `text` | OPTIMIZE TABLE statement, or NULL. Text only. |
| `verdict` | `varchar` | Plain-language recommendation. |

## mysql-schema-privilege-grants

Schema- and table-scoped grants on user databases, with re-grantable and write/DDL privileges floated to the top. Read-only.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | `SCHEMA_GRANT` or `TABLE_GRANT`. |
| `grantee` | `varchar` | Account the privilege was granted to (`'user'@'host'`). |
| `schema_name` | `varchar` | Database the grant applies to. |
| `object_name` | `varchar` | Table name, or `*` for a schema-level grant. |
| `privilege` | `varchar` | SELECT / INSERT / UPDATE / DROP / etc. |
| `is_grantable` | `varchar` | YES if the grantee can re-grant it. |
| `verdict` | `varchar` | Plain-language risk note. |

## mysql-tls-and-transport-security

Transport-security posture: TLS availability, offered versions, `require_secure_transport`, and accounts with no SSL requirement. Read-only.

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | `GLOBAL` or `ACCOUNTS`. |
| `item` | `varchar` | Variable name, or `accounts_without_ssl_requirement`. |
| `value` | `varchar` | The variable value, or the count of such accounts. |
| `verdict` | `varchar` | Plain-language posture note. |

## mysql-getting-started

Five result sets, each with a `section` column.

**`IDENTITY`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `IDENTITY`. |
| `mysql_version`, `compile_os`, `hostname` | `varchar` | Version, build OS and host. |
| `server_id` | `bigint` | Server ID. |
| `is_read_only` | `int` | 1 when `read_only` is on. |
| `sql_mode`, `time_zone` | `varchar` | Session values. |

**`UPTIME`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `UPTIME`. |
| `uptime_seconds` | `varchar` | `Uptime` status value. |
| `uptime_pretty` | `varchar` | Days, hours and minutes. |

**`CONNECTIONS`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `CONNECTIONS`. |
| `threads_connected`, `threads_running` | `varchar` | Current values. |
| `max_used_connections_ever` | `varchar` | High-water mark. |
| `configured_max_connections` | `bigint` | `max_connections`. |

**`DATABASES`** (user schemas)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `DATABASES`. |
| `database_name`, `charset`, `collation` | `varchar` | Schema and its defaults. |

**`ENGINES`** (available storage engines, default first)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `ENGINES`. |
| `storage_engine`, `support_level`, `supports_transactions` | `varchar` | Engine details. |
| `note` | `varchar` | Says whether the default engine is InnoDB. |

## mysql-innodb-deep-status

Six result sets. Values from `information_schema.INNODB_METRICS` use `COUNT_RESET`.

**`SEMAPHORES`**

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime(6)` | Sample time. |
| `section` | `varchar` | Always `SEMAPHORES`. |
| `metric` | `varchar` | RW-lock spin and OS wait metric name. |
| `value` | `bigint` | Counter value. |
| `status` | `varchar` | Whether the metric is enabled. |
| `SUBSYSTEM` | `varchar` | Metric subsystem. |

**`BUFFER_POOL_DEEP`** (one row per buffer pool instance)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `BUFFER_POOL_DEEP`. |
| `pool_id` | `bigint` | Instance. |
| `pool_pages`, `data_pages`, `old_data_pages`, `dirty_pages` | `bigint` | Page counts. |
| `pending_decompress`, `pending_reads`, `pending_flush_lru`, `pending_flush_list` | `bigint` | Pending work. |
| `pages_made_young_cum`, `pages_not_made_young_cum`, `read_ahead_cum`, `read_ahead_evicted_cum` | `bigint` | Cumulative counters. |

**`REDO_LOG`**, **`AHI`** and **`ROW_OPS`** (one row per metric)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | `REDO_LOG`, `AHI` or `ROW_OPS`. |
| `metric` | `varchar` | Status variable or InnoDB metric name. |
| `value` | `varchar or bigint` | Status variables are strings, InnoDB metrics are integers. |

**`HISTORY_LIST`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `HISTORY_LIST`. |
| `metric` | `varchar` | Always `history_list_length`. |
| `value` | `bigint` | History list length. |
| `verdict` | `varchar` | Warning above 100000 or 1000000, otherwise `NULL`. |

## mysql-health-snapshot

One row, meant to be collected on a schedule. Status values come from `performance_schema.global_status` as strings.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime(6)` | Sample time. |
| `hostname`, `version` | `varchar` | Host and version. |
| `server_id`, `max_connections` | `bigint` | Server ID and limit. |
| `threads_connected`, `threads_running` | `varchar` | Current values. |
| `questions_cumulative`, `com_select_cumulative`, `com_insert_cumulative`, `com_update_cumulative`, `com_delete_cumulative`, `slow_queries_cumulative`, `aborted_clients_cumulative` | `varchar` | Counters since startup. |
| `innodb_dirty_pages`, `innodb_row_lock_waits_now`, `innodb_row_lock_time_cumulative` | `varchar` | InnoDB values. |
| `replica_lag_secs` | `bigint` | Seconds since the original commit of the latest applied transaction. `NULL` when there are no applier rows. |

## mysql-innodb-pressure-snapshot

One row.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime(6)` | Sample time. |
| `hostname` | `varchar` | Host. |
| `buffer_pool_size_mb` | `decimal` | Buffer pool size. |
| `buffer_pool_instances` | `bigint` | Instances. |
| `pages_total`, `pages_data`, `pages_dirty`, `pages_free` | `varchar` | Buffer pool page counts. |
| `dirty_pages_pct` | `double` | Dirty pages as a share of data pages. |
| `bp_read_requests_cum`, `bp_reads_to_disk_cum` | `varchar` | Logical and physical reads. |
| `bp_hit_rate_pct` | `double` | Hit rate. |
| `row_lock_waits_now`, `row_lock_waits_cum`, `row_lock_time_ms_cum`, `row_lock_time_avg_ms` | `varchar` | Row lock figures. |
| `data_read_bytes_cum`, `data_written_bytes_cum` | `varchar` | Bytes moved. |
| `pending_reads_now`, `pending_writes_now` | `varchar` | Pending IO. |
| `verdict` | `varchar` | Dirty page or lock wait warning, otherwise `NULL`. |

## mysql-query-throughput-snapshot

One row of status counters.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime(6)` | Sample time. |
| `hostname` | `varchar` | Host. |
| `server_id` | `bigint` | Server ID. |
| `uptime_secs` | `varchar` | Seconds since startup. |
| `questions_cum`, `queries_cum`, `com_select_cum`, `com_insert_cum`, `com_update_cum`, `com_delete_cum`, `com_commit_cum`, `com_rollback_cum` | `varchar` | Statement counters. |
| `slow_queries_cum`, `aborted_clients_cum`, `aborted_connects_cum`, `conn_err_max_cum` | `varchar` | Problem counters. |
| `questions_per_sec_avg`, `slow_queries_per_sec_avg` | `double` | Averages over the whole uptime. |
| `tmp_disk_tables_cum`, `sort_merge_passes_cum` | `varchar` | On-disk temporary tables and sort merge passes. |

## mysql-replication-lag-snapshot

One row. It always returns, with `NULL` replication fields on a server that is not a replica.

| Column | Type | Description |
| --- | --- | --- |
| `sample_utc` | `datetime(6)` | Sample time. |
| `replica_hostname` | `varchar` | Host. |
| `replica_server_id` | `bigint` | Server ID. |
| `is_read_only`, `is_super_read_only` | `int` | 1 when on. |
| `channels` | `text` | Comma-separated channel names. |
| `any_channel_off`, `any_applier_off` | `int` | 1 when any channel or applier is `OFF`. |
| `lag_seconds` | `bigint` | Seconds since the original commit of the latest applied transaction. |
| `last_apply_ts` | `timestamp(6)` | End of the latest apply. |
| `applier_workers_total`, `applier_workers_running` | `bigint` | Worker counts. |
| `last_applier_error_no` | `int` | Highest error number, 0 when none. |
| `last_applier_error_msg` | `text` | Error message. |
| `group_member_states` | `text` | Comma-separated Group Replication member states. |
| `verdict` | `varchar` | Applier off, lag above 60 seconds or logged error, otherwise `NULL`. |

## mysql-innodb-trx-deep

One row per InnoDB transaction, oldest first. It uses `performance_schema.data_lock_waits`, which needs MySQL 8.0 or later.

| Column | Type | Description |
| --- | --- | --- |
| `trx_id` | `bigint` | Transaction ID. |
| `state` | `varchar` | Transaction state. |
| `started_at` | `datetime` | Start time. |
| `age_secs` | `bigint` | Age. |
| `isolation_level` | `varchar` | Isolation level. |
| `lock_structs`, `rows_locked`, `rows_modified`, `lock_memory_bytes`, `concurrency_tickets` | `bigint` | InnoDB transaction counters. |
| `unique_checks`, `fk_checks` | `int` | Check flags. |
| `mysql_thread_id` | `bigint` | Connection ID. |
| `client_host`, `user_name`, `connected_db`, `thread_command`, `thread_state` | `varchar` | From `processlist`. |
| `current_statement` | `varchar` | First 200 characters, or `<idle in transaction>`. |
| `wait_started` | `datetime` | Start of the current lock wait. |
| `waiting_secs` | `bigint` | Length of that wait. |
| `waiting_for_lock_id` | `varchar` | Requested lock ID. |
| `sessions_blocked_by_this` | `bigint` | Number of lock wait rows where this transaction's thread is the blocker. |
| `verdict` | `varchar` | Long, idle, waiting or large-scope warning, otherwise `NULL`. |

## mysql-io-and-buffer-pool

Four result sets.

**`HEADLINE`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `HEADLINE`. |
| `metric` | `varchar` | `buffer_pool_size_mb`, `buffer_pool_instances`, `buffer_pool_pages_total` or `buffer_pool_pages_dirty`. |
| `value` | `varchar` | Value as a string. |
| `note` | `varchar` | Explanation, or `NULL`. |

**`HIT_RATE`** (one row)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `HIT_RATE`. |
| `read_requests`, `read_misses_to_disk` | `varchar` | Logical and physical reads. |
| `misses_per_second` | `double` | Average over the whole uptime. |
| `hit_rate_pct` | `double` | Hit rate. |
| `note` | `varchar` | Warning above 100 or 1000 misses per second, otherwise `NULL`. |

**`PER_INSTANCE`** (one row per buffer pool instance)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `PER_INSTANCE`. |
| `pool_id`, `pool_pages`, `data_pages`, `free_pages`, `dirty_pages` | `bigint` | Instance page counts. |
| `pct_full`, `pct_dirty` | `decimal` | Ratios. |
| `hit_rate_per_thousand` | `bigint` | `HIT_RATE` column of the view. |

**`TOP_IO_FILES`** (15 files with the most IO bytes)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `TOP_IO_FILES`. |
| `file_path` | `varchar` | File. |
| `reads`, `writes` | `bigint` | Operation counts. |
| `total_read`, `total_written`, `total_io` | `varchar` | Human-readable byte totals. |

## mysql-unused-indexes

Indexes listed by `sys.schema_unused_indexes`, largest first.

| Column | Type | Description |
| --- | --- | --- |
| `schema_name`, `table_name`, `index_name` | `varchar` | Index identity. |
| `index_size_mb` | `decimal` | Size from `mysql.innodb_index_stats`. `NULL` when no statistics row exists. |
| `server_uptime_secs` | `varchar` | Seconds since startup. |
| `verdict` | `varchar` | Keep (primary key), wait (uptime under 7 days) or drop candidate. |

## mysql-user-audit

Three result sets.

**`ELEVATED`** (accounts with a powerful global privilege or host `%`)

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `ELEVATED`. |
| `user_name`, `host_pattern` | `char` | Account. |
| `account_locked`, `password_expired` | `enum` | `Y` or `N`. |
| `password_last_changed` | `timestamp` | Last password change. |
| `pwd_age_days` | `int` | Password age. |
| `auth_plugin` | `char` | Authentication plugin. |
| `has_super`, `has_grant_option`, `has_reload`, `has_shutdown`, `has_process`, `has_file` | `enum` | `Y` or `N`. |
| `note` | `varchar` | All matching risk labels joined with a pipe. |

**`DYNAMIC_PRIVS`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `DYNAMIC_PRIVS`. |
| `user_name`, `host_pattern` | `char` | Account. |
| `privilege` | `char` | Dynamic privilege from the script's list. |
| `with_grant_option` | `enum` | `Y` or `N`. |

**`WILDCARD_HOSTS`**

| Column | Type | Description |
| --- | --- | --- |
| `section` | `varchar` | Always `WILDCARD_HOSTS`. |
| `user_name`, `host_pattern` | `char` | Account. |
| `auth_plugin` | `char` | Authentication plugin. |
| `note` | `varchar` | Risk label. |

---

# 🟩 MongoDB

MongoDB scripts return JSON documents (printed via `printjson`). The schemas below describe the document shape, not a tabular column list.

## mongo-current-slow-ops

```
{
    opid:           number,
    secs_running:   number,
    microsecs_running: number,
    op:             "query" | "command" | "update" | "remove" | "getmore" | "insert",
    ns:             "<db>.<coll>",
    client:         string,
    appName:        string,
    desc:           string,
    currentOpTime:  ISODate,
    waitingForLock: boolean,
    numYields:      number,
    lockStats:      object,
    commandPreview: string  // first 400 chars
}
```

## mongo-profiler-summary

```
{
    ns:                 "<db>.<coll>",
    op:                 string,
    hasIndex:           boolean,
    samples:            number,
    total_millis:       number,
    avg_millis:         number,
    max_millis:         number,
    avg_keys_examined:  number,
    avg_docs_examined:  number,
    avg_nreturned:      number,
    example_planSummary: string
}
```

## mongo-replica-set-status

Printed as console output rather than a single document; key lines per member:

```
[id] host  state=PRIMARY|SECONDARY|...  health=1|0  uptime=Ns  lag=Ns  [⚠️ flag]
```

Plus an `oplog window` line (minutes), `oplog size`, and the election config table.

## mongo-index-usage

```
{
    collection:        string,
    index_name:        string,
    ops_since_reset:   number,
    counter_since:     ISODate,
    counter_age_hours: number,
    verdict:           "candidate-for-drop"
                     | "zero-but-counter-too-fresh"
                     | "low-usage"
                     | "active"
}
```

## mongo-collection-sizes

```
{
    collection:         string,
    document_count:     number,
    avg_doc_size_bytes: number,
    size_mb:            number,
    storage_size_mb:    number,
    index_size_mb:      number,
    free_storage_mb:    number,
    fragmentation_pct:  number,
    capped:             boolean,
    sharded:            boolean
}
```

## mongo-instance-overview

```
{
    IDENTITY: { version, gitVersion, modules, deployment, rs_role, host, os, cpu_arch },
    UPTIME:   { uptime_secs, local_time },
    WORKLOAD: { connections_current, connections_available, active_clients_total,
                op_inserts_per_sec, op_queries_per_sec, op_updates_per_sec,
                op_deletes_per_sec, opcounter_note },
    DATABASES:      { count, names },
    STORAGE_ENGINE: { name, supportsCommittedReads, readOnly }
}
```

## mongo-compaction-candidates

Ranks collections by WiredTiger fragmentation (freeStorageSize / storageSize) and flags compaction candidates. Read-only; the suggested command is text and assumes a rolling secondary operation.

| Field | Type | Description |
| --- | --- | --- |
| `collection` | `string` | Collection name. |
| `storage_size_mb` | `number` | On-disk storage size (MB). |
| `free_storage_mb` | `number` | Reclaimable free storage (MB, WiredTiger). |
| `fragmentation_pct` | `number` | free / storage as a percent. |
| `suggested_action` | `string \| null` | compact command (run on a secondary), or null. |
| `verdict` | `string` | Plain-language recommendation. |

## mongo-getting-started

Console text, not a JSON document. Five blocks, followed by next-step hints.

| Block | Type | Description |
| --- | --- | --- |
| `IDENTITY` | `text` | MongoDB version, git revision, host, deployment type, member role and OS. |
| `UPTIME` | `text` | Uptime and server local time. |
| `CONNECTIONS` | `text` | Current, available and total created connections, active readers and writers. |
| `DATABASES` | `text` | One line per database (without admin, config, local) with size in MB, largest first. |
| `STORAGE ENGINE` | `text` | Engine name and whether it is persistent. |

## mongo-health-snapshot

One document.

| Field | Type | Description |
| --- | --- | --- |
| `sample_utc` | `date` | Sample time. |
| `host` | `string` | Host. |
| `deployment` | `string` | `replicaSet:<name>`, or `standalone` when `replSetGetStatus` is unavailable. |
| `rs_role` | `string or null` | `primary`, `secondary` or `state-N`. |
| `uptime_secs` | `number` | Uptime. |
| `conn_current`, `conn_available`, `conn_active` | `number` | Connections and active clients. |
| `op_insert_cumulative`, `op_query_cumulative`, `op_update_cumulative`, `op_delete_cumulative`, `op_command_cumulative` | `number` | Opcounters since startup. |
| `replica_lag_secs` | `number or null` | Set only when this member is a secondary. |
| `wt_cache_used_bytes`, `wt_cache_max_bytes`, `wt_cache_dirty_bytes` | `number` | WiredTiger cache. |
| `network_bytes_in_cumulative`, `network_bytes_out_cumulative` | `number` | Network traffic. |

## mongo-query-throughput-snapshot

One document.

| Field | Type | Description |
| --- | --- | --- |
| `sample_utc` | `date` | Sample time. |
| `host` | `string` | Host. |
| `uptime_secs` | `number` | Uptime. |
| `op_insert_cum`, `op_query_cum`, `op_update_cum`, `op_delete_cum`, `op_command_cum`, `op_getmore_cum` | `number` | Opcounters. |
| `op_repl_insert_cum`, `op_repl_query_cum`, `op_repl_update_cum`, `op_repl_delete_cum`, `op_repl_command_cum` | `number` | Replicated opcounters. |
| `net_bytes_in_cum`, `net_bytes_out_cum`, `net_num_requests_cum` | `number` | Network counters. |
| `assert_warning_cum`, `assert_user_cum` | `number` | Assert counters. |
| `conn_current`, `conn_available` | `number` | Connections. |
| `active_clients_now`, `active_writers_now`, `active_readers_now` | `number` | Active clients. |
| `op_query_per_sec_avg`, `op_insert_per_sec_avg`, `op_update_per_sec_avg`, `op_delete_per_sec_avg` | `number` | Averages over the whole uptime. |
| `note` | `string` | How to derive rates from two samples. |

## mongo-replication-lag-snapshot

One document. Without replica set access it has only `sample_utc`, `deployment` and `error`.

| Field | Type | Description |
| --- | --- | --- |
| `sample_utc` | `date` | Status time. |
| `rs_set` | `string` | Replica set name. |
| `primary_name` | `string or null` | Primary host. |
| `secondaries_total`, `secondaries_healthy` | `number` | Secondary counts. |
| `worst_lag_secs` | `number or null` | Largest lag. |
| `oplog_window_mins` | `number or null` | Time span of the local oplog. |
| `oplog_size_mb` | `number or null` | Oplog maximum size. |
| `stuck_optime_count` | `number` | Secondaries with `optime_stuck_secs` above 30. |
| `per_secondary` | `array` | `member_id`, `name`, `state`, `health`, `uptime_secs`, `lag_secs`, `optime_stuck_secs`, `last_heartbeat`, `last_heartbeat_recv`, `sync_source`. |
| `verdict` | `string or null` | Oplog overrun, stuck optime or lag warning. |

## mongo-wt-cache-pressure-snapshot

One document, or a single text line when the node does not use WiredTiger.

| Field | Type | Description |
| --- | --- | --- |
| `sample_utc` | `date` | Sample time. |
| `host` | `string` | Host. |
| `uptime_secs` | `number` | Uptime. |
| `cache_used_bytes`, `cache_max_bytes`, `cache_dirty_bytes` | `number` | Cache sizes. |
| `cache_used_pct`, `cache_dirty_pct` | `number or null` | Used share of maximum, dirty share of used. |
| `pages_read_into_cache_cum`, `pages_written_from_cache_cum` | `number` | Page traffic. |
| `eviction_pages_evicted_cum` | `number` | Pages evicted by application threads. |
| `eviction_unmodified_pages_cum`, `eviction_modified_pages_cum` | `number` | Evicted pages by kind. |
| `read_tickets_available`, `read_tickets_out`, `write_tickets_available`, `write_tickets_out` | `number or null` | Concurrency tickets, `null` when not reported. |
| `verdict` | `string or null` | Cache pressure warning. |

## mongo-oplog-tailing-pattern

Console text with embedded arrays, for the last `OPLOG_WINDOW_SECS` seconds (default 60). It needs a replica set member with read access to `local`.

| Block | Type | Description |
| --- | --- | --- |
| `header` | `text` | Replica set name, member state and window. |
| `WRITE PATTERN` | `array` | Total operations, rate, then up to 25 entries with `count`, `ns`, `op`, `first_ts`, `last_ts`. |
| `MULTI-DOC TRANSACTIONS IN WINDOW` | `array` | Up to 10 `op: "c"` entries with `o.applyOps`, `lsid` and `txnNumber` (vectored inserts excluded). Shows `ts`, `ns`, `lsid`, `txnNumber`, printed only when there are any. One transaction can span several entries. |
| `TOP 10 NOISY NAMESPACES` | `array` | `ops` and `ns`. |
| `SAMPLES FROM namespace` | `text` | Up to 3 oplog entries (`ts`, `op`, `ns`, `o`, `o2`) cut at 600 characters. These contain document data. |

## mongo-role-graph

Three blocks covering users and custom roles defined in the `admin` database.

**Custom role graph** (array)

| Field | Type | Description |
| --- | --- | --- |
| `role`, `db` | `string` | Role identity. |
| `direct_inherited_count`, `transitive_role_count` | `number` | Inherited role counts. |
| `reaches_builtins` | `array` | Roles reached that are not custom roles. |
| `direct_privileges` | `number` | Privilege entries on the role. |
| `verdict` | `string` | Dangerous path, deep nesting or standard. |

**User effective-role graph** (array)

| Field | Type | Description |
| --- | --- | --- |
| `user`, `db` | `string` | User identity. |
| `direct_roles` | `array` | `role@db` strings. |
| `effective_role_count` | `number` | Roles after expansion. |
| `directly_dangerous`, `indirectly_dangerous` | `array` | Powerful built-in roles held directly or through custom roles. |
| `auth_mechanisms` | `string` | Comma-separated, or `<unknown>`. |
| `verdict` | `string` | Risk label. |

**Summary** (document)

| Field | Type | Description |
| --- | --- | --- |
| `custom_roles_total`, `custom_roles_with_dangerous_paths` | `number` | Role counts. |
| `users_total`, `users_directly_dangerous`, `users_indirectly_dangerous` | `number` | User counts. |

## mongo-user-audit

A heading line and an array of users from the `admin` database. A second array lists custom roles when there are any. If `usersInfo` returns nothing usable, the script prints a message and the raw result.

**Users**

| Field | Type | Description |
| --- | --- | --- |
| `user`, `db` | `string` | User identity. |
| `roles` | `string` | Comma-separated `role@db`. |
| `auth_mechanisms` | `string` | Comma-separated, or `<unknown>`. |
| `custom_data_keys` | `array` | Key names in `customData`, without values. |
| `verdict` | `string` | Risk labels joined with a pipe. |

**Custom roles**

| Field | Type | Description |
| --- | --- | --- |
| `role`, `db` | `string` | Role identity. |
| `inherited` | `string` | Comma-separated `role@db`. |
| `verdict` | `string` | Flags a directly inherited powerful role. |

## mongo-balancer-status

Console blocks with embedded JSON, for sharded clusters.

| Block | Type | Description |
| --- | --- | --- |
| `BALANCER STATE` | `document` | `enabled`, `running_now`, `active_window`, `autoSplit`. |
| `RECENT CHUNK MIGRATIONS` | `array` | Up to 20 `config.changelog` entries with `time`, `what`, `ns`, `details`, `server`. |
| `PER-COLLECTION BALANCE` | `array` | `ns`, `balancerCompliant`, `firstNonCompliantShard`, `chunkCount`, `note`. Built from `config.collections` entries that are not marked `dropped` or `unsplittable`. |
| `CHUNK COUNTS PER SHARD` | `array` | `_id` (shard) and `chunks`. |

## mongo-chunk-distribution

Console blocks with embedded JSON, for sharded clusters. Chunks are grouped by collection `uuid` and the namespace is looked up in `config.collections`. A chunk whose `uuid` has no match shows as `unknown uuid`. Collections marked `unsplittable` are left out of the distribution and shard-key blocks.

| Block | Type | Description |
| --- | --- | --- |
| `CHUNK DISTRIBUTION PER COLLECTION` | `array` | Up to 25 entries with `ns`, `total_chunks`, `per_shard` (`shard`, `chunks`), `max_to_mean_ratio`, `skew_flag`. |
| `SHARD-KEY DEFINITIONS` | `array` | `_id`, `key`, `unique`, `lastmod`. |
| `JUMBO CHUNKS` | `array` | Count, then up to 10 entries with `ns`, `shard`, `min`, `max`. |
