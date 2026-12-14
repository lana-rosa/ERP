-- 8-dic-2026 · Cuentas de cobro emitidas (pedido de Jennifer, vía Orquestador).
-- ADITIVA: 1 columna en configuracion_empresa (correo), 1 tabla nueva (cuentas_cobro) y 3 funciones.
-- Reglas: consecutivo propio CC-0001…; una emitida NO se borra ni se edita, solo se anula con motivo
-- (queda en actividad_usuarios por el trigger auditar_actividad). Solo administradoras y contador.
-- Jennifer (8-dic): Sara factura electrónicamente; solo se emiten por 4 motivos (campo motivo obligatorio).
-- Aplicada el 14-dic-2026 con el sí de Jennifer, junto con 2026-12-14-cuentas-cobro-recibidas.sql.

alter table public.configuracion_empresa add column if not exists correo text;

create table if not exists public.cuentas_cobro (
    id uuid primary key default gen_random_uuid(),
    numero integer not null unique,
    numero_texto text not null unique,                 -- CC-0001
    fecha date not null default (now() at time zone 'America/Bogota')::date,
    ciudad text not null default 'Villamaría, Caldas',
    emisor jsonb not null,                             -- copia de Datos de la empresa al emitir
    tercero_id uuid references public.terceros(id),
    motivo text not null check (motivo in ('reembolso_gastos', 'indemnizacion_penalidad', 'tramite_con_factura', 'cobro_ocasional')),
    factura_relacionada text,                          -- N° de la factura electrónica adjunta (obligatorio en tramite_con_factura)
    destinatario_nombre text not null,
    destinatario_documento text,
    destinatario_direccion text,
    destinatario_telefono text,
    destinatario_correo text,
    lineas jsonb not null,                             -- [{concepto, cantidad, valor_unitario, valor_total}]
    conceptos text not null,                           -- conceptos unidos, para buscar
    total numeric(14,2) not null check (total > 0),
    total_letras text not null,
    forma_pago text,
    cuenta_consignar text,
    nota_no_iva boolean not null default true,
    observaciones text,
    firma_imagen text,                                 -- copia de la firma guardada de quien emitió (opcional)
    firma_nombre text,
    cuenta_pendiente_id uuid references public.cuentas_por_cobrar_pagar(id),
    estado text not null default 'emitida' check (estado in ('emitida', 'anulada')),
    anulada_motivo text,
    anulada_por uuid,
    anulada_por_nombre text,
    anulada_en timestamptz,
    creado_por uuid,
    creado_por_nombre text,
    created_at timestamptz not null default now()
);
create index if not exists cuentas_cobro_fecha_idx on public.cuentas_cobro (fecha desc);
alter table public.cuentas_cobro enable row level security;
create policy "Administradora y contador ven cuentas de cobro" on public.cuentas_cobro for select
    using (public.fn_rol_actual() = any (array['administrador'::rol_usuario, 'contador'::rol_usuario])
           or exists (select 1 from public.roles_adicionales_usuario r where r.user_id = auth.uid() and r.rol in ('administrador', 'contador') and (r.fecha_expiracion is null or r.fecha_expiracion > now())));
-- Sin políticas de escritura: se emite y se anula solo con las funciones de abajo.

create trigger auditar_actividad after insert or delete or update on public.cuentas_cobro
    for each row execute function interno.auditar_actividad('Cuentas de cobro', '*');

-- Nada se borra; solo se cambia el estado a anulada (por la función).
create or replace function interno.fn_cuentas_cobro_proteger()
returns trigger language plpgsql set search_path to 'public' as $function$
begin
  if tg_op = 'DELETE' then raise exception 'Una cuenta de cobro emitida no se borra: anúlala con un motivo.'; end if;
  if old.estado = 'anulada' then raise exception 'Esta cuenta de cobro ya está anulada.'; end if;
  if (to_jsonb(new) - array['estado','anulada_motivo','anulada_por','anulada_por_nombre','anulada_en'])
     is distinct from (to_jsonb(old) - array['estado','anulada_motivo','anulada_por','anulada_por_nombre','anulada_en']) then
    raise exception 'Una cuenta de cobro emitida no se modifica: anúlala y emite otra.';
  end if;
  return new;
end $function$;
create trigger proteger_cuentas_cobro before update or delete on public.cuentas_cobro
    for each row execute function interno.fn_cuentas_cobro_proteger();

