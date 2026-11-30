# Accesos del SO por proceso: vencimiento y MFA para externos — PROPUESTA (30-nov-2026, sin aplicar)
> Contexto: el SO leyó `permisos_modulos_usuario` con claves `so-proceso-<CÓDIGO>` (21 procesos). El ERP ya los ofrece en «Permisos personalizados» (grupo «Sistema Operativo»). Aquí, lo que falta para personas **externas** (contador, abogada, auditores). **Nada de esto está aplicado.**

## 1. Fecha de vencimiento
- **Problema:** `permisos_modulos_usuario` no tiene fecha. Y el guardado de permisos del ERP lo hace el Worker (no editable): **borra todas las filas de la persona y las vuelve a escribir**, así que una columna nueva en esa tabla se perdería en cada guardado.
- **Propuesta:** tabla aparte `so_acceso_vencimiento(user_id, clave, vence_en)` (aditiva, con seguridad por fila) que **solo escribe una función** `fn_so_acceso_fijar_vencimiento` (solo administradora, con bitácora). El SO ajusta `fn_puede_ver_proceso` para que un permiso con vencimiento pasado **no cuente** (un cambio de una línea de su lado, con reversa).
- **Pantalla (ERP):** junto a cada proceso marcado, un campo «vence el…» opcional; aviso en el Centro de cumplimiento 30 días antes («Se acerca el vencimiento del acceso de…»).
- **Esfuerzo:** medio (1 migración aditiva + cambio del SO + 1 pantalla), ≈ 50–70 mil tokens. Pide el sí de Jennifer en la migración y coordinar con el chat del SO.

## 2. MFA (segundo factor) para externos
- **Opción recomendada:** MFA por **app autenticadora (TOTP)** de Supabase Auth. Pasos: (a) pantalla de inscripción (QR) para la persona externa; (b) exigir nivel `aal2` en la lectura del SO **solo para las cuentas marcadas como externas** (política que revisa `auth.jwt()->>'aal'`); (c) marcar «externa» con un campo nuevo (función admin). Hay que **confirmar en el plan de Supabase** que TOTP está incluido y probar con una cuenta de prueba antes de exigirlo a alguien real.
- **Riesgo:** si exigimos MFA y alguien no lo inscribió, queda sin acceso: por eso se activa **por cuenta**, después de que se inscriba, no en bloque.
- **Alternativa mínima:** sin MFA, solo vencimiento corto (30–90 días) + revisión mensual de accesos externos desde el Centro de cumplimiento.
- **Esfuerzo:** alto (pantalla de inscripción, políticas y pruebas), ≈ 80–120 mil tokens.

## 3. Decisiones para Jennifer
¿Aprobar el vencimiento (medio) primero y dejar MFA para después de confirmar el plan de Supabase? Si sí, preparo la migración con prueba en rollback.
