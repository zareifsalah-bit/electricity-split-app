-- Ensure document object keys can only reference the authenticated driver's own folder.
drop policy if exists driver_docs_owner_insert on public.driver_verification_documents;
create policy driver_docs_owner_insert on public.driver_verification_documents
 for insert to authenticated with check (
   driver_id=auth.uid()
   and review_status='pending'
   and reviewed_by is null and reviewed_at is null
   and national_id_front_path like auth.uid()::text || '/%'
   and national_id_back_path like auth.uid()::text || '/%'
   and criminal_record_path like auth.uid()::text || '/%'
   and phone_ownership_path like auth.uid()::text || '/%'
 );
drop policy if exists driver_docs_owner_update_pending on public.driver_verification_documents;
create policy driver_docs_owner_update_pending on public.driver_verification_documents
 for update to authenticated using (driver_id=auth.uid() and review_status='pending')
 with check (
   driver_id=auth.uid() and review_status='pending'
   and reviewed_by is null and reviewed_at is null
   and national_id_front_path like auth.uid()::text || '/%'
   and national_id_back_path like auth.uid()::text || '/%'
   and criminal_record_path like auth.uid()::text || '/%'
   and phone_ownership_path like auth.uid()::text || '/%'
 );
