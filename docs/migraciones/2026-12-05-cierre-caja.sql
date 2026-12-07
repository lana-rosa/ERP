-- 5/7-dic-2026 · Cierre de caja: informe del día, entrega del efectivo y APROBACIÓN en el sistema.
-- ADITIVA: 1 tabla nueva (`cierres_caja`) + 5 funciones. No toca `turnos_caja` ni el Worker (que sigue abriendo/cerrando el turno).
-- Flujo (decisión de Sara, 7-dic): la CAJERA cuenta, deja la base y ENVÍA el cierre (queda firmado en el sistema con su nombre y hora);
-- el Worker cierra el turno. A Sara o Jennifer les llega el informe: cuentan el efectivo entregado y APRUEBAN el cuadre desde el sistema
-- (queda quién aprobó, cuánto recibió y a qué hora). Sin códigos de autorización y sin firmas en papel.

create table if not exists public.cierres_caja (
    turno_id uuid primary key references public.turnos_caja(id) on delete cascade,
    cajera_user_id uuid,
    cajera_nombre text not null,
    base_apertura numeric(14,2) not null default 0,
    efectivo_esperado numeric(14,2) not null,
    efectivo_contado numeric(14,2) not null,
    diferencia numeric(14,2) not null,
    base_dejada numeric(14,2) not null,
    efectivo_entregado numeric(14,2) not null,
    diferencia_entrega numeric(14,2) not null,
    total_bancos_nequi numeric(14,2) not null default 0,
    informe jsonb not null,                        -- copia del informe al momento del cierre (ventas, medios, facturas)
    observacion text,
    enviado_en timestamptz not null default now(), -- firma de la cajera en el sistema
    estado text not null default 'pendiente' check (estado in ('pendiente', 'aprobado', 'aprobado_con_diferencia')),
    aprobado_por_user uuid,
    aprobado_por_nombre text,
    aprobado_en timestamptz,
    efectivo_recibido numeric(14,2),
    diferencia_recibido numeric(14,2),
    observacion_aprobacion text,
    aprobado_por_la_misma_persona boolean not null default false,
    registrado_por uuid,
    created_at timestamptz not null default now(),
    check (efectivo_contado >= 0 and base_dejada >= 0 and efectivo_entregado >= 0)
);
alter table public.cierres_caja enable row level security;
create policy "Administradora y contador ven cierres de caja" on public.cierres_caja for select
    using (public.fn_rol_actual() = any (array['administrador'::rol_usuario, 'contador'::rol_usuario]));
create policy "La cajera ve el cierre de su turno" on public.cierres_caja for select
    using (cajera_user_id = auth.uid());
-- Sin políticas de escritura: se guarda solo con las funciones de abajo.

