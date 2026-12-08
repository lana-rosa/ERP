-- 4-dic-2026 · Cotizaciones: textos editables del PDF, firma por usuaria y datos de quien solicita.
-- ADITIVA: 3 tablas nuevas; no toca `cotizaciones` (que escribe el Worker) ni ninguna otra tabla.

-- 1) Textos del PDF (una sola fila). Los edita la administradora desde Cotizaciones → ⚙️ Textos del PDF.
create table if not exists public.cotizacion_textos (
    id integer primary key default 1 check (id = 1),
    garantia text not null,
    formas_pago text not null,
    tiempos_entrega text not null,
    correo_empresa text,
    updated_at timestamptz not null default now(),
    updated_por uuid
);
insert into public.cotizacion_textos (id, garantia, formas_pago, tiempos_entrega, correo_empresa) values (
    1,
    'Los productos cuentan con garantía de fábrica por defectos de fabricación.',
    E'Efectivo.\nNequi o Bre-B a la llave 320 507 2801, a nombre de LANA ROSA CROCHET.\nTransferencia a la cuenta de Nequi 320 507 2801.\nTarjeta o Wompi.\nPedidos personalizados: anticipo del 50 % para iniciar.',
    E'Producto disponible: se despacha el siguiente día hábil.\nProducto bajo pedido o personalizado: 8 días hábiles de elaboración y se despacha el siguiente día hábil.\nA esto se suma el tiempo de la transportadora.',
    'ventas@lanarosacrochet.com'
) on conflict (id) do nothing;
alter table public.cotizacion_textos enable row level security;
create policy "Personal ve textos de cotización" on public.cotizacion_textos for select
    using (exists (select 1 from public.usuarios_roles ur where ur.user_id = auth.uid() and ur.activo = true));
create policy "Administradora edita textos de cotización" on public.cotizacion_textos for all
    using (public.fn_rol_actual() = 'administrador'::rol_usuario)
    with check (public.fn_rol_actual() = 'administrador'::rol_usuario);

-- 2) Firma de cada usuaria (privada: solo ella la ve y la cambia).
create table if not exists public.usuarios_firma (
    user_id uuid primary key references auth.users(id) on delete cascade,
    nombre text,
    cargo text,
    firma_imagen text check (firma_imagen is null or length(firma_imagen) <= 400000),
    updated_at timestamptz not null default now()
);
alter table public.usuarios_firma enable row level security;
create policy "Cada persona ve su firma" on public.usuarios_firma for select using (user_id = auth.uid());
create policy "Cada persona crea su firma" on public.usuarios_firma for insert with check (user_id = auth.uid());
create policy "Cada persona cambia su firma" on public.usuarios_firma for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Cada persona borra su firma" on public.usuarios_firma for delete using (user_id = auth.uid());

-- 3) Datos extra de cada cotización: quien solicita, quién firma y qué ítems son del inventario / bajo pedido.
create table if not exists public.cotizaciones_extra (
    cotizacion_id uuid primary key references public.cotizaciones(id) on delete cascade,
    solicitante_nombre text,
    solicitante_tipo_documento text check (solicitante_tipo_documento is null or solicitante_tipo_documento in ('CC', 'NIT', 'CE', 'PA', 'TI')),
    solicitante_numero_documento text,
    solicitante_direccion text,
    solicitante_ciudad text,
    solicitante_telefono text,
    solicitante_correo text,
    acepta_tratamiento_datos boolean not null default false,
    firma_nombre text,
    firma_cargo text,
    firma_imagen text check (firma_imagen is null or length(firma_imagen) <= 400000),
    items_meta jsonb not null default '[]'::jsonb,   -- [{indice, inventario_item_id, bajo_pedido}]
    creada_por uuid,
    created_at timestamptz not null default now()
);
alter table public.cotizaciones_extra enable row level security;
create policy "Personal ve datos extra de cotizaciones" on public.cotizaciones_extra for select
    using (exists (select 1 from public.usuarios_roles ur where ur.user_id = auth.uid() and ur.activo = true));
-- Sin política de escritura: se guarda solo con la función de abajo.

create or replace function public.fn_cotizacion_guardar_extra(p_cotizacion_id uuid, p_solicitante jsonb, p_firma jsonb, p_items_meta jsonb)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare v_reg uuid; v_acepta boolean; v_rol text;
begin
  v_rol := coalesce(public.fn_rol_actual()::text, '');
  if auth.uid() is not null and v_rol not in ('administrador', 'cajero') then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  select registrado_por into v_reg from public.cotizaciones where id = p_cotizacion_id;
  if not found then raise exception 'No encontré esa cotización.'; end if;
  if auth.uid() is not null and v_rol <> 'administrador' and v_reg is distinct from auth.uid() then
    raise exception 'Solo quien creó la cotización puede completar sus datos.' using errcode = '42501';
  end if;
  v_acepta := coalesce((p_solicitante->>'acepta_tratamiento_datos')::boolean, false);
  insert into public.cotizaciones_extra (
    cotizacion_id, solicitante_nombre, solicitante_tipo_documento, solicitante_numero_documento, solicitante_direccion,
    solicitante_ciudad, solicitante_telefono, solicitante_correo, acepta_tratamiento_datos,
    firma_nombre, firma_cargo, firma_imagen, items_meta, creada_por)
  values (
    p_cotizacion_id,
    nullif(trim(p_solicitante->>'nombre'), ''),
    -- Datos personales (documento, dirección, ciudad, correo) solo se guardan con autorización de tratamiento de datos.
    case when v_acepta then nullif(upper(trim(p_solicitante->>'tipo_documento')), '') end,
    case when v_acepta then nullif(trim(p_solicitante->>'numero_documento'), '') end,
    case when v_acepta then nullif(trim(p_solicitante->>'direccion'), '') end,
    case when v_acepta then nullif(trim(p_solicitante->>'ciudad'), '') end,
    nullif(trim(p_solicitante->>'telefono'), ''),
    case when v_acepta then nullif(trim(p_solicitante->>'correo'), '') end,
    v_acepta,
    nullif(trim(p_firma->>'nombre'), ''), nullif(trim(p_firma->>'cargo'), ''), nullif(p_firma->>'imagen', ''),
    coalesce(p_items_meta, '[]'::jsonb), auth.uid())
  on conflict (cotizacion_id) do update set
    solicitante_nombre = excluded.solicitante_nombre, solicitante_tipo_documento = excluded.solicitante_tipo_documento,
    solicitante_numero_documento = excluded.solicitante_numero_documento, solicitante_direccion = excluded.solicitante_direccion,
    solicitante_ciudad = excluded.solicitante_ciudad, solicitante_telefono = excluded.solicitante_telefono,
    solicitante_correo = excluded.solicitante_correo, acepta_tratamiento_datos = excluded.acepta_tratamiento_datos,
    firma_nombre = excluded.firma_nombre, firma_cargo = excluded.firma_cargo, firma_imagen = excluded.firma_imagen,
    items_meta = excluded.items_meta;
end $function$;

revoke execute on function public.fn_cotizacion_guardar_extra(uuid, jsonb, jsonb, jsonb) from public, anon;
grant execute on function public.fn_cotizacion_guardar_extra(uuid, jsonb, jsonb, jsonb) to authenticated, service_role;
