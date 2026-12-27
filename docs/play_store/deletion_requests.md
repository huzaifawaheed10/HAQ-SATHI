# A request to delete an account that arrives by email

1. Check that it was sent from the account's own email address.
2. In the Supabase SQL editor of the production project, find the id in Authentication, Users.
3. Run, with that id:

```sql
begin;
select set_config('request.jwt.claim.sub', '<user id>', true);
select public.delete_my_account();
commit;
```

4. Reply that it is done. Do not keep the email longer than needed.
