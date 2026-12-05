-- Complete the authenticated user's profile without granting direct table writes.
create or replace function public.complete_profile(p_full_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if nullif(trim(p_full_name), '') is null or length(trim(p_full_name)) > 120 then
    raise exception 'A valid full name is required';
  end if;

  update public.profiles
     set full_name = trim(p_full_name)
   where id = v_user_id and status = 'active';

  if not found then raise exception 'Active profile not found'; end if;
end;
$$;

revoke execute on function public.complete_profile(text) from public, anon;
grant execute on function public.complete_profile(text) to authenticated;
