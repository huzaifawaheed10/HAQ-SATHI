-- Run read-only in a third psql session after passing A/B backend PIDs with -v.
\set ON_ERROR_STOP on
\if :{?session_a_pid}
\else
  \echo 'Pass -v session_a_pid=<A_PID> and -v session_b_pid=<B_PID>.'
  \quit 3
\endif
\if :{?session_b_pid}
\else
  \echo 'Pass -v session_a_pid=<A_PID> and -v session_b_pid=<B_PID>.'
  \quit 3
\endif

SELECT activity.pid,
       activity.state,
       activity.wait_event_type,
       activity.wait_event,
       CASE WHEN activity.pid = :'session_b_pid'::integer
            THEN :'session_a_pid'::integer = ANY(pg_blocking_pids(activity.pid))
            ELSE false
       END AS session_b_blocked_by_a
FROM pg_stat_activity AS activity
WHERE activity.pid IN (:'session_a_pid'::integer, :'session_b_pid'::integer)
ORDER BY activity.pid;