create or replace function public.fn_cuenta_cobro_puede()
returns boolean language sql stable security definer set search_path to 'public' as $function$
  select coalesce(public.fn_rol_actual()::text, '') in ('administrador', 'contador')
      or exists (select 1 from public.roles_adicionales_usuario r where r.user_id = auth.uid() and r.rol in ('administrador', 'contador') and (r.fecha_expiracion is null or r.fecha_expiracion > now()));
$function$;

-- Emitir. p_datos: {fecha, ciudad, tercero_id, destinatario_*, lineas[], total_letras, forma_pago,
-- cuenta_consignar, nota_no_iva, observaciones, usar_firma, cuenta_pendiente_id}
create or replace function public.fn_cuenta_cobro_emitir(p_datos jsonb)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare
  v_emp record; v_lineas jsonb := '[]'::jsonb; v_l jsonb; v_cant numeric; v_unit numeric; v_tot numeric; v_total numeric := 0;
  v_conceptos text := ''; v_num int; v_id uuid; v_nombre text; v_firma_img text; v_firma_nom text; v_dest text;
begin
  if not public.fn_cuenta_cobro_puede() then raise exception 'Solo administradoras y contador emiten cuentas de cobro.' using errcode = '42501'; end if;
  -- Emisora: Sara Loaiza Muñoz (persona natural) si «Razón social» está vacía en Datos de la empresa.
  select coalesce(nullif(btrim(razon_social), ''), 'Sara Loaiza Muñoz') as razon_social, nit, direccion, telefono, correo
    into v_emp from public.configuracion_empresa limit 1;
  if coalesce(btrim(v_emp.nit), '') = '' then
    raise exception 'Completa el NIT en Configuración → Datos de la empresa.';
  end if;
  -- Sara factura electrónicamente: la cuenta de cobro NO reemplaza la factura; solo 4 motivos (Jennifer, 8-dic).
  if coalesce(p_datos->>'motivo', '') not in ('reembolso_gastos', 'indemnizacion_penalidad', 'tramite_con_factura', 'cobro_ocasional') then
    raise exception 'Escoge el motivo: las ventas se cobran con factura electrónica.';
  end if;
  if p_datos->>'motivo' = 'tramite_con_factura' and btrim(coalesce(p_datos->>'factura_relacionada', '')) = '' then
    raise exception 'Escribe el número de la factura electrónica que va adjunta.';
  end if;
  v_dest := btrim(coalesce(p_datos->>'destinatario_nombre', ''));
  if v_dest = '' then raise exception 'Escribe a quién va dirigida la cuenta de cobro.'; end if;
  if jsonb_typeof(p_datos->'lineas') <> 'array' or jsonb_array_length(p_datos->'lineas') = 0 then
    raise exception 'Agrega al menos una línea con concepto y valor.';
  end if;
  for v_l in select * from jsonb_array_elements(p_datos->'lineas') loop
    if btrim(coalesce(v_l->>'concepto', '')) = '' then raise exception 'Cada línea necesita un concepto.'; end if;
    v_cant := coalesce((v_l->>'cantidad')::numeric, 0); v_unit := coalesce((v_l->>'valor_unitario')::numeric, 0);
    if v_cant <= 0 or v_unit <= 0 then raise exception 'Cantidad y valor unitario deben ser mayores que cero (%).', v_l->>'concepto'; end if;
    v_tot := round(v_cant * v_unit);
    v_total := v_total + v_tot;
    v_lineas := v_lineas || jsonb_build_array(jsonb_build_object('concepto', btrim(v_l->>'concepto'), 'cantidad', v_cant, 'valor_unitario', v_unit, 'valor_total', v_tot));
    v_conceptos := v_conceptos || btrim(v_l->>'concepto')::text || ' · ';
  end loop;
  if btrim(coalesce(p_datos->>'total_letras', '')) = '' then raise exception 'Falta el total en letras.'; end if;

  select nombre_completo into v_nombre from public.usuarios_roles where user_id = auth.uid() limit 1;
  if coalesce((p_datos->>'usar_firma')::boolean, false) then
    select nombre, firma_imagen into v_firma_nom, v_firma_img from public.usuarios_firma where user_id = auth.uid();
  end if;

  lock table public.cuentas_cobro in share row exclusive mode;
  select coalesce(max(numero), 0) + 1 into v_num from public.cuentas_cobro;

  insert into public.cuentas_cobro (numero, numero_texto, fecha, ciudad, emisor, motivo, factura_relacionada, tercero_id, destinatario_nombre, destinatario_documento,
      destinatario_direccion, destinatario_telefono, destinatario_correo, lineas, conceptos, total, total_letras, forma_pago,
      cuenta_consignar, nota_no_iva, observaciones, firma_imagen, firma_nombre, cuenta_pendiente_id, creado_por, creado_por_nombre)
  values (v_num, 'CC-' || lpad(v_num::text, 4, '0'),
      coalesce(nullif(p_datos->>'fecha', '')::date, (now() at time zone 'America/Bogota')::date),
      coalesce(nullif(btrim(p_datos->>'ciudad'), ''), 'Villamaría, Caldas'),
      jsonb_build_object('razon_social', v_emp.razon_social, 'nit', v_emp.nit, 'direccion', v_emp.direccion, 'telefono', v_emp.telefono, 'correo', v_emp.correo),
      p_datos->>'motivo', nullif(btrim(p_datos->>'factura_relacionada'), ''),
      nullif(p_datos->>'tercero_id', '')::uuid, v_dest,
      nullif(btrim(p_datos->>'destinatario_documento'), ''), nullif(btrim(p_datos->>'destinatario_direccion'), ''),
      nullif(btrim(p_datos->>'destinatario_telefono'), ''), nullif(btrim(p_datos->>'destinatario_correo'), ''),
      v_lineas, left(v_conceptos, greatest(length(v_conceptos) - 3, 0)), v_total, btrim(p_datos->>'total_letras'),
      nullif(btrim(p_datos->>'forma_pago'), ''), nullif(btrim(p_datos->>'cuenta_consignar'), ''),
      coalesce((p_datos->>'nota_no_iva')::boolean, true), nullif(btrim(p_datos->>'observaciones'), ''),
      v_firma_img, v_firma_nom,
      nullif(p_datos->>'cuenta_pendiente_id', '')::uuid, auth.uid(), v_nombre)
  returning id into v_id;
  return jsonb_build_object('id', v_id, 'numero', 'CC-' || lpad(v_num::text, 4, '0'), 'total', v_total);
