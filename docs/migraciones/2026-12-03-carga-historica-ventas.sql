-- Carga histórica de VENTAS 2025–nov-2026 (aprobado por Jennifer el 3-dic-2026).
-- Cada fila: asiento origen «historico», débito contrapartida (1105 Caja por defecto: hasta el 30-nov-2026 todo se registró como efectivo),
-- crédito cuenta de ingreso (4120, 4135, 4160…). No mueve inventario ni caja de hoy ni emite facturas DIAN; no registra costo de ventas.
create table if not exists public.carga_historica_ventas (
  id uuid primary key default gen_random_uuid(),
  asiento_id uuid references public.asientos_diarios(id),
  lote text not null,
  fecha date not null,
  canal text not null check (canal in ('tienda','redes','web','feria','academia','otro')),
  cliente text, concepto text not null, cantidad numeric,
  cuenta_ingreso text not null, contrapartida text not null,
  valor numeric not null check (valor > 0), iva numeric,
  medio_pago text, numero_documento text,
  enlace_soporte text check (enlace_soporte is null or enlace_soporte ~* '^https://'),
  clave text not null unique,
  created_at timestamptz not null default now(),
  created_by uuid default auth.uid()
);
alter table public.carga_historica_ventas enable row level security;
create policy "Admin y contador ven carga historica ventas" on public.carga_historica_ventas for select to authenticated
  using (coalesce(public.fn_rol_actual()::text, '') in ('administrador', 'contador'));

create or replace function public.fn_historico_ventas_importar(p_lote text, p_filas jsonb, p_solo_verificar boolean default true)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  f jsonb; i int := 0; errs jsonb := '[]'::jsonb; msg text; ok int := 0;
  v_fecha date; v_valor numeric; v_doc text; v_clave text; v_ing text; v_contra text; v_enlace text; v_concepto text; v_cli text; v_canal text;
  v_asiento uuid; v_centro uuid; v_i uuid; v_c uuid; claves text[] := '{}'; v_perm boolean;
