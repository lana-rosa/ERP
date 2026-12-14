-- 14-dic-2026 · Cuentas de cobro RECIBIDAS (Jennifer dijo sí el 14-dic; pedido de la interventora del Fondo):
-- quien no factura (arrendadora, servicios) le pasa una cuenta de cobro a Lana Rosa; se guarda con su PDF
-- y se une a su documento soporte electrónico (documentos_electronicos tipo 'documento_soporte').
-- ADITIVA: 1 tabla + 4 funciones. No se borra ni se edita; solo se une al documento soporte o se anula con motivo.
-- Archivos en el bucket existente soportes-compras (carpeta cuentas-cobro-recibidas/AAAA/).

create table if not exists public.cuentas_cobro_recibidas (
    id uuid primary key default gen_random_uuid(),
    tercero_id uuid references public.terceros(id),
    emisor_nombre text not null,
    emisor_documento text,
    numero_emisor text,                                  -- número que trae la cuenta de cobro (si tiene)
    fecha date not null,
    concepto text not null,
    valor numeric(14,2) not null check (valor > 0),
    archivo_path text not null,
    documento_soporte_id uuid references public.documentos_electronicos(id),
    observaciones text,
    estado text not null default 'vigente' check (estado in ('vigente', 'anulada')),
    anulada_motivo text, anulada_por uuid, anulada_por_nombre text, anulada_en timestamptz,
    registrado_por uuid, registrado_por_nombre text,
    created_at timestamptz not null default now()
);
create index if not exists ccr_fecha_idx on public.cuentas_cobro_recibidas (fecha desc);
alter table public.cuentas_cobro_recibidas enable row level security;
create policy "Administradora y contador ven cuentas de cobro recibidas" on public.cuentas_cobro_recibidas for select
    using (public.fn_cuenta_cobro_puede());
create trigger auditar_actividad after insert or delete or update on public.cuentas_cobro_recibidas
    for each row execute function interno.auditar_actividad('Cuentas de cobro recibidas', '*');

create or replace function interno.fn_ccr_proteger()
returns trigger language plpgsql set search_path to 'public' as $function$
begin
  if tg_op = 'DELETE' then raise exception 'Una cuenta de cobro recibida no se borra: anúlala con un motivo.'; end if;
  if old.estado = 'anulada' then raise exception 'Esta cuenta de cobro ya está anulada.'; end if;
  if old.documento_soporte_id is not null and new.documento_soporte_id is distinct from old.documento_soporte_id then
    raise exception 'Ya está unida a un documento soporte.';
  end if;
  if (to_jsonb(new) - array['documento_soporte_id','estado','anulada_motivo','anulada_por','anulada_por_nombre','anulada_en'])
     is distinct from (to_jsonb(old) - array['documento_soporte_id','estado','anulada_motivo','anulada_por','anulada_por_nombre','anulada_en']) then
    raise exception 'Una cuenta de cobro recibida no se modifica: anúlala y regístrala de nuevo.';
  end if;
  return new;
end $function$;
create trigger proteger_ccr before update or delete on public.cuentas_cobro_recibidas
    for each row execute function interno.fn_ccr_proteger();

create or replace function public.fn_ccr_registrar(p_datos jsonb)
returns uuid language plpgsql security definer set search_path to 'public' as $function$
declare v_id uuid; v_nombre text; v_ds uuid := nullif(p_datos->>'documento_soporte_id', '')::uuid; v_ruta text := btrim(coalesce(p_datos->>'archivo_path', ''));
begin
  if not public.fn_cuenta_cobro_puede() then raise exception 'Solo administradoras y contador.' using errcode = '42501'; end if;
  if btrim(coalesce(p_datos->>'emisor_nombre', '')) = '' then raise exception 'Escribe quién te pasó la cuenta de cobro.'; end if;
  if btrim(coalesce(p_datos->>'concepto', '')) = '' then raise exception 'Escribe el concepto.'; end if;
  if coalesce((p_datos->>'valor')::numeric, 0) <= 0 then raise exception 'Escribe el valor.'; end if;
  if nullif(p_datos->>'fecha', '') is null then raise exception 'Escribe la fecha de la cuenta de cobro.'; end if;
  if v_ruta = '' or v_ruta like '%..%' or v_ruta not like 'cuentas-cobro-recibidas/%' then raise exception 'Adjunta el PDF de la cuenta de cobro.'; end if;
  if v_ds is not null and not exists (select 1 from public.documentos_electronicos where id = v_ds and tipo = 'documento_soporte' and estado = 'emitida') then
    raise exception 'Ese documento soporte no existe o está anulado.';
  end if;
  select nombre_completo into v_nombre from public.usuarios_roles where user_id = auth.uid() limit 1;
  insert into public.cuentas_cobro_recibidas (tercero_id, emisor_nombre, emisor_documento, numero_emisor, fecha, concepto, valor, archivo_path,
      documento_soporte_id, observaciones, registrado_por, registrado_por_nombre)
  values (nullif(p_datos->>'tercero_id', '')::uuid, btrim(p_datos->>'emisor_nombre'), nullif(btrim(p_datos->>'emisor_documento'), ''),
      nullif(btrim(p_datos->>'numero_emisor'), ''), (p_datos->>'fecha')::date, btrim(p_datos->>'concepto'), round((p_datos->>'valor')::numeric, 2),
      v_ruta, v_ds, nullif(btrim(p_datos->>'observaciones'), ''), auth.uid(), v_nombre)
  returning id into v_id;
  return v_id;
