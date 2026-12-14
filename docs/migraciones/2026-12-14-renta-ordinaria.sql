-- Renta ordinaria de persona natural (Jennifer, 8-dic-2026; sí con foto 14-dic-2026)
-- 1) UVT y tabla del art. 241 E.T. por año (vigencia).
-- 2) Previsión: renta proyectada del año con la tabla − retenciones a favor (1355); se aparta 1/12 por mes.
-- 3) Avisos de topes (ingresos y patrimonio) para saber si debe declarar renta y exógena.
-- 4) Obligaciones: quitar las del SIMPLE y la retención; renta, anticipo y exógena condicionadas; ICA anual; aviso anual de topes.
-- La provisión sigue APAGADA (provision_desde vacío) hasta la apertura del 26-dic.

create table if not exists public.parametros_renta_anual (
    anio int primary key,
    valor_uvt numeric not null check (valor_uvt > 0),
    renta_tabla_uvt jsonb not null,
    fuente text,
    updated_at timestamptz not null default now()
);
alter table public.parametros_renta_anual enable row level security;
drop policy if exists parametros_renta_anual_leer on public.parametros_renta_anual;
create policy parametros_renta_anual_leer on public.parametros_renta_anual for select to authenticated
    using (coalesce(public.fn_rol_actual()::text, '') in ('administrador', 'contador'));
revoke all on public.parametros_renta_anual from anon;
grant select on public.parametros_renta_anual to authenticated;

insert into public.parametros_renta_anual (anio, valor_uvt, renta_tabla_uvt, fuente) values
 (2026, 52374, '[[0,1090,0,0],[1090,1700,19,0],[1700,4100,28,116],[4100,8670,33,788],[8670,18970,35,2296],[18970,31000,37,5901],[31000,null,39,10352]]',
  'UVT: Res. DIAN 000238 del 15-dic-2025. Tabla: art. 241 E.T. (persona natural residente).')
on conflict (anio) do nothing;

create or replace function public.fn_prevision_impuestos_a(p_anio int, p_hasta_in date)
returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  c record; v_uvt numeric; v_tabla jsonb; v_hasta date; v_primer date; v_dias int; v_factor numeric;
  v_ing numeric := 0; v_costos numeric := 0; v_util numeric; v_ing_proy numeric; v_util_proy numeric;
  v_lineas jsonb := '[]'::jsonb; v_ica numeric := 0; v_ica_proy numeric; v_ica_min numeric;
  v_tarifa_simple numeric; v_simple_proy numeric; v_simple_hoy numeric; v_ing_perc numeric;
  v_renta_proy numeric; v_renta_hoy numeric; v_base_uvt numeric; r jsonb; rec record; v_grupo text; v_tx numeric;
  v_ret numeric; v_renta_neta numeric; v_patrimonio numeric;
