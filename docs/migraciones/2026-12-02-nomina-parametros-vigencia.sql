-- Nómina · parámetros de horas y aportes con vigencia + interruptor de la exoneración del art. 114-1 (2-dic-2026). NO APLICADA hasta el sí de Sara/Jennifer.
-- Fuente: reglas-laborales-2026.md (Jennifer; divisor 210 confirmado por Oscar). Lo marcado «por confirmar» debe validarlo Oscar.
create table if not exists public.nomina_horas_vigencia (
  id uuid primary key default gen_random_uuid(),
  vigente_desde date not null, vigente_hasta date,
  divisor_hora numeric not null check (divisor_hora > 0), horas_semana_ref numeric not null default 42 check (horas_semana_ref > 0),
  factor_extra_diurna numeric not null, factor_extra_nocturna numeric not null,
  factor_extra_festiva_diurna numeric not null, factor_extra_festiva_nocturna numeric not null,
  recargo_nocturno numeric not null, recargo_dominical_festivo numeric not null,
  noche_desde time not null default '19:00', noche_hasta time not null default '06:00',
  max_extras_dia numeric not null default 2, max_extras_semana numeric not null default 12,
  fuente text, creado_en timestamptz not null default now(),
  check (vigente_hasta is null or vigente_hasta >= vigente_desde));
create table if not exists public.nomina_aportes_vigencia (
  id uuid primary key default gen_random_uuid(),
  vigente_desde date not null, vigente_hasta date,
  tarifa_salud_empleador numeric not null, tarifa_sena numeric not null, tarifa_icbf numeric not null,
  fuente text, creado_en timestamptz not null default now(),
  check (vigente_hasta is null or vigente_hasta >= vigente_desde));
create table if not exists public.nomina_exoneracion_114_1 (
  id int primary key default 1 check (id = 1),
  activa_desde date, activa_hasta date, nota text, actualizado_por uuid, actualizado_en timestamptz not null default now());
alter table public.nomina_horas_vigencia enable row level security;
alter table public.nomina_aportes_vigencia enable row level security;
alter table public.nomina_exoneracion_114_1 enable row level security;
create policy nom_hv_leer on public.nomina_horas_vigencia for select to authenticated using (coalesce(fn_rol_actual()::text, ''::text) in ('administrador','contador'));
create policy nom_av_leer on public.nomina_aportes_vigencia for select to authenticated using (coalesce(fn_rol_actual()::text, ''::text) in ('administrador','contador'));
create policy nom_ex_leer on public.nomina_exoneracion_114_1 for select to authenticated using (coalesce(fn_rol_actual()::text, ''::text) in ('administrador','contador'));
alter table public.liquidaciones_nomina add column if not exists aporte_sena_empleador numeric(14,2) not null default 0, add column if not exists aporte_icbf_empleador numeric(14,2) not null default 0;

-- Factores: extra diurna 1,25 · extra nocturna 1,75 · extras festivas = 1 + extra (25 % / 75 %) + recargo dominical/festivo (POR CONFIRMAR con Oscar que se combinan así).
insert into public.nomina_horas_vigencia(vigente_desde, vigente_hasta, divisor_hora, factor_extra_diurna, factor_extra_nocturna, factor_extra_festiva_diurna, factor_extra_festiva_nocturna, recargo_nocturno, recargo_dominical_festivo, fuente)
select * from (values
 (date '2026-01-01', date '2026-06-30', 210::numeric, 1.25::numeric, 1.75::numeric, 2.05::numeric, 2.55::numeric, 0.35::numeric, 0.80::numeric, 'Ley 2466/2025: dominical y festivo 80 % hasta el 30-jun-2026 (por confirmar)'),
 (date '2026-07-01', date '2027-06-30', 210, 1.25, 1.75, 2.15, 2.65, 0.35, 0.90, 'Reglas 2026 (Jennifer) y Oscar 2-dic: dominical y festivo 90 % hasta el 30-jun-2027; divisor 210'),
 (date '2027-07-01', null::date, 210, 1.25, 1.75, 2.25, 2.75, 0.35, 1.00, 'Reglas 2026: 100 % desde el 1-jul-2027')
) v(a,b,c,d,e,f,g,h,i,j) where not exists (select 1 from public.nomina_horas_vigencia);
insert into public.nomina_aportes_vigencia(vigente_desde, vigente_hasta, tarifa_salud_empleador, tarifa_sena, tarifa_icbf, fuente)
select date '2026-01-01', null::date, 0.085, 0.02, 0.03, 'Reglas 2026 (Jennifer): salud empleador 8,5 %, SENA 2 %, ICBF 3 % cuando NO hay exoneración' where not exists (select 1 from public.nomina_aportes_vigencia);
insert into public.nomina_exoneracion_114_1(id, nota) values (1, 'Apagada: se activa solo cuando Contabilidad confirme que hay 2 contratos laborales firmados (Jennifer, 2-dic-2026)') on conflict (id) do nothing;

