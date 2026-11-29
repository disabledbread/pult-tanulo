-- ============================================================================
-- MA2 Tanuló — 3. lépés: elméleti teszt — az oldal elhagyásának rögzítése.
-- Run in Supabase → SQL Editor, AFTER quiz-reports.sql. Safe to run again.
-- (A tanulási idő a progress JSON "time" / "lt" mezőiben van, ahhoz nem kell SQL.)
-- ============================================================================

alter table public.quiz_attempts add column if not exists leaves integer not null default 0;   -- hányszor hagyta el
alter table public.quiz_attempts add column if not exists away_s integer not null default 0;   -- összesen hány mp-re

-- the old 5-argument version is replaced by one with two extra (optional) arguments
drop function if exists public.learner_quiz_finish(text, uuid, int, int, jsonb);

create or replace function public.learner_quiz_finish(p_username text, p_id uuid, p_score int, p_total int, p_answers jsonb,
                                                      p_leaves int default 0, p_away_s int default 0)
returns json language plpgsql security definer set search_path = public as $$
declare u text := lower(trim(p_username)); r quiz_attempts;
begin
  if u !~ '^[a-z0-9._-]{2,32}$' then raise exception 'invalid username'; end if;
  if p_total is null or p_total < 1 or p_total > 100 or p_score is null or p_score < 0 or p_score > p_total then raise exception 'bad score'; end if;
  if pg_column_size(p_answers) > 100000 then raise exception 'answers too large'; end if;
  update quiz_attempts
     set finished_at = now(),
         duration_s  = greatest(0, round(extract(epoch from now() - started_at)))::int,
         score = p_score, total = p_total,
         passed = (p_score * 100 >= p_total * 80),
         answers = coalesce(p_answers, '[]'::jsonb),
         leaves = greatest(0, least(coalesce(p_leaves, 0), 10000)),
         away_s = greatest(0, least(coalesce(p_away_s, 0), 86400))
   where id = p_id and username = u and finished_at is null
  returning * into r;
  if r.id is null then raise exception 'attempt not found or already finished'; end if;
  return json_build_object('id', r.id, 'started_at', r.started_at, 'finished_at', r.finished_at,
    'duration_s', r.duration_s, 'score', r.score, 'total', r.total, 'passed', r.passed,
    'leaves', r.leaves, 'away_s', r.away_s);
end $$;

revoke all on function public.learner_quiz_finish(text, uuid, int, int, jsonb, int, int) from public;
grant execute on function public.learner_quiz_finish(text, uuid, int, int, jsonb, int, int) to anon, authenticated;
