-- Consecuencia de 2026-12-02-nomina-parametros-vigencia.sql (NO APLICADA hasta el sí de Sara/Jennifer; toca nómina y contabilidad; avisar al Chat 7).
-- 1) fn_liquidar_nomina_periodo (liquida todo el período) usa los mismos parámetros que fn_liquidar_empleado_periodo (salud, SENA, ICBF con exoneración).
-- 2) fn_contabilizar_liquidacion_nomina suma SENA e ICBF a la cuenta 2370 (aportes y parafiscales) en vez de dejarlos como diferencia en 2505.
do $$
declare r record; d text;
begin
  for r in select p.oid from pg_proc p where p.pronamespace='public'::regnamespace and p.proname='fn_liquidar_nomina_periodo' loop
    d := pg_get_functiondef(r.oid);
    if d !~ 'v_aporte_ccf := round' or d !~ 'v_params.tarifa_salud_empleador' then raise exception 'Versión inesperada de fn_liquidar_nomina_periodo.'; end if;
    d := replace(d, 'v_aporte_ccf numeric(14,2);', 'v_aporte_ccf numeric(14,2);' || chr(10) || '    v_aporte_sena numeric(14,2);' || chr(10) || '    v_aporte_icbf numeric(14,2);');
    d := replace(d, 'round(v_salario_devengado * v_params.tarifa_salud_empleador, 2)', 'round(v_salario_devengado * (select a.salud_empleador from public.fn_nomina_aportes_vigente(v_periodo.fecha_inicio) a), 2)');
    d := replace(d, 'v_aporte_ccf := round(v_salario_devengado * v_params.tarifa_ccf_empleador, 2);', 'v_aporte_ccf := round(v_salario_devengado * v_params.tarifa_ccf_empleador, 2);' || chr(10) || '        v_aporte_sena := round(v_salario_devengado * (select a.sena from public.fn_nomina_aportes_vigente(v_periodo.fecha_inicio) a), 2);' || chr(10) || '        v_aporte_icbf := round(v_salario_devengado * (select a.icbf from public.fn_nomina_aportes_vigente(v_periodo.fecha_inicio) a), 2);');
    d := replace(d, '+ v_aporte_arl + v_aporte_ccf', '+ v_aporte_arl + v_aporte_ccf + v_aporte_sena + v_aporte_icbf');
    d := replace(d, 'aporte_ccf_empleador,', 'aporte_ccf_empleador, aporte_sena_empleador, aporte_icbf_empleador,');
    d := replace(d, 'v_aporte_arl, v_aporte_ccf,', 'v_aporte_arl, v_aporte_ccf, v_aporte_sena, v_aporte_icbf,');
    execute d;
  end loop;
  select pg_get_functiondef(p.oid) into d from pg_proc p where p.pronamespace='public'::regnamespace and p.proname='fn_contabilizar_liquidacion_nomina';
  if d !~ 'coalesce\(v_liq.aporte_ccf_empleador, 0\);' then raise exception 'Versión inesperada de fn_contabilizar_liquidacion_nomina.'; end if;
  d := replace(d, '+ coalesce(v_liq.aporte_arl_empleador, 0) + coalesce(v_liq.aporte_ccf_empleador, 0);', '+ coalesce(v_liq.aporte_arl_empleador, 0) + coalesce(v_liq.aporte_ccf_empleador, 0)' || chr(10) || '               + coalesce(v_liq.aporte_sena_empleador, 0) + coalesce(v_liq.aporte_icbf_empleador, 0);');
  execute d;
end $$;
