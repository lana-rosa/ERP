-- Carga histórica de compras y gastos 2025–2026 (aprobado por Jennifer el 3-dic-2026).
-- Cada fila genera un asiento con origen «historico» (débito cuenta de gasto/compra, crédito contrapartida; por defecto 1105 Caja = efectivo
-- hasta el 30-nov-2026). No toca inventario, caja del día ni facturas DIAN. Nada se borra: se corrige con reversión.
create table if not exists public.carga_historica_registros (
  id uuid primary key default gen_random_uuid(),
  asiento_id uuid references public.asientos_diarios(id),
  lote text not null,
  fecha date not null,
  proveedor text, nit text, numero_factura text,
  concepto text not null,
  cuenta_gasto text not null,
  contrapartida text not null,
  valor numeric not null check (valor > 0),
  iva numeric,
  enlace_soporte text check (enlace_soporte is null or enlace_soporte ~* '^https://'),
  clave text not null unique,
  created_at timestamptz not null default now(),
  created_by uuid default auth.uid()
);
alter table public.carga_historica_registros enable row level security;
create policy "Admin y contador ven carga historica" on public.carga_historica_registros for select to authenticated
  using (coalesce(public.fn_rol_actual()::text, '') in ('administrador', 'contador'));

create or replace function public.fn_historico_importar(p_lote text, p_filas jsonb, p_solo_verificar boolean default true)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  f jsonb; i int := 0; errs jsonb := '[]'::jsonb; msg text; ok int := 0;
  v_fecha date; v_valor numeric; v_nit text; v_num text; v_clave text; v_gasto text; v_contra text; v_enlace text;
  v_concepto text; v_prov text; v_asiento uuid; v_centro uuid; v_g uuid; v_c uuid; claves text[] := '{}';
