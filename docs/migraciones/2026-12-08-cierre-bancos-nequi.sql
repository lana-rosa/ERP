-- 8-dic-2026 · Cierre de caja: «Recibido por bancos (Nequi)» ahora incluye tarjeta, Daviplata y Wompi (todo entra a la cuenta Nequi, decisión de Sara).
-- Reemplaza fn_cierre_caja_informe (misma firma). El campo `bancos.otros_medios` pasa a ser solo los CRÉDITOS (por cobrar) y se agrega `bancos.desglose`.
-- (La contabilidad ya estaba bien: medios_pago_cuenta lleva todos los medios a Nequi 111010.)

create or replace function public.fn_cierre_caja_informe(p_turno_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_rol text; v_turno record; v_efe jsonb; v_ventas jsonb; v_medios jsonb; v_cajera text;
  v_efectivo_lista numeric; v_nequi numeric; v_otros jsonb; v_desglose jsonb; v_sin_factura int;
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
  -- BANCOS (NEQUI) = todo lo que entra a la cuenta Nequi: Nequi/Bre-B, transferencias, tarjetas, Daviplata y Wompi (decisión de Sara, 8-dic).
  -- Los créditos (CrediLondon / crédito directo) no son dinero recibido: van aparte, como cuentas por cobrar.
  select coalesce(sum((e->>'monto')::numeric) filter (where e->>'metodo' = 'efectivo'), 0),
         coalesce(sum((e->>'monto')::numeric) filter (where e->>'metodo' not in ('efectivo', 'credito_financiera', 'credito_directo')), 0)
    into v_efectivo_lista, v_nequi
    from jsonb_array_elements(v_ventas) x, jsonb_array_elements(x->'medios') e;
  select coalesce(jsonb_agg(jsonb_build_object('metodo', z.metodo, 'total', z.total) order by z.total desc), '[]'::jsonb) into v_desglose
    from (select e->>'metodo' as metodo, sum((e->>'monto')::numeric) as total
          from jsonb_array_elements(v_ventas) x, jsonb_array_elements(x->'medios') e
          where e->>'metodo' not in ('efectivo', 'credito_financiera', 'credito_directo') group by 1) z;
  select coalesce(jsonb_agg(jsonb_build_object('metodo', z.metodo, 'total', z.total) order by z.total desc), '[]'::jsonb) into v_otros
    from (select e->>'metodo' as metodo, sum((e->>'monto')::numeric) as total
          from jsonb_array_elements(v_ventas) x, jsonb_array_elements(x->'medios') e
          where e->>'metodo' in ('credito_financiera', 'credito_directo') group by 1) z;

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
    'bancos', jsonb_build_object('nequi_total', v_nequi, 'desglose', v_desglose, 'otros_medios', v_otros));
end $function$;