end $function$;

create or replace function public.fn_cuenta_cobro_anular(p_id uuid, p_motivo text)
returns void language plpgsql security definer set search_path to 'public' as $function$
declare v_nombre text;
begin
  if not public.fn_cuenta_cobro_puede() then raise exception 'Solo administradoras y contador anulan cuentas de cobro.' using errcode = '42501'; end if;
  if length(btrim(coalesce(p_motivo, ''))) < 5 then raise exception 'Escribe el motivo de la anulación.'; end if;
  select nombre_completo into v_nombre from public.usuarios_roles where user_id = auth.uid() limit 1;
  update public.cuentas_cobro set estado = 'anulada', anulada_motivo = btrim(p_motivo), anulada_por = auth.uid(),
         anulada_por_nombre = v_nombre, anulada_en = now()
   where id = p_id and estado = 'emitida';
  if not found then raise exception 'No se encontró la cuenta de cobro o ya estaba anulada.'; end if;
end $function$;

-- Correo de la empresa (el Worker no lo guarda; va aparte).
create or replace function public.fn_empresa_guardar_correo(p_correo text)
returns void language plpgsql security definer set search_path to 'public' as $function$
begin
  if coalesce(public.fn_rol_actual()::text, '') <> 'administrador'
     and not exists (select 1 from public.roles_adicionales_usuario r where r.user_id = auth.uid() and r.rol = 'administrador' and (r.fecha_expiracion is null or r.fecha_expiracion > now())) then
    raise exception 'Solo administradoras.' using errcode = '42501';
  end if;
  update public.configuracion_empresa set correo = nullif(btrim(p_correo), '') where id is not null;
end $function$;

revoke execute on function public.fn_cuenta_cobro_puede() from public, anon;
revoke execute on function public.fn_cuenta_cobro_emitir(jsonb) from public, anon;
revoke execute on function public.fn_cuenta_cobro_anular(uuid, text) from public, anon;
revoke execute on function public.fn_empresa_guardar_correo(text) from public, anon;
revoke execute on function interno.fn_cuentas_cobro_proteger() from public, anon, authenticated;
grant execute on function public.fn_cuenta_cobro_puede() to authenticated;
grant execute on function public.fn_cuenta_cobro_emitir(jsonb) to authenticated;
grant execute on function public.fn_cuenta_cobro_anular(uuid, text) to authenticated;
grant execute on function public.fn_empresa_guardar_correo(text) to authenticated;
