# Actividad del equipo (quién hace qué y a qué hora) — 3-dic-2026 (sí de Jennifer)

## Fase 1 (hecha en la base, migración `actividad_usuarios_fase1` + `…_search_path`)
- **Tabla `public.actividad_usuarios`:** id, cuando, user_id, nombre, rol, modulo, accion (crear/editar/anular/borrar/aprobar/exportar/ingresar/salir), tabla, registro_id, resumen, cambios (jsonb antes/después), origen, ip.
- **Solo se agrega:** triggers que impiden UPDATE, DELETE y TRUNCATE (ni la administradora). Solo la administradora la lee (RLS, `fn_rol_actual()='administrador'`); nadie inserta directo: escribe la función `interno.auditar_actividad()` (security definer, nunca frena la operación original; si falla, solo avisa).
- **Función reutilizable** `interno.auditar_actividad(modulo, columnas_sensibles_extra)`: guarda en «cambios» solo campos no sensibles; los sensibles (contraseña, token, secreto, clave, hash, documento, cuenta, salud, motivo, soporte, eps, teléfono, dirección, salario) quedan fuera y solo se anota «_campos_sensibles_modificados». Ignora cambios que solo tocan fechas de control.
- **Triggers activos (fase 1):** `usuarios_roles`, `permisos_modulos_usuario`, `roles_adicionales_usuario` (módulo «Usuarios y permisos») y `turnos_caja` (módulo «Caja»; excluye `observaciones`).
- **Probado con rollback:** crea filas con el actor correcto; teléfono no se guarda (solo se anota que cambió); update/delete/truncate bloqueados; otra persona ve 0 filas; sobrecarga ≈ 0,15 ms por operación; asesor de seguridad sin avisos nuevos.

## Fase 2 (hecha, migración `actividad_usuarios_fase2`, 46 triggers `auditar_actividad`)
- **Módulos y tablas anotadas:** Ventas (`ventas_pos`, `ventas_pos_pagos`, devoluciones, cambios de artículo, notas crédito/débito), Caja (`reportes_turno`, movimientos de caja, gastos), Inventario (movimientos, tomas, transferencias, producción), Compras y cartera, Pedidos (web y por canal, con pagos), DIAN (documentos electrónicos, servicios), Personal (empleados, ausencias), Nómina (liquidaciones, pagos, periodos, retiros, historial de salarios, préstamos, honorarios), Fondo Emprender (desembolsos, plan operativo, proyecto), Seguridad (códigos de autorización: sin el código), Documentos, Configuración (empresa, correo, cuentas bancarias), Clientes y proveedores, Precios.
- **Modo «solo evento» (`'*'`):** en tablas con datos sensibles (empleados, nómina, ausencias, terceros, documentos, bancos, pedidos) NO se guardan valores: solo quién, cuándo y qué campos cambiaron (`_campos_modificados`). Sin salarios, motivos, soportes, documentos de identidad ni datos de clientas.
- **Persona:** `auth.uid()`; si la escritura llega con la llave de servicio (Worker), se toma de la propia fila (`cajero_user_id`, `registrado_por`, `created_by`, `creado_por`, `subido_por`…) con origen «worker»; si no hay persona, «Sistema».
- **Probado con rollback:** salario no se guarda (solo «cargo, salario_basico» modificados); en `ventas_pos` el actor sale de `cajero_user_id` con origen worker; 46 triggers; sobrecarga ≈ 0,2 ms por operación; asesor sin avisos nuevos.
- **Límite:** si el Worker escribe sin dejar ninguna columna con la persona, aparecerá «Sistema» (se puede mejorar cuando Sara pase el usuario al Worker). `movimientos_inventario` anota solo cambios; el stock (`inventario_items`) no se audita por ser muy ruidoso, sus cambios salen en movimientos.

