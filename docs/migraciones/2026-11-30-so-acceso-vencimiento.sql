-- Vencimiento de accesos del SO por proceso (aditiva). El guardado de permisos del Worker borra y reescribe permisos_modulos_usuario,
-- por eso la fecha vive en una tabla aparte que solo escribe una función de administradora.
create table if not exists public.so_acceso_vencimiento (
  user_id uuid not null, clave text not null check (clave like 'so-proceso-%'), vence_en date not null,
  fijado_por uuid, fijado_en timestamptz not null default now(), primary key (user_id, clave));
alter table public.so_acceso_vencimiento enable row level security;
create policy so_venc_leer on public.so_acceso_vencimiento for select to authenticated using (fn_rol_actual() = 'administrador');

create or replace function public.fn_so_acceso_fijar_vencimiento(p_user uuid, p_clave text, p_vence date) returns void
language plpgsql security definer set search_path = public as $$
begin
  if fn_rol_actual() <> 'administrador' then raise exception 'No autorizado' using errcode='P0001'; end if;
  if p_clave not like 'so-proceso-%' then raise exception 'Clave no válida' using errcode='P0001'; end if;
  if p_vence is null then delete from so_acceso_vencimiento where user_id = p_user and clave = p_clave;
  else insert into so_acceso_vencimiento(user_id, clave, vence_en, fijado_por) values (p_user, p_clave, p_vence, auth.uid())
       on conflict (user_id, clave) do update set vence_en = excluded.vence_en, fijado_por = auth.uid(), fijado_en = now(); end if;
  insert into gestion_colab_auditoria(user_id, accion, detalle) values (auth.uid(), 'so_acceso_vencimiento', jsonb_build_object('para', p_user, 'clave', p_clave, 'vence', p_vence));
end $$;

-- Para que el SO la use dentro de fn_puede_ver_proceso: `and public.fn_so_acceso_vigente(pm.user_id, pm.modulo_clave)`
create or replace function public.fn_so_acceso_vigente(p_user uuid, p_clave text) returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (select 1 from so_acceso_vencimiento v where v.user_id = p_user and v.clave = p_clave and v.vence_en < current_date) $$;

revoke all on function public.fn_so_acceso_fijar_vencimiento(uuid,text,date), public.fn_so_acceso_vigente(uuid,text) from public, anon;
grant execute on function public.fn_so_acceso_fijar_vencimiento(uuid,text,date), public.fn_so_acceso_vigente(uuid,text) to authenticated;
