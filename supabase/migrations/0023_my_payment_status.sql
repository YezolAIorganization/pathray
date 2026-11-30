-- 0023_my_payment_status.sql
-- What: adds get_my_payment_status(p_order_id), which lets a signed-in student read the
--       status and, only when the payment was rejected, the reject reason of the latest
--       payment on their OWN order. It returns nothing for anyone else's order.
-- Why:  students have no read access to the payments table (by design), so they could not
--       see why a payment was rejected. This exposes only status and reason, never the
--       receipt path, transaction ID or any admin field.
-- Rules: acts only on auth.uid(); security definer with a fixed search_path; executable by
--       signed-in users only, never anon or public.

create or replace function public.get_my_payment_status(p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_uid uuid := auth.uid();
  v_payment payments%rowtype;
begin
  if v_uid is null then
    raise exception 'Not signed in';
  end if;

  select p.* into v_payment
  from payments p
  join orders o on o.id = p.order_id
  join journeys j on j.id = o.journey_id
  where p.order_id = p_order_id
    and j.student_id = v_uid
  order by p.created_at desc
  limit 1;

  if not found then
    return jsonb_build_object('status', null, 'reason', null);
  end if;

  return jsonb_build_object(
    'status', v_payment.status,
    'reason', case when v_payment.status = 'rejected' then v_payment.reject_reason else null end
  );
end;
$function$;

revoke execute on function public.get_my_payment_status(uuid) from public, anon;
grant execute on function public.get_my_payment_status(uuid) to authenticated;