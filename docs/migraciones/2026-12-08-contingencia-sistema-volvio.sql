-- 8-dic-2026 · Facturación: botón «✅ El sistema volvió» en el panel de contingencia (decisión de Jennifer, 8-dic).
-- El plazo de 48 h para emitir la factura de contingencia se cuenta DESDE QUE SE RESTABLECE EL SERVICIO,
-- no desde la venta. Se guarda esa hora en fe_contingencia.sistema_volvio_en.
-- Si aún no se ha anotado, el plazo se sigue contando desde la venta (por precaución: nunca vence más tarde).

alter table public.fe_contingencia add column if not exists sistema_volvio_en timestamptz;
alter table public.fe_contingencia add column if not exists sistema_volvio_por uuid;

-- Anotar (o corregir) la hora en que volvió el sistema (internet o portal de la DIAN).
-- Cajera o administradora la anotan la primera vez; corregir una hora ya anotada solo la administradora.
create or replace function public.fn_fe_contingencia_sistema_volvio(p_origen text, p_origen_id uuid, p_cuando timestamptz default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_fila public.fe_contingencia%rowtype;
  v_cuando timestamptz := coalesce(p_cuando, now());
begin
  perform public.fn_fe_exigir_rol();
  select * into v_fila from public.fe_contingencia where origen = p_origen and origen_id = p_origen_id;
  if not found then raise exception 'Esa venta no está marcada como contingencia.'; end if;
  if v_fila.sistema_volvio_en is not null and auth.uid() is not null
     and coalesce(public.fn_rol_actual()::text, '') <> 'administrador' then
    raise exception 'Ya se anotó la hora en que volvió el sistema. Solo la administradora puede corregirla.' using errcode = '42501';
  end if;
  if v_cuando > now() + interval '5 minutes' then
    raise exception 'La hora en que volvió el sistema no puede ser futura.';
  end if;
  if v_cuando < v_fila.vendida_en then
    raise exception 'La hora en que volvió el sistema no puede ser anterior a la venta.';
  end if;
  update public.fe_contingencia
     set sistema_volvio_en = least(v_cuando, now()), sistema_volvio_por = auth.uid()
   where id = v_fila.id;
end $function$;

-- Lista de ventas en contingencia SIN factura emitida: el límite sale de la hora en que volvió el sistema,
-- o de la hora de la venta si todavía no se ha anotado.
create or replace function public.fn_fe_contingencia_pendientes()
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare v jsonb;
begin
  perform public.fn_fe_exigir_rol();
  with base as (
    select c.*, coalesce(c.sistema_volvio_en, c.vendida_en) + make_interval(hours => c.plazo_horas) as fecha_limite,
      case c.origen
        when 'venta_pos' then (select vp.consecutivo from public.ventas_pos vp where vp.id = c.origen_id)
        when 'pedido_canal' then (select pc.consecutivo from public.pedidos_canal_venta pc where pc.id = c.origen_id)
        else 'ACAD-' || left(c.origen_id::text, 6) end as consecutivo,
      case c.origen
        when 'venta_pos' then (select vp.total from public.ventas_pos vp where vp.id = c.origen_id)
        when 'pedido_canal' then (select pc.total_pedido from public.pedidos_canal_venta pc where pc.id = c.origen_id)
        else (select va.monto from public.ventas_academia va where va.id = c.origen_id) end as total,
      case c.origen when 'venta_pos' then (select vp.estado = 'anulada' from public.ventas_pos vp where vp.id = c.origen_id) else false end as anulada
    from public.fe_contingencia c
    where not exists (select 1 from public.documentos_electronicos d
                      where d.origen = c.origen and d.origen_id = c.origen_id and d.tipo = 'factura' and d.estado = 'emitida')
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'origen', b.origen, 'origen_id', b.origen_id, 'consecutivo', b.consecutivo, 'total', b.total,
      'vendida_en', b.vendida_en, 'sistema_volvio_en', b.sistema_volvio_en, 'fecha_limite', b.fecha_limite, 'motivo', b.motivo,
      'horas_restantes', round((extract(epoch from (b.fecha_limite - now())) / 3600)::numeric, 1),
      'estado', case when now() > b.fecha_limite then 'vencida' when b.fecha_limite - now() < interval '12 hours' then 'urgente' else 'en_plazo' end
    ) order by b.fecha_limite), '[]'::jsonb)
  into v from base b where not coalesce(b.anulada, false);
  return v;
end $function$;

revoke execute on function public.fn_fe_contingencia_sistema_volvio(text, uuid, timestamptz) from public, anon;
grant execute on function public.fn_fe_contingencia_sistema_volvio(text, uuid, timestamptz) to authenticated, service_role;
