-- Record whether a scan produced a Diagnosis or an Inconclusive Scan.
-- Inconclusive scans are kept in the Health Log but excluded from statistics.
alter table public.scan_history
    add column if not exists outcome text not null default 'diagnosis'
    check (outcome in ('diagnosis', 'inconclusive'));

comment on column public.scan_history.outcome is
    'diagnosis when the engine named a condition; inconclusive when the photo could not be read confidently. Inconclusive scans are excluded from Diagnosis statistics.';

comment on column public.scan_history.source is
    'Origin of the diagnosis: ai (edge function), local_model (bundled trained model), or demo_offline (bundled offline sample).';
