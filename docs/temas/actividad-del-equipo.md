# Actividad del equipo (quién hace qué y a qué hora) — 3-dic-2026 (sí de Jennifer)

## Fase 1 (hecha en la base, migración `actividad_usuarios_fase1` + `…_search_path`)
- **Tabla `public.actividad_usuarios`:** id, cuando, user_id, nombre, rol, modulo, accion (crear/editar/anular/borrar/aprobar/exportar/ingresar/salir), tabla, registro_id, resumen, cambios (jsonb antes/después), origen, ip.
- **Solo se agrega:** triggers que impiden UPDATE, DELETE y TRUNCATE (ni la administradora). Solo la administradora la lee (RLS, `fn_rol_actual()='administrador'`); nadie inserta directo: escribe la función `interno.auditar_actividad()` (security definer, nunca frena la operación original; si falla, solo avisa).
- **Función reutilizable** `interno.auditar_actividad(modulo, columnas_sensibles_extra)`: guarda en «cambios» solo campos no sensibles; los sensibles (contraseña, token, secreto, clave, hash, documento, cuenta, salud, motivo, soporte, eps, teléfono, dirección, salario) quedan fuera y solo se anota «_campos_sensibles_modificados». Ignora cambios que solo tocan fechas de control.
- **Triggers activos (fase 1):** `usuarios_roles`, `permisos_modulos_usuario`, `roles_adicionales_usuario` (módulo «Usuarios y permisos») y `turnos_caja` (módulo «Caja»; excluye `observaciones`).
- **Probado con rollback:** crea filas con el actor correcto; teléfono no se guarda (solo se anota que cambió); update/delete/truncate bloqueados; otra persona ve 0 filas; sobrecarga ≈ 0,15 ms por operación; asesor de seguridad sin avisos nuevos.

## Pendiente
- **Fase 2:** triggers en ventas y pagos, anulaciones/devoluciones, inventario y ajustes, compras y gastos, pedidos, facturas DIAN, empleados y nómina (sin salarios), solicitudes de ausencia (sin motivo), Fondo Emprender, códigos de autorización (sin el código), documentos.
- **Fase 3:** ingresos y salidas desde `auth.audit_log_entries` + «cerrada por inactividad» / «entró con Google».
- **Fase 4:** pantalla «🕵️ Actividad del equipo» (filtros, resumen del día, Excel, paginado).
- **Fase 5:** conservación 2 años con depuración automática (la función usará `app.depurando_actividad`), y aviso a las colaboradoras (política de datos y reglamento interno, Ley 1581; texto para la abogada; coordinar con Personal).