-- Informe del turno: ventas del día con su medio de pago y su factura, totales por medio y efectivo que debe haber.
create or replace function public.fn_cierre_caja_informe(p_turno_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_rol text; v_turno record; v_efe jsonb; v_ventas jsonb; v_medios jsonb; v_cajera text;
  v_efectivo_lista numeric; v_nequi numeric; v_otros jsonb; v_sin_factura int;
begin
  v_rol := coalesce(public.fn_rol_actual()::text, '');
  if auth.uid() is not null and v_rol not in ('administrador', 'cajero', 'contador') then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  select * into v_turno from public.turnos_caja where id = p_turno_id;
  if v_turno.id is null then raise exception 'Turno no encontrado'; end if;
  if auth.uid() is not null and v_rol = 'cajero' and v_turno.cajero_user_id is distinct from auth.uid() then
    raise exception 'Solo puedes ver el cierre de tu propio turno.' using errcode = '42501';
  end if;
  v_efe := public.fn_efectivo_turno(p_turno_id, null);
  v_cajera := coalesce((select ur.nombre_completo from public.usuarios_roles ur where ur.user_id = v_turno.cajero_user_id limit 1), 'Cajera');

  with v as (
    select vp.fecha as cuando, 'Venta tienda'::text as tipo, vp.consecutivo as numero, coalesce(t.nombre_completo, 'Consumidor final') as cliente, vp.total,
      (select coalesce(jsonb_agg(jsonb_build_object('metodo', p.metodo_pago, 'monto', p.monto) order by p.monto desc), '[]'::jsonb) from public.ventas_pos_pagos p where p.venta_id = vp.id) as medios,
      'venta_pos'::text as origen, vp.id as origen_id
    from public.ventas_pos vp left join public.terceros t on t.id = vp.tercero_id
    where vp.turno_id = p_turno_id and vp.estado <> 'anulada'
    union all
    select pcp.created_at, 'Pago de pedido (' || pcp.tipo_pago || ')', pc.consecutivo, coalesce(t.nombre_completo, 'Cliente'), pcp.monto,
      jsonb_build_array(jsonb_build_object('metodo', pcp.metodo_pago, 'monto', pcp.monto)), 'pedido_canal', pc.id
    from public.pedidos_canal_pagos pcp join public.pedidos_canal_venta pc on pc.id = pcp.pedido_id left join public.terceros t on t.id = pc.tercero_id
    where pcp.turno_id = p_turno_id
    union all
    select va.created_at, 'Academia', 'ACAD-' || left(va.id::text, 6), coalesce(va.cliente_nombre, 'Cliente'), va.monto,
      (select coalesce(jsonb_agg(jsonb_build_object('metodo', ap.metodo_pago, 'monto', ap.monto)), '[]'::jsonb) from public.ventas_academia_pagos ap where ap.venta_id = va.id),
      'venta_academia', va.id
    from public.ventas_academia va where va.turno_id = p_turno_id
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'hora', v.cuando, 'tipo', v.tipo, 'numero', v.numero, 'cliente', v.cliente, 'total', v.total, 'medios', v.medios,
      'origen', v.origen, 'origen_id', v.origen_id,
      'factura', (select d.prefijo || d.numero from public.documentos_electronicos d
                  where d.origen = v.origen and d.origen_id = v.origen_id and d.tipo = 'factura' and d.estado = 'emitida' limit 1)
    ) order by v.cuando), '[]'::jsonb) into v_ventas from v;

  select count(*) into v_sin_factura from jsonb_array_elements(v_ventas) x where x->>'factura' is null;

  select coalesce(jsonb_agg(jsonb_build_object('metodo', m.metodo, 'total', m.total) order by m.total desc), '[]'::jsonb) into v_medios
    from (select e->>'metodo' as metodo, sum((e->>'monto')::numeric) as total
          from jsonb_array_elements(v_ventas) x, jsonb_array_elements(x->'medios') e group by 1) m;
  select coalesce(sum((e->>'monto')::numeric) filter (where e->>'metodo' = 'efectivo'), 0),
         coalesce(sum((e->>'monto')::numeric) filter (where e->>'metodo' in ('nequi', 'transferencia')), 0)
    into v_efectivo_lista, v_nequi
    from jsonb_array_elements(v_ventas) x, jsonb_array_elements(x->'medios') e;
  select coalesce(jsonb_agg(jsonb_build_object('metodo', z.metodo, 'total', z.total) order by z.total desc), '[]'::jsonb) into v_otros
    from (select e->>'metodo' as metodo, sum((e->>'monto')::numeric) as total
          from jsonb_array_elements(v_ventas) x, jsonb_array_elements(x->'medios') e
          where e->>'metodo' not in ('efectivo', 'nequi', 'transferencia') group by 1) z;

  return jsonb_build_object(
    'turno', jsonb_build_object('id', v_turno.id, 'estado', v_turno.estado, 'fecha_apertura', v_turno.fecha_apertura, 'fecha_cierre', v_turno.fecha_cierre, 'cajera', v_cajera, 'cajera_user_id', v_turno.cajero_user_id),
    'ventas', v_ventas,
    'ventas_sin_factura', v_sin_factura,
    'por_medio', v_medios,
    'efectivo', jsonb_build_object(
      'base', v_turno.monto_apertura,
      'recibido_ventas', v_efectivo_lista,
      'devoluciones', coalesce((v_efe->>'devoluciones_efectivo')::numeric, 0),
      'pagos_proveedores', coalesce((v_efe->>'pagos_proveedores_efectivo')::numeric, 0),
      'consignaciones', coalesce((v_efe->>'consignaciones_efectivo')::numeric, 0),
      'debe_tener', coalesce((v_efe->>'total_efectivo_esperado')::numeric, 0)),
    'bancos', jsonb_build_object('nequi_total', v_nequi, 'otros_medios', v_otros));
end $function$;

-- LA CAJERA ENVÍA el cierre (firma en el sistema). Se guarda ANTES de que el Worker cierre el turno; repetible mientras el turno siga abierto.
create or replace function public.fn_cierre_caja_enviar(
    p_turno_id uuid, p_efectivo_contado numeric, p_base_dejada numeric, p_efectivo_entregado numeric, p_observacion text)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_rol text; v_turno record; v_inf jsonb; v_esperado numeric; v_dif numeric; v_dif_ent numeric; v_obs text;
