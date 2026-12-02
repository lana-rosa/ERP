-- Suscripción iCal de solo lectura (2-dic-2026). Aditiva: no cambia nada existente.
create table if not exists public.calendario_suscripciones (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  token_hash text not null unique,
  creado timestamptz not null default now(),
  ultimo_uso timestamptz,
  activo boolean not null default true,
  ventana_inicio timestamptz not null default now(),
  peticiones int not null default 0
);
create unique index if not exists calendario_suscripciones_un_activo on public.calendario_suscripciones (user_id) where activo;
alter table public.calendario_suscripciones enable row level security;
alter table public.calendario_suscripciones force row level security;
revoke all on public.calendario_suscripciones from anon, authenticated, public;

create or replace function public.fn_calendario_generar_enlace()
returns text language plpgsql security definer set search_path to 'public','pg_temp' as $f$
declare v_token text; v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'sin_sesion'; end if;
  if not (exists (select 1 from usuarios_roles r where r.user_id = v_uid and r.activo)
          or exists (select 1 from tejedoras_usuarios t where t.user_id = v_uid)) then
    raise exception 'cuenta_no_activa';
  end if;
  update calendario_suscripciones set activo = false where user_id = v_uid and activo;
  v_token := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  insert into calendario_suscripciones (user_id, token_hash) values (v_uid, encode(sha256(convert_to(v_token,'utf8')),'hex'));
  return v_token;
end $f$;

create or replace function public.fn_calendario_estado()
returns jsonb language sql security definer stable set search_path to 'public','pg_temp' as $f$
  select coalesce((select jsonb_build_object('activo', true, 'creado', creado, 'ultimo_uso', ultimo_uso)
                   from calendario_suscripciones where user_id = auth.uid() and activo), jsonb_build_object('activo', false));
$f$;

create or replace function public.fn_calendario_desactivar()
returns void language sql security definer set search_path to 'public','pg_temp' as $f$
  update calendario_suscripciones set activo = false where user_id = auth.uid() and activo;
$f$;

create or replace function public.fn_calendario_eventos_por_token(p_token text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp' as $f$
declare
  s calendario_suscripciones%rowtype; v_rol text; v_emp uuid; v_res jsonb := '[]'::jsonb;
  v_desde timestamptz := now() - interval '60 days'; v_hasta timestamptz := now() + interval '365 days';
begin
  if p_token is null or p_token !~ '^[0-9a-f]{64}$' then return null; end if;
  select * into s from calendario_suscripciones where token_hash = encode(sha256(convert_to(p_token,'utf8')),'hex') and activo;
  if not found then return null; end if;
  -- cuenta activa en este momento (si se desactiva o se retira, el enlace deja de servir)
  select r.rol::text into v_rol from usuarios_roles r where r.user_id = s.user_id and r.activo limit 1;
  select e.id into v_emp from empleados e where e.user_id = s.user_id and e.activo limit 1;
  if v_emp is null then select t.empleado_id into v_emp from tejedoras_usuarios t join empleados e on e.id = t.empleado_id and e.activo where t.user_id = s.user_id limit 1; end if;
  if v_rol is null and v_emp is null then return null; end if;
  -- tope: 30 peticiones por hora por enlace
  if now() - s.ventana_inicio > interval '1 hour' then
    update calendario_suscripciones set ventana_inicio = now(), peticiones = 1, ultimo_uso = now() where id = s.id;
  elsif s.peticiones >= 30 then
    return jsonb_build_object('limite', true);
  else
    update calendario_suscripciones set peticiones = peticiones + 1, ultimo_uso = now() where id = s.id;
  end if;

  -- eventos del equipo y capacitaciones (sin descripción)
  v_res := v_res || coalesce((select jsonb_agg(jsonb_build_object('uid','ev-'||ec.id,'titulo',ec.titulo,'inicio',ec.fecha_inicio,'fin',coalesce(ec.fecha_fin,ec.fecha_inicio + interval '1 hour'),'ubicacion',ec.ubicacion))
    from eventos_calendario ec where ec.tipo in ('reunion','capacitacion','junta','salida','otro') and ec.fecha_inicio between v_desde and v_hasta), '[]'::jsonb);
  if v_emp is not null then
    -- turnos propios
    v_res := v_res || coalesce((select jsonb_agg(jsonb_build_object('uid','tu-'||h.id,'titulo','Turno de trabajo',
        'inicio',(h.fecha + h.hora_inicio) at time zone 'America/Bogota','fin',(h.fecha + h.hora_fin) at time zone 'America/Bogota'))
      from horarios_personal h where h.empleado_id = v_emp and h.fecha between v_desde::date and v_hasta::date), '[]'::jsonb);
    -- vacaciones y permisos aprobados (sin motivo; calamidad se muestra como permiso)
    v_res := v_res || coalesce((select jsonb_agg(jsonb_build_object('uid','au-'||a.id,'titulo',case when a.tipo='vacaciones' then 'Vacaciones' else 'Permiso' end,
        'dia_inicio',a.fecha_inicio,'dia_fin',a.fecha_fin + 1))
      from solicitudes_ausencia a where a.empleado_id = v_emp and a.estado = 'aprobada' and a.fecha_fin >= v_desde::date and a.fecha_inicio <= v_hasta::date), '[]'::jsonb);
  end if;
  if v_rol in ('administrador','contador') then
    v_res := v_res || coalesce((select jsonb_agg(jsonb_build_object('uid','fe-'||f.event_id,'titulo','Fondo Emprender: '||coalesce(f.descripcion,f.tipo_entregable),'dia_inicio',f.fecha_limite,'dia_fin',f.fecha_limite + 1))
      from fe_compliance_calendar_events f where f.estado not in ('APROBADO','RECHAZADO') and f.fecha_limite between v_desde::date and v_hasta::date), '[]'::jsonb);
    v_res := v_res || coalesce((select jsonb_agg(jsonb_build_object('uid','ob-'||o.id,'titulo','Impuestos/obligación: '||o.nombre,'dia_inicio',o.fecha_vencimiento,'dia_fin',o.fecha_vencimiento + 1))
      from obligaciones_contador o where o.estado = 'pendiente' and o.fecha_vencimiento between v_desde::date and v_hasta::date), '[]'::jsonb);
  end if;
  return jsonb_build_object('eventos', v_res);
end $f$;

revoke execute on function public.fn_calendario_generar_enlace(), public.fn_calendario_estado(), public.fn_calendario_desactivar() from public, anon;
grant execute on function public.fn_calendario_generar_enlace(), public.fn_calendario_estado(), public.fn_calendario_desactivar() to authenticated;
revoke execute on function public.fn_calendario_eventos_por_token(text) from public, anon, authenticated;
grant execute on function public.fn_calendario_eventos_por_token(text) to service_role;