end $function$;

create or replace function public.fn_ccr_unir_documento_soporte(p_id uuid, p_ds_id uuid)
returns void language plpgsql security definer set search_path to 'public' as $function$
begin
  if not public.fn_cuenta_cobro_puede() then raise exception 'Solo administradoras y contador.' using errcode = '42501'; end if;
  if not exists (select 1 from public.documentos_electronicos where id = p_ds_id and tipo = 'documento_soporte' and estado = 'emitida') then
    raise exception 'Ese documento soporte no existe o está anulado.';
  end if;
  update public.cuentas_cobro_recibidas set documento_soporte_id = p_ds_id where id = p_id and estado = 'vigente' and documento_soporte_id is null;
  if not found then raise exception 'No se encontró la cuenta de cobro, está anulada o ya tiene documento soporte.'; end if;
end $function$;

create or replace function public.fn_ccr_anular(p_id uuid, p_motivo text)
returns void language plpgsql security definer set search_path to 'public' as $function$
declare v_nombre text;
begin
  if not public.fn_cuenta_cobro_puede() then raise exception 'Solo administradoras y contador.' using errcode = '42501'; end if;
  if length(btrim(coalesce(p_motivo, ''))) < 5 then raise exception 'Escribe el motivo de la anulación.'; end if;
  select nombre_completo into v_nombre from public.usuarios_roles where user_id = auth.uid() limit 1;
  update public.cuentas_cobro_recibidas set estado = 'anulada', anulada_motivo = btrim(p_motivo), anulada_por = auth.uid(),
         anulada_por_nombre = v_nombre, anulada_en = now()
   where id = p_id and estado = 'vigente';
  if not found then raise exception 'No se encontró la cuenta de cobro o ya estaba anulada.'; end if;
end $function$;

-- Documentos soporte emitidos, para escoger a cuál unir la cuenta de cobro.
create or replace function public.fn_ccr_documentos_soporte()
returns jsonb language plpgsql stable security definer set search_path to 'public' as $function$
begin
  if not public.fn_cuenta_cobro_puede() then raise exception 'Solo administradoras y contador.' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'numero', coalesce(d.prefijo, '') || d.numero, 'fecha', d.fecha_emision,
            'valor', d.valor, 'nombre', d.nombre_receptor, 'documento', d.documento_receptor,
            'usado', exists (select 1 from public.cuentas_cobro_recibidas c where c.documento_soporte_id = d.id and c.estado = 'vigente'))
          order by d.fecha_emision desc), '[]'::jsonb)
          from public.documentos_electronicos d where d.tipo = 'documento_soporte' and d.estado = 'emitida');
end $function$;

revoke execute on function public.fn_ccr_registrar(jsonb) from public, anon;
revoke execute on function public.fn_ccr_unir_documento_soporte(uuid, uuid) from public, anon;
revoke execute on function public.fn_ccr_anular(uuid, text) from public, anon;
revoke execute on function public.fn_ccr_documentos_soporte() from public, anon;
revoke execute on function interno.fn_ccr_proteger() from public, anon, authenticated;
grant execute on function public.fn_ccr_registrar(jsonb) to authenticated;
grant execute on function public.fn_ccr_unir_documento_soporte(uuid, uuid) to authenticated;
grant execute on function public.fn_ccr_anular(uuid, text) to authenticated;
grant execute on function public.fn_ccr_documentos_soporte() to authenticated;
