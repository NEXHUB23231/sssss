-- Only the admin adds scripts (admin_save_script). Members can no longer send them in, and there is nothing left to review.
revoke all on function public.submit_script(jsonb) from public, anon, authenticated;
revoke all on function public.review_submission(uuid, boolean, text) from public, anon, authenticated;