begin
  v_rol := coalesce(public.fn_rol_actual()::text, '');
  if auth.uid() is not null and v_rol not in ('administrador', 'cajero') then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  select * into v_turno from public.turnos_caja where id = p_turno_id;
  if v_turno.id is null then raise exception 'Turno no encontrado'; end if;
  if v_turno.estado <> 'abierto' then raise exception 'Este turno ya está cerrado.'; end if;
  if auth.uid() is not null and v_rol = 'cajero' and v_turno.cajero_user_id is distinct from auth.uid() then
    raise exception 'Solo puedes cerrar tu propio turno.' using errcode = '42501';
  end if;
  if p_efectivo_contado is null or p_efectivo_contado < 0 or p_base_dejada is null or p_base_dejada < 0 or p_efectivo_entregado is null or p_efectivo_entregado < 0 then
    raise exception 'Los valores del cierre no pueden ser negativos ni quedar vacíos.';
  end if;

  if exists (select 1 from public.cierres_caja where turno_id = p_turno_id and estado <> 'pendiente') then
    raise exception 'Este cierre ya fue aprobado.';
  end if;
  v_inf := public.fn_cierre_caja_informe(p_turno_id);
  v_esperado := (v_inf->'efectivo'->>'debe_tener')::numeric;
  v_dif := p_efectivo_contado - v_esperado;                                    -- sobra (+) / falta (−) contra lo que dice el ERP
  v_dif_ent := p_efectivo_contado - (p_efectivo_entregado + p_base_dejada);     -- lo contado vs. lo entregado + la base que queda
  v_obs := nullif(trim(p_observacion), '');
  if (v_dif <> 0 or v_dif_ent <> 0) and v_obs is null then
    raise exception 'Hay una diferencia: escribe la observación de por qué.';
  end if;

  insert into public.cierres_caja (turno_id, cajera_user_id, cajera_nombre, base_apertura, efectivo_esperado, efectivo_contado, diferencia,
      base_dejada, efectivo_entregado, diferencia_entrega, total_bancos_nequi, informe, observacion, enviado_en, estado, registrado_por)
  values (p_turno_id, v_turno.cajero_user_id, v_inf->'turno'->>'cajera', coalesce(v_turno.monto_apertura, 0), v_esperado, p_efectivo_contado, v_dif,
      p_base_dejada, p_efectivo_entregado, v_dif_ent, coalesce((v_inf->'bancos'->>'nequi_total')::numeric, 0), v_inf, v_obs, now(), 'pendiente', auth.uid())
  on conflict (turno_id) do update set
      efectivo_esperado = excluded.efectivo_esperado, efectivo_contado = excluded.efectivo_contado, diferencia = excluded.diferencia,
      base_dejada = excluded.base_dejada, efectivo_entregado = excluded.efectivo_entregado, diferencia_entrega = excluded.diferencia_entrega,
      total_bancos_nequi = excluded.total_bancos_nequi, informe = excluded.informe, observacion = excluded.observacion,
      enviado_en = excluded.enviado_en, registrado_por = excluded.registrado_por
    where public.cierres_caja.estado = 'pendiente';

  return jsonb_build_object('efectivo_esperado', v_esperado, 'diferencia', v_dif, 'diferencia_entrega', v_dif_ent, 'cajera', v_inf->'turno'->>'cajera');
end $function$;

-- LA ADMINISTRADORA APRUEBA el cuadre: cuenta el efectivo que le entregaron y lo registra (con observación si no coincide).
create or replace function public.fn_cierre_caja_aprobar(p_turno_id uuid, p_efectivo_recibido numeric, p_observacion text)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare r record; v_dif numeric; v_obs text; v_nombre text;
begin
  if auth.uid() is not null and coalesce(public.fn_rol_actual()::text, '') <> 'administrador' then
    raise exception 'Solo la administradora puede aprobar el cierre de caja.' using errcode = '42501';
  end if;
  select * into r from public.cierres_caja where turno_id = p_turno_id for update;
  if r.turno_id is null then raise exception 'No hay un cierre enviado para ese turno.'; end if;
  if r.estado <> 'pendiente' then raise exception 'Este cierre ya fue aprobado.'; end if;
  if p_efectivo_recibido is null or p_efectivo_recibido < 0 then raise exception 'Escribe el efectivo que recibiste y contaste.'; end if;
  v_dif := p_efectivo_recibido - r.efectivo_entregado;
  v_obs := nullif(trim(p_observacion), '');
  if v_dif <> 0 and v_obs is null then raise exception 'Lo que contaste no coincide con lo entregado: escribe la observación de por qué.'; end if;
  v_nombre := coalesce((select ur.nombre_completo from public.usuarios_roles ur where ur.user_id = auth.uid() limit 1), 'Administradora');
  update public.cierres_caja set
      estado = case when v_dif = 0 then 'aprobado' else 'aprobado_con_diferencia' end,
      aprobado_por_user = auth.uid(), aprobado_por_nombre = v_nombre, aprobado_en = now(),
      efectivo_recibido = p_efectivo_recibido, diferencia_recibido = v_dif, observacion_aprobacion = v_obs,
      aprobado_por_la_misma_persona = (r.cajera_user_id is not distinct from auth.uid())
    where turno_id = p_turno_id;
  return jsonb_build_object('estado', case when v_dif = 0 then 'aprobado' else 'aprobado_con_diferencia' end, 'diferencia_recibido', v_dif, 'aprobado_por', v_nombre);
