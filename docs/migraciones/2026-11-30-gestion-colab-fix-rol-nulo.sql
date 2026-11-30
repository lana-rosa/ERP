-- CORRECCIÓN DE SEGURIDAD (30-nov): quien no tiene rol (tejedoras u otras cuentas) hacía que `fn_rol_actual() <> 'administrador'` diera NULO
-- y el candado no se activaba. Se cambia cada fn_rol_actual() por coalesce(fn_rol_actual()::text,'') en las funciones del módulo. Solo restringe.
do $$
declare r record; v_def text;
begin
  for r in select p.oid, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace
           and (p.proname like 'gestion_colab%' or p.proname like 'fn_so_acceso%')
           and pg_get_functiondef(p.oid) ~ 'fn_rol_actual\(\)' and pg_get_functiondef(p.oid) !~ 'coalesce\(fn_rol_actual' loop
    v_def := regexp_replace(pg_get_functiondef(r.oid), 'fn_rol_actual\(\)', 'coalesce(fn_rol_actual()::text, ''''::text)', 'g');
    execute v_def;
  end loop;
end $$;