begin
  perform public.fn_exigir_rol_contable();
  select * into c from public.prevision_impuestos_config where id = 1;
  select valor_uvt, renta_tabla_uvt into v_uvt, v_tabla from public.parametros_renta_anual where anio = p_anio;
  if v_uvt is null then select valor_uvt into v_uvt from public.parametros_nomina where anio = p_anio; end if;
  v_tabla := coalesce(v_tabla, c.renta_tabla_uvt);
  v_hasta := least(coalesce(p_hasta_in, current_date), make_date(p_anio, 12, 31));

  for rec in
    select cc.codigo, cc.nombre, coalesce(sum(ap.credito - ap.debito), 0) ing
    from public.apuntes_contables ap
    join public.asientos_diarios a on a.id = ap.asiento_id
    join public.plan_cuentas_puc p on p.id = ap.cuenta_puc_id
    left join public.centros_costo cc on cc.id = ap.centro_costo_id
    where a.fecha between make_date(p_anio, 1, 1) and v_hasta and left(p.codigo, 2) in ('41', '42')
      and coalesce(a.referencia_externa, '') not like 'cierre_contable:%'
    group by cc.codigo, cc.nombre
  loop
    v_grupo := coalesce(c.grupos_centros ->> rec.codigo, 'comercial');
    v_tx := case when v_grupo = 'industrial' then c.ica_tarifa_industrial_x_mil else c.ica_tarifa_comercial_servicios_x_mil end;
    v_ing := v_ing + rec.ing;
    v_ica := v_ica + greatest(rec.ing, 0) * v_tx / 1000;
    v_lineas := v_lineas || jsonb_build_object('codigo', rec.codigo, 'nombre', coalesce(rec.nombre, 'Sin línea'), 'grupo', v_grupo, 'ingresos', rec.ing, 'tarifa_x_mil', v_tx, 'ica', round(greatest(rec.ing, 0) * v_tx / 1000));
  end loop;

  select coalesce(sum(ap.debito - ap.credito), 0) into v_costos
  from public.apuntes_contables ap join public.asientos_diarios a on a.id = ap.asiento_id join public.plan_cuentas_puc p on p.id = ap.cuenta_puc_id
  where a.fecha between make_date(p_anio, 1, 1) and v_hasta and left(p.codigo, 1) in ('5', '6', '7') and p.codigo not like '5405%'
    and coalesce(a.referencia_externa, '') not like 'cierre_contable:%';
  v_util := v_ing - v_costos;

  select min(a.fecha) into v_primer from public.apuntes_contables ap join public.asientos_diarios a on a.id = ap.asiento_id join public.plan_cuentas_puc p on p.id = ap.cuenta_puc_id
  where left(p.codigo, 2) in ('41', '42') and a.fecha between make_date(p_anio, 1, 1) and v_hasta and coalesce(a.referencia_externa, '') not like 'cierre_contable:%';
  v_dias := case when v_primer is null then 0 else (v_hasta - v_primer) + 1 end;
  v_factor := case when v_dias >= 30 then 365.0 / v_dias else null end;
  v_ing_proy := case when v_factor is null then null else v_ing * v_factor end;
  v_util_proy := case when v_factor is null then null else v_util * v_factor end;
  v_ing_perc := public.fn_simple_ingresos_percibidos(make_date(p_anio, 1, 1), v_hasta);

  v_ica_min := coalesce(v_uvt, 0) * c.ica_minimo_uvt;
  v_ica_proy := case when v_factor is null then null else greatest(v_ica * v_factor, v_ica_min) end;

  if v_uvt is not null and v_ing_proy is not null then
    select tarifa_pct into v_tarifa_simple from public.simple_tarifas
    where anio = p_anio and (greatest(v_ing_proy, 0) / v_uvt) >= desde_uvt and (hasta_uvt is null or (greatest(v_ing_proy, 0) / v_uvt) < hasta_uvt)
    order by desde_uvt desc limit 1;
  end if;
  v_simple_proy := case when v_tarifa_simple is null then null else round(greatest(v_ing_proy, 0) * v_tarifa_simple / 100) end;
  v_simple_hoy := case when v_tarifa_simple is null then null else round(greatest(v_ing_perc, 0) * v_tarifa_simple / 100) end;

  -- Renta ordinaria (art. 241 E.T., tabla del año): renta líquida proyectada del año
  if v_uvt is not null and v_util_proy is not null then
    v_base_uvt := greatest(v_util_proy, 0) / v_uvt; v_renta_proy := 0;
    for r in select * from jsonb_array_elements(v_tabla) loop
      if v_base_uvt >= (r ->> 0)::numeric and (r ->> 1 is null or v_base_uvt < (r ->> 1)::numeric) then
        v_renta_proy := round(((v_base_uvt - (r ->> 0)::numeric) * (r ->> 2)::numeric / 100 + (r ->> 3)::numeric) * v_uvt);
      end if;
    end loop;
    v_renta_hoy := case when v_util_proy > 0 then round(v_renta_proy * greatest(v_util, 0) / v_util_proy) else 0 end;
  end if;

  -- Retenciones a favor del año (1355) y renta neta a apartar
  select coalesce(sum(ap.debito - ap.credito), 0) into v_ret
  from public.apuntes_contables ap join public.asientos_diarios a on a.id = ap.asiento_id join public.plan_cuentas_puc p on p.id = ap.cuenta_puc_id
  where p.codigo like '1355%' and a.fecha between make_date(p_anio, 1, 1) and v_hasta and coalesce(a.referencia_externa, '') not like 'cierre_contable:%';
  v_renta_neta := case when v_renta_proy is null then null else greatest(v_renta_proy - v_ret, 0) end;

  select coalesce(sum(ap.debito - ap.credito), 0) into v_patrimonio from public.apuntes_contables ap join public.asientos_diarios a on a.id = ap.asiento_id join public.plan_cuentas_puc p on p.id = ap.cuenta_puc_id
  where left(p.codigo, 1) = '1' and a.fecha <= v_hasta and coalesce(a.referencia_externa, '') not like 'cierre_contable:%';

  return jsonb_build_object('anio', p_anio, 'patrimonio_bruto', v_patrimonio, 'hasta', v_hasta, 'dias_con_ventas', v_dias, 'valor_uvt', v_uvt,
    'ingresos', v_ing, 'ingresos_percibidos', v_ing_perc, 'costos_gastos', v_costos, 'utilidad', v_util,
    'ingresos_proyectados', round(v_ing_proy), 'utilidad_proyectada', round(v_util_proy),
    'municipio', c.municipio, 'ica_acuerdo', c.ica_acuerdo, 'ica_tarifas', jsonb_build_object('industrial', c.ica_tarifa_industrial_x_mil, 'comercial_servicios', c.ica_tarifa_comercial_servicios_x_mil),
    'ica_lineas', v_lineas, 'ica_hoy', round(v_ica), 'ica_minimo', round(v_ica_min), 'ica_proyectado', round(v_ica_proy),
    'simple_tarifa_pct', v_tarifa_simple, 'simple_hoy', v_simple_hoy, 'simple_proyectado', v_simple_proy,
    'renta_hoy', v_renta_hoy, 'renta_proyectada', v_renta_proy,
    'retenciones_1355', v_ret, 'renta_neta_proyectada', v_renta_neta,
    'renta_mensual', case when v_renta_neta is null then null else round(v_renta_neta / 12) end,
    'tope_ingresos', case when v_uvt is null then null else round(c.tope_ingresos_uvt * v_uvt) end,
    'tope_patrimonio', case when v_uvt is null then null else round(c.tope_patrimonio_uvt * v_uvt) end,
    'supera_tope_ingresos', case when v_uvt is null or v_ing_proy is null then null else v_ing_proy >= c.tope_ingresos_uvt * v_uvt end,
    'supera_tope_patrimonio', case when v_uvt is null then null else v_patrimonio >= c.tope_patrimonio_uvt * v_uvt end,
    'ordinario_proyectado', case when v_renta_neta is null or v_ica_proy is null then null else v_renta_neta + v_ica_proy end,
    'ordinario_hoy', case when v_renta_hoy is null then null else v_renta_hoy + round(v_ica) end);