create or replace function public.fn_nomina_param_horas(p_fecha date) returns public.nomina_horas_vigencia language plpgsql stable security definer set search_path = public as $$
declare r public.nomina_horas_vigencia;
begin
  select * into r from nomina_horas_vigencia where vigente_desde <= p_fecha and (vigente_hasta is null or vigente_hasta >= p_fecha) order by vigente_desde desc limit 1;
  if r.id is null then raise exception 'No hay parámetros de horas vigentes para el %.', p_fecha using errcode='P0001'; end if;
  return r;
end $$;
-- Aportes del empleador que dependen de la exoneración (salud, SENA, ICBF): 0 si la exoneración está activa en esa fecha.
create or replace function public.fn_nomina_aportes_vigente(p_fecha date) returns table(salud_empleador numeric, sena numeric, icbf numeric, exonerada boolean) language plpgsql stable security definer set search_path = public as $$
declare r public.nomina_aportes_vigencia; e public.nomina_exoneracion_114_1; v_exo boolean;
begin
  select * into r from nomina_aportes_vigencia where vigente_desde <= p_fecha and (vigente_hasta is null or vigente_hasta >= p_fecha) order by vigente_desde desc limit 1;
  if r.id is null then raise exception 'No hay tarifas de aportes vigentes para el %.', p_fecha using errcode='P0001'; end if;
  select * into e from nomina_exoneracion_114_1 where id = 1;
  v_exo := e.activa_desde is not null and e.activa_desde <= p_fecha and (e.activa_hasta is null or e.activa_hasta >= p_fecha);
  return query select case when v_exo then 0::numeric else r.tarifa_salud_empleador end, case when v_exo then 0::numeric else r.tarifa_sena end, case when v_exo then 0::numeric else r.tarifa_icbf end, v_exo;
end $$;
create or replace function public.fn_nomina_exoneracion_fijar(p_desde date, p_hasta date default null, p_nota text default null) returns void language plpgsql security definer set search_path = public as $$
begin
  if coalesce(fn_rol_actual()::text, ''::text) <> 'administrador' then raise exception 'No autorizado' using errcode='P0001'; end if;
  if p_hasta is not null and p_desde is not null and p_hasta < p_desde then raise exception 'La fecha final no puede ser anterior a la inicial.' using errcode='P0001'; end if;
  update nomina_exoneracion_114_1 set activa_desde = p_desde, activa_hasta = p_hasta, nota = left(coalesce(p_nota, case when p_desde is null then 'Apagada' else 'Activa desde ' || p_desde::text end), 300), actualizado_por = auth.uid(), actualizado_en = now() where id = 1;
  insert into gestion_colab_auditoria(user_id, accion, detalle) values (auth.uid(), 'exoneracion_114_1', jsonb_build_object('desde', p_desde, 'hasta', p_hasta));
end $$;
revoke all on function public.fn_nomina_param_horas(date), public.fn_nomina_aportes_vigente(date), public.fn_nomina_exoneracion_fijar(date,date,text) from public, anon;
grant execute on function public.fn_nomina_param_horas(date), public.fn_nomina_aportes_vigente(date), public.fn_nomina_exoneracion_fijar(date,date,text) to authenticated;

