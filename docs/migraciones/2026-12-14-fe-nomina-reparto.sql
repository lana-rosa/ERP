-- Reparto de la nómina del Fondo: parte del Fondo (Bancolombia) y parte de Lana Rosa (Nequi), por mes y cargo.
-- El total del Fondo no puede pasar del rubro del plan (actividad 18, cronograma_meses). Solo la administradora guarda.
create table if not exists public.fe_nomina_reparto (
  mes int not null check (mes between 1 and 12),
  cargo text not null check (cargo in ('sara','jennifer','manuela','contadora')),
  valor_fondo numeric not null default 0 check (valor_fondo >= 0),
  valor_propio numeric not null default 0 check (valor_propio >= 0),
  nota text, updated_at timestamptz not null default now(),
  primary key (mes, cargo));
-- RLS activado, sin acceso directo; funciones fn_fe_nomina_reparto(p_mes) (administradora/contador; sugiere Sara $1.750.905 y el resto
-- por igual entre Jennifer y Manuela si no hay nada guardado) y fn_fe_nomina_reparto_guardar(p_mes, p_filas jsonb) (rechaza si el Fondo se pasa del rubro).