begin
  if coalesce(public.fn_rol_actual()::text, '') not in ('administrador', 'contador') then raise exception 'Solo la administradora o el contador pueden hacer la carga histórica.'; end if;
  if coalesce(trim(p_lote), '') = '' then raise exception 'Falta el nombre del lote.'; end if;
  if jsonb_typeof(p_filas) <> 'array' or jsonb_array_length(p_filas) = 0 then raise exception 'No hay filas para cargar.'; end if;
  if jsonb_array_length(p_filas) > 500 then raise exception 'Máximo 500 filas por lote.'; end if;
  select id into v_centro from public.centros_costo where codigo = '01';
  for f in select * from jsonb_array_elements(p_filas) loop
    i := i + 1; msg := null;
    begin
      v_fecha := (f->>'fecha')::date;
    exception when others then v_fecha := null; end;
    begin v_valor := (f->>'valor')::numeric; exception when others then v_valor := null; end;
    v_nit := upper(regexp_replace(coalesce(f->>'nit', ''), '[^0-9A-Za-z]', '', 'g'));
    v_num := upper(regexp_replace(coalesce(f->>'numero_factura', ''), '\s', '', 'g'));
    v_gasto := trim(coalesce(f->>'cuenta_gasto', ''));
    v_contra := coalesce(nullif(trim(f->>'contrapartida'), ''), '1105');
    v_enlace := nullif(trim(coalesce(f->>'enlace', '')), '');
    v_concepto := trim(coalesce(f->>'concepto', ''));
    v_prov := trim(coalesce(f->>'proveedor', ''));
    if v_fecha is null then msg := 'Fecha no válida.';
    elsif v_fecha < date '2025-01-01' or v_fecha > date '2026-11-30' then msg := 'La fecha debe estar entre 2025-01-01 y 2026-11-30 (carga histórica).';
    elsif v_valor is null or v_valor <= 0 then msg := 'El valor debe ser mayor que cero.';
    elsif v_concepto = '' then msg := 'Falta el concepto.';
    elsif v_enlace is not null and v_enlace !~* '^https://' then msg := 'El enlace del soporte debe empezar por https://';
    else
      select id into v_g from public.plan_cuentas_puc where codigo = v_gasto and activa and acepta_movimientos;
      select id into v_c from public.plan_cuentas_puc where codigo = v_contra and activa and acepta_movimientos;
      if v_g is null then msg := 'La cuenta ' || v_gasto || ' no existe, no está activa o no recibe movimientos.';
      elsif v_c is null then msg := 'La contrapartida ' || v_contra || ' no existe, no está activa o no recibe movimientos.';
      elsif v_gasto = v_contra then msg := 'La cuenta de gasto y la contrapartida no pueden ser la misma.';
      end if;
    end if;
    if msg is null then
      v_clave := case when v_num <> '' then v_nit || '|' || v_num || '|' || v_valor::text
                      else 'sn|' || v_fecha::text || '|' || upper(v_prov) || '|' || v_valor::text || '|' || upper(left(v_concepto, 30)) end;
      if v_clave = any(claves) then msg := 'Repetida dentro del mismo archivo.';
      elsif exists (select 1 from public.carga_historica_registros where clave = v_clave) then msg := 'Ya fue cargada antes (mismo NIT, número y valor).';
      elsif v_num <> '' and v_nit <> '' and exists (select 1 from public.compras_requisitos_sena where upper(regexp_replace(coalesce(proveedor_nit, ''), '[^0-9A-Za-z]', '', 'g')) = v_nit and upper(regexp_replace(coalesce(numero_factura, ''), '\s', '', 'g')) = v_num)
        and coalesce((f->>'permitir_duplicado')::boolean, false) = false then msg := 'Posible duplicado: ya está en Compras SENA.';
      elsif v_num <> '' and exists (select 1 from public.gastos_departamentales where upper(regexp_replace(coalesce(numero_factura_relacionada, ''), '\s', '', 'g')) = v_num and monto = v_valor)
        and coalesce((f->>'permitir_duplicado')::boolean, false) = false then msg := 'Posible duplicado: ya hay un gasto con ese número y valor.';
      else claves := claves || v_clave; end if;
    end if;
    if msg is not null then errs := errs || jsonb_build_array(jsonb_build_object('fila', i, 'error', msg)); else ok := ok + 1; end if;
  end loop;
  if p_solo_verificar or jsonb_array_length(errs) > 0 then
    return jsonb_build_object('registrado', false, 'filas', i, 'filas_validas', ok, 'errores', errs);
  end if;
  i := 0;
  for f in select * from jsonb_array_elements(p_filas) loop
    i := i + 1;
    v_fecha := (f->>'fecha')::date; v_valor := (f->>'valor')::numeric;
    v_nit := upper(regexp_replace(coalesce(f->>'nit', ''), '[^0-9A-Za-z]', '', 'g'));
    v_num := upper(regexp_replace(coalesce(f->>'numero_factura', ''), '\s', '', 'g'));
    v_gasto := trim(f->>'cuenta_gasto'); v_contra := coalesce(nullif(trim(f->>'contrapartida'), ''), '1105');
    v_enlace := nullif(trim(coalesce(f->>'enlace', '')), ''); v_concepto := trim(f->>'concepto'); v_prov := trim(coalesce(f->>'proveedor', ''));
    v_clave := case when v_num <> '' then v_nit || '|' || v_num || '|' || v_valor::text
                    else 'sn|' || v_fecha::text || '|' || upper(v_prov) || '|' || v_valor::text || '|' || upper(left(v_concepto, 30)) end;
    select id into v_g from public.plan_cuentas_puc where codigo = v_gasto;
    select id into v_c from public.plan_cuentas_puc where codigo = v_contra;
    insert into public.asientos_diarios (fecha, descripcion, origen, referencia_externa)
    values (v_fecha, left(v_concepto || coalesce(' — ' || nullif(v_prov, ''), '') || ' (carga histórica ' || p_lote || ')', 250), 'historico', 'hist:' || v_clave)
    returning id into v_asiento;
    insert into public.apuntes_contables (asiento_id, cuenta_puc_id, centro_costo_id, debito, credito, descripcion)
    values (v_asiento, v_g, v_centro, v_valor, 0, v_concepto), (v_asiento, v_c, v_centro, 0, v_valor, v_concepto);
    insert into public.carga_historica_registros (asiento_id, lote, fecha, proveedor, nit, numero_factura, concepto, cuenta_gasto, contrapartida, valor, iva, enlace_soporte, clave)
    values (v_asiento, p_lote, v_fecha, nullif(v_prov, ''), nullif(v_nit, ''), nullif(v_num, ''), v_concepto, v_gasto, v_contra, v_valor, nullif(f->>'iva', '')::numeric, v_enlace, v_clave);
  end loop;
  return jsonb_build_object('registrado', true, 'filas', i, 'filas_validas', ok, 'errores', '[]'::jsonb);
end $$;
revoke all on function public.fn_historico_importar(text, jsonb, boolean) from public, anon;
grant execute on function public.fn_historico_importar(text, jsonb, boolean) to authenticated;
