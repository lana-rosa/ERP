-- Gestión Colaboradores · Selección y contratación (aditiva): candidatos, lista de contratación y registro de autorización de datos.
create or replace function public.gestion_colab_puede_seleccion() returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(fn_rol_actual()::text, ''::text) = 'administrador'
      or exists (select 1 from usuarios_roles u where u.user_id = auth.uid() and u.activo and u.es_jefe_departamento) $$;

create table if not exists public.gestion_colab_candidatos (
  id uuid primary key default gen_random_uuid(),
  vacante_id uuid references public.gestion_colab_vacantes(id),
  nombre text not null check (length(btrim(nombre)) between 2 and 120),
  whatsapp text, correo text, origen text, hoja_vida_url text,
  etapa text not null default 'recibido' check (etapa in ('recibido','entrevista','seleccionado','contratado','descartado','reserva')),
  nota_entrevista text, fecha_entrevista date,
  empleado_id uuid unique, creado_por uuid, creado_en timestamptz not null default now(), actualizado_en timestamptz not null default now());
create table if not exists public.gestion_colab_contratacion_items (
  candidato_id uuid not null references public.gestion_colab_candidatos(id),
  item text not null check (item in ('cedula','hoja_vida','certificados','examen_ingreso','afiliacion_eps','afiliacion_pension','afiliacion_arl','afiliacion_caja','cuenta_pago','contrato_firmado','autorizacion_datos','dotacion')),
  estado text not null default 'pendiente' check (estado in ('pendiente','listo','no_aplica')),
  resultado text check (resultado in ('apto','apto_con_recomendaciones')),
  fecha date, nota text, actualizado_por uuid, actualizado_en timestamptz not null default now(),
  primary key (candidato_id, item),
  check (resultado is null or item = 'examen_ingreso'));
create table if not exists public.gestion_colab_autorizaciones_datos (
  id uuid primary key default gen_random_uuid(),
  candidato_id uuid references public.gestion_colab_candidatos(id), empleado_id uuid,
  nombre_persona text not null, documento text,
  version text not null, acepta_datos boolean not null, acepta_salud boolean not null, acepta_imagen boolean not null,
  firmada_en date not null, recibido_por uuid not null, notas text, registrada_en timestamptz not null default now());
alter table public.gestion_colab_candidatos enable row level security;
alter table public.gestion_colab_contratacion_items enable row level security;
alter table public.gestion_colab_autorizaciones_datos enable row level security;
create policy gc_cand_leer on public.gestion_colab_candidatos for select to authenticated using (public.gestion_colab_puede_seleccion());
create policy gc_items_leer on public.gestion_colab_contratacion_items for select to authenticated using (coalesce(fn_rol_actual()::text, ''::text) = 'administrador');
create policy gc_autdat_leer on public.gestion_colab_autorizaciones_datos for select to authenticated using (public.gestion_colab_puede_seleccion());

create or replace function public.gestion_colab_candidato_guardar(p_id uuid, p_vacante uuid, p_nombre text, p_whatsapp text, p_correo text, p_origen text, p_hoja_vida_url text, p_etapa text, p_nota text, p_fecha_entrevista date)
returns uuid language plpgsql security definer set search_path = public as $$
declare v uuid := p_id;
begin
  if not gestion_colab_puede_seleccion() then raise exception 'No autorizado' using errcode='P0001'; end if;
  if p_etapa = 'contratado' then raise exception 'Para contratar usa el botón «Contratar».' using errcode='P0001'; end if;
  if p_hoja_vida_url is not null and btrim(p_hoja_vida_url) <> '' and p_hoja_vida_url !~* '^https://' then raise exception 'La hoja de vida debe ser un enlace que empiece por https://' using errcode='P0001'; end if;
  if v is null then
    insert into gestion_colab_candidatos(vacante_id, nombre, whatsapp, correo, origen, hoja_vida_url, etapa, nota_entrevista, fecha_entrevista, creado_por)
    values (p_vacante, btrim(p_nombre), nullif(btrim(p_whatsapp),''), nullif(btrim(p_correo),''), nullif(btrim(p_origen),''), nullif(btrim(p_hoja_vida_url),''), coalesce(p_etapa,'recibido'), p_nota, p_fecha_entrevista, auth.uid()) returning id into v;
  else
    if exists (select 1 from gestion_colab_candidatos where id = v and etapa = 'contratado') then raise exception 'Esta persona ya fue contratada.' using errcode='P0001'; end if;
    update gestion_colab_candidatos set vacante_id = p_vacante, nombre = btrim(p_nombre), whatsapp = nullif(btrim(p_whatsapp),''), correo = nullif(btrim(p_correo),''), origen = nullif(btrim(p_origen),''),
      hoja_vida_url = nullif(btrim(p_hoja_vida_url),''), etapa = coalesce(p_etapa, etapa), nota_entrevista = p_nota, fecha_entrevista = p_fecha_entrevista, actualizado_en = now() where id = v;
  end if;
  insert into gestion_colab_auditoria(user_id, accion, detalle) values (auth.uid(), 'candidato_guardar', jsonb_build_object('candidato', v, 'etapa', p_etapa));
  return v;
end $$;

