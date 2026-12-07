# Contraseñas seguras y guardar contraseña en Chrome — 3-dic-2026 (sí de Jennifer: 12 caracteres)

**Regla:** 12 o más caracteres, con minúscula, mayúscula, número y símbolo. Aplica a crear/cambiar contraseña (crear usuario, resetear, Mi perfil, recuperación).

## Servidor (lo hace cumplir de verdad) — lo activa Jennifer o Sara en el panel
Supabase → proyecto `ngjoognzvehwjtpqwrqe` → Authentication → Sign In / Providers → Email → **Password requirements**: «Lowercase, uppercase letters, digits and symbols» y **longitud mínima 12**. Opcional (si el plan lo permite): activar «Prevent use of leaked passwords». Afecta al ERP, CRM y SO (misma base); la web de clientas no (entra con enlace por correo). No toca las contraseñas actuales.

## Pantalla (`index.html`, `sw.js` v120)
- Requisitos con ✓ en vivo (`requisitosClave`, `enlazarRequisitosClave`), botón mostrar/ocultar, botón «Generar segura» al crear usuario y sugerencia al resetear.
- Mensajes en español si el servidor rechaza (`mensajeRechazoClave`: débil, filtrada, igual a la anterior).
- Chrome: la entrada es un `<form>` real (`autocomplete="username"` / `current-password`), más `PasswordCredential.store` tras entrar; los campos de crear/cambiar usan `autocomplete="new-password"` (Chrome ofrece «Usar contraseña segura»). `colaboradores.html` y `marketing.html` no tienen formularios de contraseña.
- Falta: probar en Chrome real (computador y Android); pedir cambio de contraseña en el próximo ingreso (pendiente de implementar).

## Cierre por inactividad — 3-dic-2026 (sí de Jennifer)
- `inactividad.js` (compartido por ERP, `marketing.html` y `colaboradores.html`; se copia en `scripts/build-larova.sh` y en el caché de `sw.js` v121): 15 min sin ratón/teclado/toque/scroll → aviso de 60 s «¿Sigues ahí?» con «Seguir conectada» → cierra sesión y vuelve a la entrada. La actividad cuenta entre pestañas (`localStorage`) y se mide con la hora real al volver a una pestaña dormida.
- Caja: no se borra nada. Si hay ventas sin enviar (`lanaRosa_ventasPendientesOffline`), intenta enviarlas; si siguen pendientes, el aviso lo dice y espera hasta 5 min más antes de cerrar; las que queden se envían al volver a entrar. El turno de caja sigue abierto.
- Servidor: el «inactivity timeout» de Supabase (Auth → Sessions) es de plan Pro: opcional para Jennifer. SO y CRM (otros repos): dejar la nota en su resumen para que usen el mismo `inactividad.js`.
- 3-dic: Jennifer activó «Password requirements» (12+, minúscula, mayúscula, número, símbolo) en el proyecto ERP/SO; falta el proyecto del CRM.

## 3-dic-2026 — Prueba real de recuperación de contraseña (Jennifer)
Probada con correo real: llegó el correo, el enlace abrió `larova.lanarosacrochet.com/erp/` con «Crea tu nueva contraseña», guardó y entró con la nueva. Hallazgo: con una contraseña sin símbolo el mensaje era poco visible → arreglado (PR 315: marca en rojo lo que falta). La función de borde `recuperar-clave` y el cierre del EXECUTE público de `fn_correo_es_colaborador` quedan comprobados de punta a punta.

## 7-dic-2026 — Ajustes al cierre por inactividad: cronómetro, caja y bloqueo de pantalla (sí de Jennifer)
- **No cierra por inactividad** mientras haya (a) un turno de caja abierto en ese equipo (`turnoActivoActual`) o (b) un cronómetro de «Mi producción» corriendo con menos de 12 h (`cronometroProduccionCorriendo`). Si cualquiera termina, el reloj de 15 min vuelve a empezar de cero. `inactividad.js` recibe `bloqueaCierre()` y `cadaSegundo()`.
- **«🔒 Bloquear»** (visible solo con turno abierto: barra del hub y menú lateral): tapa todo (`#bloqueoPantalla`, el resto queda `inert`), no cierra el turno ni toca el carrito ni la cola de ventas sin internet. Se desbloquea con la **contraseña** de la misma persona (re-autentica con `signInWithPassword`; 5 intentos fallidos → espera de 30 s). Sigue bloqueada tras recargar o en otras pestañas (`localStorage larova_pantalla_bloqueada`). «¿Eres otra persona?» cierra la sesión de quien bloqueó, con aviso y registro.
- **Cierre al cerrar el turno:** `programarCierreSesionTrasTurno()` (aviso de 60 s con «Cerrar sesión ahora» / «Quedarme 2 min más») se llama al final de `cerrarTurno()` y también al recibir el evento `lanarosa:turno-cerrado` ({turno_id, cajera}) que dispara el chat de Ventas al enviar el cierre firmado.
- **Actividad del equipo:** migración `actividad_usuarios_bloqueo_pantalla` (acciones `bloquear` y `desbloquear`; `fn_registrar_actividad` las acepta). Se anotan «Pantalla bloqueada», «Pantalla desbloqueada» y «Sesión cerrada al cerrar el turno».
- **Límite:** desbloquear con el código de autorización NO está hecho: ese código lo valida solo el Worker (no hay función pública para comprobarlo). Cada desbloqueo deja además un «Inició sesión» (por la re-autenticación). `sw.js` v141.
