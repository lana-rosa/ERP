-- 1-dic-2026 · Facturación: control del plazo de 48 horas de las ventas en CONTINGENCIA.
-- Una venta queda "en contingencia" cuando no se pudo facturar en el momento (se cayó el internet o
-- el portal de la DIAN). Aquí se guarda cuándo se vendió y se calcula la hora límite para emitir su factura.
-- PLAZO CONSERVADOR: vendida_en + plazo_horas (48). La norma habla de 48 h "desde que se supere la falla",
-- que puede ser posterior a la venta; contar desde la venta nunca vence DESPUÉS del plazo legal.
-- (Pendiente de confirmar con el contador — ver docs/temas/protocolo-sin-internet.md §4.)
-- La factura emitida se registra en documentos_electronicos: al registrarla, la venta sale sola de la lista.

create table if not exists public.fe_contingencia (
    id uuid primary key default gen_random_uuid(),
    origen text not null check (origen in ('venta_pos', 'pedido_canal', 'venta_academia')),
    origen_id uuid not null,
    vendida_en timestamptz not null,
    plazo_horas integer not null default 48 check (plazo_horas > 0),
    motivo text,
    marcada_por uuid,
    created_at timestamptz not null default now(),
    unique (origen, origen_id)
);
alter table public.fe_contingencia enable row level security;
-- Sin políticas: nadie la toca directo; todo pasa por las funciones de abajo (security definer).

create or replace function public.fn_fe_marcar_contingencia(p_origen text, p_origen_id uuid, p_vendida_en timestamptz default null, p_motivo text default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare v_cuando timestamptz;
begin
  perform public.fn_fe_exigir_rol();
  if p_origen not in ('venta_pos', 'pedido_canal', 'venta_academia') then
    raise exception 'Origen no válido: %', p_origen;
  end if;
  -- Hora de la venta: la que llega (ventas hechas sin conexión) o, si no llega, la de la venta en el sistema.
  v_cuando := p_vendida_en;
  if v_cuando is null then
    if p_origen = 'venta_pos' then select fecha into v_cuando from public.ventas_pos where id = p_origen_id;
    elsif p_origen = 'pedido_canal' then select coalesce(fecha_pago_saldo, updated_at) into v_cuando from public.pedidos_canal_venta where id = p_origen_id;
    else select fecha::timestamptz into v_cuando from public.ventas_academia where id = p_origen_id;
    end if;
  end if;
  if v_cuando is null then raise exception 'No encontré esa venta.'; end if;
  -- Relojes mal puestos: no puede ser futura ni de hace más de 30 días.
  v_cuando := least(now(), greatest(v_cuando, now() - interval '30 days'));
  insert into public.fe_contingencia (origen, origen_id, vendida_en, motivo, marcada_por)
  values (p_origen, p_origen_id, v_cuando, nullif(trim(p_motivo), ''), auth.uid())
  on conflict (origen, origen_id) do update set motivo = coalesce(excluded.motivo, public.fe_contingencia.motivo);
end $function$;

-- Para la sincronización de ventas hechas sin internet (la cajera marca por consecutivo).
create or replace function public.fn_fe_marcar_contingencia_consecutivo(p_consecutivo text, p_vendida_en timestamptz default null, p_motivo text default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare v_id uuid;
begin
  if auth.uid() is not null and coalesce(public.fn_rol_actual()::text, '') <> all (array['administrador','cajero']) then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  select id into v_id from public.ventas_pos where consecutivo = p_consecutivo limit 1;
  if v_id is null then raise exception 'No encontré la venta %.', p_consecutivo; end if;
  perform public.fn_fe_marcar_contingencia('venta_pos', v_id, p_vendida_en, p_motivo);
end $function$;

-- Corregir un error: solo la administradora quita la marca.
create or replace function public.fn_fe_quitar_contingencia(p_origen text, p_origen_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  if auth.uid() is not null and coalesce(public.fn_rol_actual()::text, '') <> 'administrador' then
    raise exception 'Solo la administradora puede quitar la marca de contingencia.' using errcode = '42501';
  end if;
  delete from public.fe_contingencia where origen = p_origen and origen_id = p_origen_id;
end $function$;

-- Lista de ventas en contingencia SIN factura emitida, de la más urgente a la menos urgente.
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
    select c.*, c.vendida_en + make_interval(hours => c.plazo_horas) as fecha_limite,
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
      'vendida_en', b.vendida_en, 'fecha_limite', b.fecha_limite, 'motivo', b.motivo,
      'horas_restantes', round((extract(epoch from (b.fecha_limite - now())) / 3600)::numeric, 1),
      'estado', case when now() > b.fecha_limite then 'vencida' when b.fecha_limite - now() < interval '12 hours' then 'urgente' else 'en_plazo' end
    ) order by b.fecha_limite), '[]'::jsonb)
  into v from base b where not coalesce(b.anulada, false);
  return v;
end $function$;

revoke execute on function public.fn_fe_marcar_contingencia(text, uuid, timestamptz, text) from public, anon;
revoke execute on function public.fn_fe_marcar_contingencia_consecutivo(text, timestamptz, text) from public, anon;
revoke execute on function public.fn_fe_quitar_contingencia(text, uuid) from public, anon;
revoke execute on function public.fn_fe_contingencia_pendientes() from public, anon;
grant execute on function public.fn_fe_marcar_contingencia(text, uuid, timestamptz, text) to authenticated, service_role;
grant execute on function public.fn_fe_marcar_contingencia_consecutivo(text, timestamptz, text) to authenticated, service_role;
grant execute on function public.fn_fe_quitar_contingencia(text, uuid) to authenticated, service_role;
grant execute on function public.fn_fe_contingencia_pendientes() to authenticated, service_role;