end $fn$;
revoke all on function public.fn_prevision_impuestos_a(int, date) from public, anon;
grant execute on function public.fn_prevision_impuestos_a(int, date) to authenticated;

-- Provisión: renta neta del año (tabla − 1355) repartida en 12 meses + ICA causado (o su mínimo proporcional)
create or replace function public.fn_prevision_provisionar(p_anio int, p_mes int, p_simular boolean default false)
returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  c record; d jsonb; v_fin date; v_obj numeric; v_antes numeric; v_monto numeric; v_asiento uuid; v_cc uuid;
  v_ord numeric; v_simple numeric; v_esc text; v_renta_mes numeric; v_ica_acum numeric;
begin
  perform public.fn_exigir_rol_contable();
  if p_mes < 1 or p_mes > 12 then raise exception 'Mes no válido.'; end if;
  v_fin := (make_date(p_anio, p_mes, 1) + interval '1 month' - interval '1 day')::date;
  if v_fin > (date_trunc('month', current_date) + interval '1 month' - interval '1 day')::date then raise exception 'No se puede provisionar un mes futuro.'; end if;
  select * into c from public.prevision_impuestos_config where id = 1;
  if c.provision_desde is null then raise exception 'La provisión de impuestos empieza cuando se inaugure el almacén: registra la fecha de inauguración en los parámetros de la Previsión de impuestos.'; end if;
  if v_fin < c.provision_desde then raise exception 'La provisión empieza desde la inauguración del almacén (%): este mes es anterior.', to_char(c.provision_desde, 'DD/MM/YYYY'); end if;
  v_esc := c.escenario_provision;
  d := public.fn_prevision_impuestos_a(p_anio, v_fin);
  if d ->> 'renta_neta_proyectada' is null and d ->> 'simple_hoy' is null then
    raise exception 'Todavía no hay base para estimar (se necesitan al menos 30 días con ventas y la UVT del año).';
  end if;
  v_simple := (d ->> 'simple_hoy')::numeric;
  v_renta_mes := case when d ->> 'renta_neta_proyectada' is null then null else (d ->> 'renta_neta_proyectada')::numeric * p_mes / 12.0 end;
  v_ica_acum := greatest((d ->> 'ica_hoy')::numeric, (d ->> 'ica_minimo')::numeric * p_mes / 12.0);
  v_ord := case when v_renta_mes is null then null else v_renta_mes + v_ica_acum end;
  v_obj := case v_esc when 'simple' then v_simple when 'ordinario' then v_ord else greatest(coalesce(v_simple, 0), coalesce(v_ord, 0)) end;
  if v_obj is null then raise exception 'El escenario "%" no se puede calcular todavía (falta la UVT del año).', v_esc; end if;
  v_obj := round(v_obj);
  select coalesce(sum(p.monto), 0) into v_antes from public.prevision_impuestos_asientos p join public.asientos_diarios a on a.id = p.asiento_id where p.anio = p_anio and a.revertido_por_asiento_id is null;
  v_monto := v_obj - v_antes;
  if p_simular then
    return jsonb_build_object('simulacion', true, 'escenario', v_esc, 'objetivo_acumulado', v_obj, 'provisionado_antes', v_antes, 'monto', v_monto,
      'simple', v_simple, 'ordinario', v_ord, 'renta_acumulada', round(v_renta_mes), 'ica_acumulado', round(v_ica_acum), 'hasta', v_fin);
  end if;
  if abs(v_monto) < 1000 then return jsonb_build_object('sin_cambio', true, 'objetivo_acumulado', v_obj, 'provisionado_antes', v_antes); end if;
  select id into v_cc from public.centros_costo where codigo = '01';
  insert into public.asientos_diarios (fecha, descripcion, origen, referencia_externa)
  values (v_fin, 'Provisión de impuestos ' || p_anio || '-' || lpad(p_mes::text, 2, '0') || ' (' || v_esc || ')', 'ajuste', 'prevision_impuestos:' || p_anio || ':' || p_mes || ':' || gen_random_uuid())
  returning id into v_asiento;
  if v_monto > 0 then
    insert into public.apuntes_contables (asiento_id, cuenta_puc_id, centro_costo_id, debito, credito, descripcion) values
      (v_asiento, public.fn_cuenta_id('5405'), v_cc, v_monto, 0, 'Provisión de impuestos ' || p_anio),
      (v_asiento, public.fn_cuenta_id('2404'), v_cc, 0, v_monto, 'Impuestos provisionados por pagar ' || p_anio);
  else
    insert into public.apuntes_contables (asiento_id, cuenta_puc_id, centro_costo_id, debito, credito, descripcion) values
      (v_asiento, public.fn_cuenta_id('2404'), v_cc, -v_monto, 0, 'Ajuste a la baja de la provisión de impuestos ' || p_anio),
      (v_asiento, public.fn_cuenta_id('5405'), v_cc, 0, -v_monto, 'Ajuste a la baja de la provisión de impuestos ' || p_anio);
  end if;
  insert into public.prevision_impuestos_asientos (anio, mes, escenario, objetivo_acumulado, provisionado_antes, monto, asiento_id, detalle)
  values (p_anio, p_mes, v_esc, v_obj, v_antes, v_monto, v_asiento, jsonb_build_object('simple', v_simple, 'ordinario', v_ord, 'renta_acumulada', round(v_renta_mes), 'retenciones_1355', d -> 'retenciones_1355', 'ingresos', d -> 'ingresos', 'utilidad', d -> 'utilidad'));
  return jsonb_build_object('asiento_id', v_asiento, 'monto', v_monto, 'objetivo_acumulado', v_obj, 'provisionado_antes', v_antes);
