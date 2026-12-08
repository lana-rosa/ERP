-- Restaurar desde el respaldo .json, dentro de la base (sin pasar por el Worker).
-- Propuesta 8-dic-2026 (chat ERP Menú/Interfaz). Solo trae de vuelta filas que falten:
-- nunca cambia ni borra lo que ya existe (ON CONFLICT DO NOTHING).
-- p_aplicar = false -> solo cuenta lo que volvería (ensayo, se deshace).
-- p_aplicar = true  -> restaura; si una sola tabla falla, se deshace TODO.
-- Los disparadores se apagan durante la restauración (session_replication_role = replica)
-- para que no se envíen correos/mensajes, ni se generen consecutivos o reportes otra vez.
-- Se deja UNA fila en «Actividad del equipo» con el resumen.

create or replace function interno.restaurar_respaldo(p_datos jsonb, p_aplicar boolean default false)
returns jsonb
language plpgsql
volatile security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  tablas text[] := array['centros_costo','plan_cuentas_puc','categorias_inventario','categorias_activo_fijo_referencia','fe_catalogo_plazos','fe_catalogo_rubros','fe_festivos_co','configuracion_empresa','configuracion_sistema','configuracion_alertas','parametros_fidelizacion','parametros_nomina','tarifas_envio_ciudad','roles_personalizados','permisos_default_rol_personalizado','fe_reglas_cotizacion','usuarios_roles','roles_adicionales_usuario','permisos_modulos_usuario','terceros','listas_precios','cajas_departamentales','empleados','inventario_items','documentos_empresa','perfil_empresa','fondo_emprender_proyecto','fe_indicadores','fe_plan_operativo_conceptos','listas_precios_items','cotizaciones','ordenes_compra','activos_fijos','depreciacion_activos_fijos','periodos_nomina','asientos_diarios','turnos_caja','ventas_pos','pedidos_canal_venta','ventas_academia','gastos_departamentales','prestamos_empleado','historial_salarios','beneficiarios_empleado','documentos_empleado','registro_horas_empleado','movimientos_extracto_bancario','movimientos_puntos_fidelizacion','metas_academia','eventos_calendario','tareas_personales_calendario','calendario_autorizados','presupuestos_departamento','codigos_descuento','codigos_autorizacion_supervisor','radicados_kit','tomas_inventario','solicitudes_material','solicitudes_insumo_tienda','fe_compliance_calendar_events','fe_document_validations','fe_budget_commitments','revisiones_contables','cierres_contables','apuntes_contables','cuentas_por_cobrar_pagar','notas_credito_debito','ventas_pos_detalle','ventas_pos_pagos','envios','devoluciones_venta','cambios_articulo_venta','liquidaciones_nomina','pagos_nomina','liquidaciones_retiro','retiros_propietario','movimientos_inventario','transferencias_stock','transferencias_internas','movimientos_caja_departamental','reportes_turno','solicitudes_elaboracion_taller','consumo_material_kit','consumo_material_pedido','tomas_inventario_detalle','ventas_internas_departamentos','ventas_internas_detalle','abonos_cuenta_pendiente'];
  t text; filas jsonb; cols text; n bigint;
  total bigint := 0; detalle jsonb := '{}'::jsonb; errores jsonb := '{}'::jsonb; res jsonb;
  quien uuid := auth.uid();
begin
  if public.fn_rol_actual() is distinct from 'administrador'::public.rol_usuario then
    raise exception 'Solo la administradora puede restaurar.' using errcode = '42501';
  end if;
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'El archivo no trae datos de respaldo.' using errcode = '22023';
  end if;

  begin  -- bloque que se deshace en el ensayo o si algo falla
    set local session_replication_role = replica;
    foreach t in array tablas loop
      filas := p_datos -> t;
      if to_regclass('public.' || t) is null or filas is null
         or jsonb_typeof(filas) <> 'array' or jsonb_array_length(filas) = 0 then
        continue;
      end if;
      -- solo columnas que existen hoy, que no son calculadas y que vienen en el archivo
      select string_agg(quote_ident(a.attname), ',' order by a.attnum) into cols
      from pg_attribute a
      where a.attrelid = ('public.' || t)::regclass and a.attnum > 0 and not a.attisdropped
        and a.attgenerated = '' and (filas -> 0) ? a.attname;
      if cols is null then continue; end if;
      begin
        execute format('insert into public.%I (%s) overriding system value select %s from jsonb_populate_recordset(null::public.%I, $1) on conflict do nothing',
                       t, cols, cols, t) using filas;
        get diagnostics n = row_count;
        if n > 0 then detalle := detalle || jsonb_build_object(t, n); total := total + n; end if;
      exception when others then
        errores := errores || jsonb_build_object(t, sqlerrm);
      end;
    end loop;
    set local session_replication_role = origin;

    res := jsonb_build_object('aplicado', p_aplicar and errores = '{}'::jsonb, 'total', total,
                              'detalle', detalle, 'errores', errores);
    if not p_aplicar or errores <> '{}'::jsonb then
      raise exception using errcode = 'LR001', message = 'deshacer';
    end if;
  exception when sqlstate 'LR001' then
    set local session_replication_role = origin;
    return res;
  end;

  insert into public.actividad_usuarios (user_id, nombre, rol, modulo, accion, tabla, resumen, cambios, origen)
  values (quien, (select nombre_completo from public.usuarios_roles where user_id = quien limit 1), 'administrador',
          'Respaldo', 'crear', null,
          'Restauró ' || total || ' fila(s) desde el respaldo ' || coalesce(p_datos ->> '_generado_en', ''),
          jsonb_build_object('filas_por_tabla', detalle), 'web');
  return res;
end
$function$;

create or replace function public.fn_restaurar_respaldo(p_datos jsonb, p_aplicar boolean default false)
returns jsonb
language sql
volatile
set search_path to 'public', 'pg_temp'
as $$ select interno.restaurar_respaldo(p_datos, p_aplicar) $$;

revoke all on function interno.restaurar_respaldo(jsonb, boolean) from public, anon;
revoke all on function public.fn_restaurar_respaldo(jsonb, boolean) from public, anon;
grant execute on function interno.restaurar_respaldo(jsonb, boolean) to authenticated;
grant execute on function public.fn_restaurar_respaldo(jsonb, boolean) to authenticated;
