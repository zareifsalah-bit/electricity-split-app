-- Enable row-change delivery for authenticated customer and driver ride tracking.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'rides'
  ) then
    alter publication supabase_realtime add table public.rides;
  end if;
end
$$;

-- Replica identity ensures updates contain the ride primary key for stream consumers.
alter table public.rides replica identity full;