end $fn$;
revoke all on function public.fn_prevision_provisionar(int, int, boolean) from public, anon;
grant execute on function public.fn_prevision_provisionar(int, int, boolean) to authenticated;

update public.prevision_impuestos_config set escenario_provision = 'ordinario' where id = 1;

-- Obligaciones (Jennifer, 8-dic-2026): persona natural en régimen ordinario
update public.obligaciones_contador set estado = 'no_aplica', notas = 'No aplica: Sara está en el régimen ordinario (decisión de Jennifer, 8-dic-2026).'
 where nombre in ('Anticipos bimestrales del impuesto SIMPLE', 'Declaración anual consolidada del SIMPLE');
update public.obligaciones_contador set nombre = 'Información exógena (medios magnéticos), solo si pasa los topes',
  notas = 'Solo si Sara queda obligada según la resolución de exógena del año. Pestaña "Exógena DIAN". La fecha la confirma Ana Marcela.'
 where nombre = 'Información exógena (medios magnéticos)';
update public.obligaciones_contador set nombre = 'ICA de Villamaría (declaración anual)', periodicidad = 'anual',
  notas = 'Una vez al año. La fecha la confirma Ana Marcela o el municipio de Villamaría.'
 where nombre = 'Impuesto de industria y comercio (ICA) y avisos y tableros';
