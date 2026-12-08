-- Carpetas del Fondo en Drive (solo enlaces). Los enlaces NO se guardan aquí (repositorio público):
-- se cargaron directo en la tabla y la administradora los cambia en Fondo Emprender → Carpetas en Drive.
-- Claves: raiz, act_1, act_90, act_91, act_93, act_96, act_97, act_98, act_99, nomina_total, produccion_total,
-- ventas_totales, cotizaciones, mes_historico, mes_AAAA-MM (carpeta del mes dentro de 98 Contabilidad).
create table if not exists public.fe_carpetas_drive (
  clave text primary key, titulo text not null, url text, orden int not null default 0,
  activo boolean not null default true, updated_at timestamptz not null default now());
alter table public.fe_carpetas_drive enable row level security;
revoke all on public.fe_carpetas_drive from anon, authenticated;
-- fn_fe_carpetas_listar(): admin/contador (fn_fondo_permiso). fn_fe_carpeta_guardar(clave, url, titulo): solo administrador;
-- valida que el enlace empiece por https://drive.google.com/ o https://docs.google.com/.