end $function$;

-- Un cierre ya guardado (para ver / reimprimir el informe).
create or replace function public.fn_cierre_caja_obtener(p_turno_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare v_rol text; r record;
begin
  v_rol := coalesce(public.fn_rol_actual()::text, '');
  select * into r from public.cierres_caja where turno_id = p_turno_id;
  if r.turno_id is null then return null; end if;
  if auth.uid() is not null and not (v_rol in ('administrador', 'contador') or r.cajera_user_id = auth.uid()) then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  return to_jsonb(r);
end $function$;

-- Historial de cierres (administradora y contador); los PENDIENTES de aprobar salen primero.
create or replace function public.fn_cierre_caja_historial(p_desde date default null, p_hasta date default null)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
begin
  if auth.uid() is not null and coalesce(public.fn_rol_actual()::text, '') not in ('administrador', 'contador') then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
        'turno_id', c.turno_id, 'fecha', t.fecha_apertura, 'cajera', c.cajera_nombre, 'base', c.base_apertura, 'efectivo_esperado', c.efectivo_esperado,
        'efectivo_contado', c.efectivo_contado, 'diferencia', c.diferencia, 'entregado', c.efectivo_entregado, 'base_dejada', c.base_dejada,
        'diferencia_entrega', c.diferencia_entrega, 'bancos_nequi', c.total_bancos_nequi, 'enviado_en', c.enviado_en, 'observacion', c.observacion,
        'estado', c.estado, 'aprobado_por', c.aprobado_por_nombre, 'aprobado_en', c.aprobado_en, 'efectivo_recibido', c.efectivo_recibido,
        'diferencia_recibido', c.diferencia_recibido, 'ventas_sin_factura', (c.informe->>'ventas_sin_factura')::int)
      order by (c.estado = 'pendiente') desc, t.fecha_apertura desc)
    from public.cierres_caja c join public.turnos_caja t on t.id = c.turno_id
    where (p_desde is null or t.fecha_apertura::date >= p_desde) and (p_hasta is null or t.fecha_apertura::date <= p_hasta)), '[]'::jsonb);
end $function$;

-- Cuántos cierres esperan aprobación (para el aviso a la administradora).
create or replace function public.fn_cierre_caja_pendientes_cuenta()
returns integer
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
begin
  if auth.uid() is not null and coalesce(public.fn_rol_actual()::text, '') <> 'administrador' then return 0; end if;
  return (select count(*)::int from public.cierres_caja where estado = 'pendiente');
end $function$;

revoke execute on function public.fn_cierre_caja_informe(uuid) from public, anon;
revoke execute on function public.fn_cierre_caja_enviar(uuid, numeric, numeric, numeric, text) from public, anon;
revoke execute on function public.fn_cierre_caja_aprobar(uuid, numeric, text) from public, anon;
revoke execute on function public.fn_cierre_caja_obtener(uuid) from public, anon;
revoke execute on function public.fn_cierre_caja_historial(date, date) from public, anon;
revoke execute on function public.fn_cierre_caja_pendientes_cuenta() from public, anon;
grant execute on function public.fn_cierre_caja_informe(uuid) to authenticated, service_role;
grant execute on function public.fn_cierre_caja_enviar(uuid, numeric, numeric, numeric, text) to authenticated, service_role;
grant execute on function public.fn_cierre_caja_aprobar(uuid, numeric, text) to authenticated, service_role;
grant execute on function public.fn_cierre_caja_obtener(uuid) to authenticated, service_role;
grant execute on function public.fn_cierre_caja_historial(date, date) to authenticated, service_role;
grant execute on function public.fn_cierre_caja_pendientes_cuenta() to authenticated, service_role;