update public.obligaciones_contador set nombre = 'Actualizar el RUT (datos de contacto y responsabilidades)',
  notas = 'La propuesta exige mantener el RUT al día. Sin responsabilidad 47 (SIMPLE): régimen ordinario.'
 where nombre = 'Actualizar el RUT (responsabilidad 47 - SIMPLE y datos de contacto)';
insert into public.obligaciones_contador (nombre, categoria, periodicidad, fecha_vencimiento, estado, orden, notas)
select v.nombre, 'tributaria', v.per, v.fecha::date, 'pendiente', v.ord, v.notas
from (values
 ('Revisar los topes para declarar renta (aviso anual)', 'anual', '2027-01-31', 4,
  'Cada enero, cuando salga el decreto de plazos: revisar con Ana Marcela si Sara pasa los topes de persona natural (ingresos, patrimonio, compras, consignaciones). Contabilidad → Impuestos → Previsión muestra los dos primeros. Si los pasa: declarar renta y anticipo; si no, marcar «No aplica».'),
 ('Declaración de renta de persona natural (solo si pasa los topes)', 'anual', null, 5,
  'Fecha según los dos últimos dígitos del NIT en el decreto de plazos: la confirma Ana Marcela. Solo si el aviso de topes dice que debe declarar.'),
 ('Anticipo de renta (solo si declara renta)', 'anual', null, 6,
  'Se calcula y paga con la declaración de renta. No aplica si Sara no declara renta.'),
 ('Retención en la fuente (declaración mensual)', 'mensual', null, 12,
  'No aplica: Sara no es agente de retención (decisión de Jennifer, 8-dic-2026). Si cambia, lo confirma Ana Marcela.')
) v(nombre, per, fecha, ord, notas)
where not exists (select 1 from public.obligaciones_contador o where o.nombre = v.nombre);
update public.obligaciones_contador set estado = 'no_aplica' where nombre = 'Retención en la fuente (declaración mensual)';