begin
  if coalesce(public.fn_rol_actual()::text, '') not in ('administrador', 'contador') then raise exception 'Solo la administradora o el contador pueden hacer la carga histórica.'; end if;
  if coalesce(trim(p_lote), '') = '' then raise exception 'Falta el nombre del lote.'; end if;
  if jsonb_typeof(p_filas) <> 'array' or jsonb_array_length(p_filas) = 0 then raise exception 'No hay filas para cargar.'; end if;
  if jsonb_array_length(p_filas) > 500 then raise exception 'Máximo 500 filas por lote.'; end if;
  select id into v_centro from public.centros_costo where codigo = '01';
  for f in select * from jsonb_array_elements(p_filas) loop
    i := i + 1; msg := null;
    begin v_fecha := (f->>'fecha')::date; exception when others then v_fecha := null; end;
    begin v_valor := (f->>'valor')::numeric; exception when others then v_valor := null; end;
    v_doc := upper(regexp_replace(coalesce(f->>'numero_documento', ''), '\s', '', 'g'));
    v_ing := trim(coalesce(nullif(f->>'cuenta_ingreso', ''), '4120'));
    v_contra := coalesce(nullif(trim(f->>'contrapartida'), ''), '1105');
    v_enlace := nullif(trim(coalesce(f->>'enlace', '')), '');
    v_concepto := trim(coalesce(f->>'concepto', ''));
    v_cli := trim(coalesce(f->>'cliente', ''));
    v_canal := lower(trim(coalesce(f->>'canal', '')));
    v_perm := coalesce((f->>'permitir_duplicado')::boolean, false);
    if v_fecha is null then msg := 'Fecha no válida.';
    elsif v_fecha < date '2025-01-01' or v_fecha > date '2026-11-30' then msg := 'La fecha debe estar entre 2025-01-01 y 2026-11-30 (carga histórica).';
    elsif v_valor is null or v_valor <= 0 then msg := 'El valor debe ser mayor que cero.';
    elsif v_concepto = '' then msg := 'Falta el producto o concepto.';
    elsif v_canal not in ('tienda','redes','web','feria','academia','otro') then msg := 'El canal debe ser tienda, redes, web, feria, academia u otro.';
    elsif v_enlace is not null and v_enlace !~* '^https://' then msg := 'El enlace del soporte debe empezar por https://';
    else
      select id into v_i from public.plan_cuentas_puc where codigo = v_ing and activa and acepta_movimientos and codigo like '4%';
      select id into v_c from public.plan_cuentas_puc where codigo = v_contra and activa and acepta_movimientos;
      if v_i is null then msg := 'La cuenta de ingreso ' || v_ing || ' no existe, no está activa, no es de ingresos (4…) o no recibe movimientos.';
      elsif v_c is null then msg := 'La contrapartida ' || v_contra || ' no existe, no está activa o no recibe movimientos.';
      end if;
    end if;
    if msg is null then
      v_clave := case when v_doc <> '' then 'v|' || v_doc || '|' || v_valor::text
                      else 'sv|' || v_fecha::text || '|' || v_canal || '|' || upper(v_cli) || '|' || upper(left(v_concepto, 30)) || '|' || v_valor::text end;
      if v_clave = any(claves) then msg := 'Repetida dentro del mismo archivo.';
      elsif exists (select 1 from public.carga_historica_ventas where clave = v_clave) then msg := 'Ya fue cargada antes.';
      elsif not v_perm and exists (select 1 from public.ventas_pos where (fecha at time zone 'America/Bogota')::date = v_fecha and total = v_valor and coalesce(estado::text, '') not ilike '%anulad%') then msg := 'Posible duplicado: ya hay una venta del POS ese día con ese valor.';
      elsif not v_perm and exists (select 1 from public.pedidos_web where (created_at at time zone 'America/Bogota')::date = v_fecha and total = v_valor) then msg := 'Posible duplicado: ya hay un pedido web ese día con ese valor.';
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
    v_doc := upper(regexp_replace(coalesce(f->>'numero_documento', ''), '\s', '', 'g'));
    v_ing := trim(coalesce(nullif(f->>'cuenta_ingreso', ''), '4120'));
    v_contra := coalesce(nullif(trim(f->>'contrapartida'), ''), '1105');
    v_enlace := nullif(trim(coalesce(f->>'enlace', '')), ''); v_concepto := trim(f->>'concepto');
    v_cli := trim(coalesce(f->>'cliente', '')); v_canal := lower(trim(f->>'canal'));
    v_clave := case when v_doc <> '' then 'v|' || v_doc || '|' || v_valor::text
                    else 'sv|' || v_fecha::text || '|' || v_canal || '|' || upper(v_cli) || '|' || upper(left(v_concepto, 30)) || '|' || v_valor::text end;
    select id into v_i from public.plan_cuentas_puc where codigo = v_ing;
    select id into v_c from public.plan_cuentas_puc where codigo = v_contra;
    insert into public.asientos_diarios (fecha, descripcion, origen, referencia_externa)
    values (v_fecha, left('Venta histórica (' || v_canal || '): ' || v_concepto || coalesce(' — ' || nullif(v_cli, ''), '') || ' (carga ' || p_lote || ')', 250), 'historico', 'hist:' || v_clave)
    returning id into v_asiento;
    insert into public.apuntes_contables (asiento_id, cuenta_puc_id, centro_costo_id, debito, credito, descripcion)
    values (v_asiento, v_c, v_centro, v_valor, 0, v_concepto), (v_asiento, v_i, v_centro, 0, v_valor, v_concepto);
    insert into public.carga_historica_ventas (asiento_id, lote, fecha, canal, cliente, concepto, cantidad, cuenta_ingreso, contrapartida, valor, iva, medio_pago, numero_documento, enlace_soporte, clave)
    values (v_asiento, p_lote, v_fecha, v_canal, nullif(v_cli, ''), v_concepto, nullif(f->>'cantidad', '')::numeric, v_ing, v_contra, v_valor, nullif(f->>'iva', '')::numeric, nullif(trim(coalesce(f->>'medio_pago', '')), ''), nullif(v_doc, ''), v_enlace, v_clave);
  end loop;
  return jsonb_build_object('registrado', true, 'filas', i, 'filas_validas', ok, 'errores', '[]'::jsonb);
end $$;
revoke all on function public.fn_historico_ventas_importar(text, jsonb, boolean) from public, anon;
grant execute on function public.fn_historico_ventas_importar(text, jsonb, boolean) to authenticated;