## Fase 3 (hecha, migración `actividad_usuarios_fase3_sesiones`, `sw.js` v123)
- **Hallazgo:** `auth.audit_log_entries` está VACÍA (este proyecto no guarda el registro de Auth en la base), así que no sirve para ingresos/salidas. En su lugar: triggers `actividad_sesion_ingreso` / `actividad_sesion_salida` sobre `auth.sessions` (función `public.fn_trg_actividad_sesion`, security definer, errores ignorados: nunca impiden un inicio de sesión; ejecutable por `supabase_auth_admin`).
- **Qué anota:** ingreso («Inició sesión con Google / correo y contraseña», IP y navegador) y salida («Cerró sesión o la sesión venció») SOLO de colaboradoras (usuarios_roles o tejedoras); las clientas de la web NO se anotan. Cubre ERP, SO y cualquier pantalla que use este proyecto de Supabase.
- **Registro propio de la aplicación:** `public.fn_registrar_actividad(accion, detalle, modulo)` (solo `ingresar`/`salir`/`exportar`, siempre a nombre de quien tiene la sesión). El cierre por inactividad lo usa («Sesión cerrada por inactividad (15 min)») en ERP, Marketing y Colaboradores.
- **Probado con rollback:** colaboradora → 1 ingreso con método, IP y navegador; cliente web → 0; salida → 1; RPC acepta salir y ignora acciones falsas; `supabase_auth_admin` tiene permiso de ejecutar. No se pudo simular el rol interno de Supabase (limitación del entorno).
- **Revertir:** `drop trigger actividad_sesion_ingreso on auth.sessions; drop trigger actividad_sesion_salida on auth.sessions;`
- **Límite:** «salir» también se anota cuando Supabase borra una sesión vencida o rotada; el motivo exacto solo se sabe cuando es por inactividad (lo manda la app).

## Fase 4 (pantalla, `sw.js` v124)
- Configuración → «🕵️ Actividad del equipo» (solo administradoras; botón `nav-actividad-equipo`). Pestañas: **Movimientos** (filtros persona, módulo, acción, fecha y hora desde/hasta en hora de Colombia; lista paginada de 25 con detalle desplegable; Excel de hasta 5.000 movimientos) y **Resumen del día** (por persona: primer ingreso, último movimiento, ingresos, acciones).
- Base (migración `actividad_usuarios_fase4_lectura`): `fn_actividad_filtros()` y `fn_actividad_resumen_dia(date)` (security definer; error si no es administradora). La lista lee `actividad_usuarios` directo (RLS solo administradora). Exportar a Excel queda anotado como acción «exportar».
- Ya hay datos reales: los ingresos de Jennifer y Sara de hoy aparecen desde la fase 3.

## Fase 5 (hecha)
- **Conservación 2 años:** `interno.depurar_actividad(2)` (única forma de borrar; deja anotado cuántos borró) con tarea `depurar-actividad-usuarios` (pg_cron, día 1 a las 08:20 UTC = 3:20 a. m. Colombia). Probado con rollback: borra lo de más de 2 años, conserva lo reciente, el borrado directo sigue bloqueado.
- **Aviso a las colaboradoras:** textos para la abogada y la autorización de datos en `docs/temas/actividad-aviso-colaboradoras.md` (borrador; pendiente de revisión legal y de coordinar con el Chat 9 Personal). Aviso en la pantalla de entrada: propuesto, no aplicado.

## Pendiente
- **Fase 2 (hecha, ver arriba):** triggers en ventas y pagos, anulaciones/devoluciones, inventario y ajustes, compras y gastos, pedidos, facturas DIAN, empleados y nómina (sin salarios), solicitudes de ausencia (sin motivo), Fondo Emprender, códigos de autorización (sin el código), documentos.
- **Fase 3:** ingresos y salidas desde `auth.audit_log_entries` + «cerrada por inactividad» / «entró con Google».
- **Fase 4:** pantalla «🕵️ Actividad del equipo» (filtros, resumen del día, Excel, paginado).
- **Fase 5:** conservación 2 años con depuración automática (la función usará `app.depurando_actividad`), y aviso a las colaboradoras (política de datos y reglamento interno, Ley 1581; texto para la abogada; coordinar con Personal).
