-- Shakti 3: the on-device danger listener is a new SOS trigger source.
-- Mirrors TriggerSource.dangerListener ('DANGER_LISTENER') in the app and
-- TRIGGER_SOURCES in supabase/functions/emergency-dispatch/handler.ts.
-- Without this, incidents raised by the listener fail the CHECK constraint
-- and the cloud alert is rejected (the SMS path is unaffected).

alter table public.incident_reports
  drop constraint if exists incident_reports_trigger_source_check;

alter table public.incident_reports
  add constraint incident_reports_trigger_source_check
  check (trigger_source in ('HUD_TAP', 'TRIPLE_POWER', 'VOLUME_TRIPLE', 'SHAKE',
                            'VOICE_KEYWORD', 'TIMER_EXPIRED', 'DECOY_PIN',
                            'DANGER_LISTENER'));

create or replace function public.trigger_label(p_source text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p_source
    when 'HUD_TAP'         then 'SOS button'
    when 'TRIPLE_POWER'    then 'Power button x3'
    when 'VOLUME_TRIPLE'   then 'Volume key x3'
    when 'SHAKE'           then 'Shake or fall'
    when 'VOICE_KEYWORD'   then 'Voice keyword'
    when 'TIMER_EXPIRED'   then 'Escort timer expired'
    when 'DECOY_PIN'       then 'Duress PIN'
    when 'DANGER_LISTENER' then 'Danger listener'
    else 'SOS'
  end;
$$;