-- Las liquidaciones leen estos parámetros (se reescriben las 5 versiones de fn_liquidar_empleado_periodo con CREATE OR REPLACE; no se borra ninguna).
do $$
declare r record; d text; n int := 0;
begin
  for r in select p.oid from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'fn_liquidar_empleado_periodo' loop
    d := pg_get_functiondef(r.oid);
    if d !~ 'v_aporte_ccf := round' or d !~ 'v_params.tarifa_salud_empleador' then raise exception 'Versión inesperada de fn_liquidar_empleado_periodo; no se cambió nada.'; end if;
    d := replace(d, 'v_aporte_ccf numeric(14,2);', 'v_aporte_ccf numeric(14,2);' || chr(10) || '    v_aporte_sena numeric(14,2);' || chr(10) || '    v_aporte_icbf numeric(14,2);');
    d := replace(d, 'round(v_salario_devengado * v_params.tarifa_salud_empleador, 2)', 'round(v_salario_devengado * (select a.salud_empleador from public.fn_nomina_aportes_vigente(v_periodo.fecha_inicio) a), 2)');
    d := replace(d, 'v_aporte_ccf := round(v_salario_devengado * v_params.tarifa_ccf_empleador, 2);', 'v_aporte_ccf := round(v_salario_devengado * v_params.tarifa_ccf_empleador, 2);' || chr(10) || '    v_aporte_sena := round(v_salario_devengado * (select a.sena from public.fn_nomina_aportes_vigente(v_periodo.fecha_inicio) a), 2);' || chr(10) || '    v_aporte_icbf := round(v_salario_devengado * (select a.icbf from public.fn_nomina_aportes_vigente(v_periodo.fecha_inicio) a), 2);');
    d := replace(d, '+ v_aporte_arl + v_aporte_ccf', '+ v_aporte_arl + v_aporte_ccf + v_aporte_sena + v_aporte_icbf');
    d := replace(d, 'aporte_ccf_empleador,', 'aporte_ccf_empleador, aporte_sena_empleador, aporte_icbf_empleador,');
    d := replace(d, 'v_aporte_arl, v_aporte_ccf,', 'v_aporte_arl, v_aporte_ccf, v_aporte_sena, v_aporte_icbf,');
    if d ~ 'coalesce\(v_emp.horas_semana, 46\) \* 4.3333' then
      d := replace(d, 'v_emp.salario_basico / (coalesce(v_emp.horas_semana, 46) * 4.3333)', 'v_emp.salario_basico / (select h.divisor_hora * coalesce(v_emp.horas_semana, h.horas_semana_ref) / h.horas_semana_ref from public.fn_nomina_param_horas(v_periodo.fecha_inicio) h)');
      d := replace(d, 'v_valor_hora_ordinaria * 1.25 *', 'v_valor_hora_ordinaria * (select h.factor_extra_diurna from public.fn_nomina_param_horas(v_periodo.fecha_inicio) h) *');
      d := replace(d, 'v_valor_hora_ordinaria * 1.75 *', 'v_valor_hora_ordinaria * (select h.factor_extra_nocturna from public.fn_nomina_param_horas(v_periodo.fecha_inicio) h) *');
      d := replace(d, 'v_valor_hora_ordinaria * 2.00 *', 'v_valor_hora_ordinaria * (select h.factor_extra_festiva_diurna from public.fn_nomina_param_horas(v_periodo.fecha_inicio) h) *');
      d := replace(d, 'v_valor_hora_ordinaria * 2.50 *', 'v_valor_hora_ordinaria * (select h.factor_extra_festiva_nocturna from public.fn_nomina_param_horas(v_periodo.fecha_inicio) h) *');
    end if;
    execute d; n := n + 1;
  end loop;
  if n = 0 then raise exception 'No se encontró fn_liquidar_empleado_periodo.'; end if;
end $$;