-- Asegura los 12 puntos de la lista y devuelve la lista (solo administradora).
create or replace function public.gestion_colab_contratacion_lista(p_candidato uuid) returns setof public.gestion_colab_contratacion_items
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(fn_rol_actual()::text, ''::text) <> 'administrador' then raise exception 'No autorizado' using errcode='P0001'; end if;
  insert into gestion_colab_contratacion_items(candidato_id, item)
  select p_candidato, i from unnest(array['cedula','hoja_vida','certificados','examen_ingreso','afiliacion_eps','afiliacion_pension','afiliacion_arl','afiliacion_caja','cuenta_pago','contrato_firmado','autorizacion_datos','dotacion']) i
  where exists (select 1 from gestion_colab_candidatos where id = p_candidato) on conflict do nothing;
  return query select * from gestion_colab_contratacion_items where candidato_id = p_candidato;
end $$;

create or replace function public.gestion_colab_contratacion_item_set(p_candidato uuid, p_item text, p_estado text, p_fecha date default null, p_resultado text default null, p_nota text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(fn_rol_actual()::text, ''::text) <> 'administrador' then raise exception 'No autorizado' using errcode='P0001'; end if;
  if p_item <> 'examen_ingreso' and p_resultado is not null then raise exception 'El resultado solo aplica al examen de ingreso.' using errcode='P0001'; end if;
  insert into gestion_colab_contratacion_items(candidato_id, item, estado, fecha, resultado, nota, actualizado_por) values (p_candidato, p_item, p_estado, p_fecha, p_resultado, left(p_nota,300), auth.uid())
  on conflict (candidato_id, item) do update set estado = excluded.estado, fecha = excluded.fecha, resultado = excluded.resultado, nota = excluded.nota, actualizado_por = auth.uid(), actualizado_en = now();
  insert into gestion_colab_auditoria(user_id, accion, detalle) values (auth.uid(), 'contratacion_item', jsonb_build_object('candidato', p_candidato, 'item', p_item, 'estado', p_estado));
end $$;

-- Pasa a la persona seleccionada a una ficha de empleado que YA existe (sin duplicar) y abre su bienvenida si ya tiene cuenta.
create or replace function public.gestion_colab_contratar(p_candidato uuid, p_empleado uuid) returns text
language plpgsql security definer set search_path = public as $$
declare v_user uuid; v_n int;
begin
  if coalesce(fn_rol_actual()::text, ''::text) <> 'administrador' then raise exception 'No autorizado' using errcode='P0001'; end if;
  if not exists (select 1 from gestion_colab_candidatos where id = p_candidato and etapa = 'seleccionado') then raise exception 'La persona debe estar en la etapa «Seleccionado».' using errcode='P0001'; end if;
  select user_id into v_user from empleados where id = p_empleado and activo;
  if not found then raise exception 'La ficha de empleado no existe o está retirada.' using errcode='P0001'; end if;
  if exists (select 1 from gestion_colab_candidatos where empleado_id = p_empleado) then raise exception 'Esa ficha ya está conectada con otro candidato.' using errcode='P0001'; end if;
  update gestion_colab_candidatos set etapa = 'contratado', empleado_id = p_empleado, actualizado_en = now() where id = p_candidato;
  insert into gestion_colab_auditoria(user_id, accion, detalle) values (auth.uid(), 'contratar', jsonb_build_object('candidato', p_candidato, 'empleado', p_empleado));
  if v_user is not null then v_n := gestion_colab_onboarding_asignar(v_user); return 'bienvenida_asignada'; end if;
  return 'sin_cuenta';
end $$;

create or replace function public.gestion_colab_autorizacion_registrar(p_candidato uuid, p_empleado uuid, p_nombre text, p_documento text, p_version text, p_datos boolean, p_salud boolean, p_imagen boolean, p_firmada date, p_notas text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not gestion_colab_puede_seleccion() then raise exception 'No autorizado' using errcode='P0001'; end if;
  if p_candidato is null and p_empleado is null then raise exception 'Indica si es candidato o trabajador.' using errcode='P0001'; end if;
  insert into gestion_colab_autorizaciones_datos(candidato_id, empleado_id, nombre_persona, documento, version, acepta_datos, acepta_salud, acepta_imagen, firmada_en, recibido_por, notas)
  values (p_candidato, p_empleado, btrim(p_nombre), nullif(btrim(p_documento),''), p_version, p_datos, p_salud, p_imagen, p_firmada, auth.uid(), left(p_notas,300)) returning id into v;
  insert into gestion_colab_auditoria(user_id, accion, detalle) values (auth.uid(), 'autorizacion_datos', jsonb_build_object('id', v, 'version', p_version));
  return v;
end $$;

revoke all on function public.gestion_colab_puede_seleccion(), public.gestion_colab_candidato_guardar(uuid,uuid,text,text,text,text,text,text,text,date), public.gestion_colab_contratacion_lista(uuid), public.gestion_colab_contratacion_item_set(uuid,text,text,date,text,text), public.gestion_colab_contratar(uuid,uuid), public.gestion_colab_autorizacion_registrar(uuid,uuid,text,text,text,boolean,boolean,boolean,date,text) from public, anon;
grant execute on function public.gestion_colab_puede_seleccion(), public.gestion_colab_candidato_guardar(uuid,uuid,text,text,text,text,text,text,text,date), public.gestion_colab_contratacion_lista(uuid), public.gestion_colab_contratacion_item_set(uuid,text,text,date,text,text), public.gestion_colab_contratar(uuid,uuid), public.gestion_colab_autorizacion_registrar(uuid,uuid,text,text,text,boolean,boolean,boolean,date,text) to authenticated;
