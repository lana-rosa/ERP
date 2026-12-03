# Entrar con Google en LAROVA (ERP) — 3-dic-2026 (sí de Jennifer)

**Qué hace:** botón «Iniciar sesión con Google» arriba del formulario de correo y contraseña (que sigue igual). Solo entra quien YA existe en LAROVA: tras volver de Google, `despuesDeLogin()` exige rol activo en `usuarios_roles` o ser tejedora; si no, `cerrarSesion()` y el mensaje «Esta cuenta de Google (correo) no tiene acceso a LAROVA. Pide acceso a la administración.» Si se desactiva a alguien en LAROVA, deja de entrar también por Google (mismo control). El cierre por inactividad (15 min) aplica igual. `sw.js` v122.

**Seguridad (probado 3-dic):** una cuenta nueva creada solo por Google no recibe rol: no hay triggers en `auth.users` que asignen roles; todas las tablas de `public` tienen RLS; con un usuario sin rol `fn_rol_actual()` = NULL y `usuarios_roles`, `empleados`, `terceros`, `bitacora_contable`, `pedidos_web`, `eventos_calendario` devuelven 0 filas (solo `web_textos`, contenido público de la web, es legible). La cuenta de Google queda creada en `auth.users` sin acceso (se puede limpiar a mano).
- **Vinculación:** si el correo de Google coincide con un usuario existente que entra con contraseña, Supabase enlaza ambas identidades al mismo usuario (correo verificado por Google): entra con el mismo rol.
- **No se desactiva el registro** del proyecto (la web de clientas lo usa). No se creó Auth hook «before user created»: bloquearía el enlace mágico de las clientas.
- **Recomendación a la administración:** cada colaboradora con verificación en dos pasos activa en su cuenta de Google.
- **Revertir:** en Supabase → Authentication → Sign In / Providers → Google → apagar «Enable». El botón mostrará error y todos entran con correo y contraseña como antes.

## ESTADO REAL (3-dic-2026): configurado y probado por Jennifer
Se **reutilizó el cliente OAuth de la tienda web** (ID `568048561335-…`), que ya estaba en Supabase. NO se reemplazó porque Supabase admite un solo cliente/secreto de Google por proyecto y la web (`cuenta.html`) lo usa. Se agregó la Redirect URL `https://larova.lanarosacrochet.com/erp/**` (`…/erp/` ya existía). Funciona. El proyecto «LAROVA» creado en Google Cloud (`larova-516613`, con su propio cliente) queda **sin usar** (se puede borrar). Mejora opcional: mostrar «Ingresando…» mientras se procesa el regreso de Google (hoy se ve un instante la pantalla de entrada).
Los pasos de abajo quedan solo como referencia por si algún día se separa el cliente de la web.

## Pasos de configuración originales (referencia; el secreto NUNCA se pega en el chat)
**A) Google Cloud** (console.cloud.google.com, con la cuenta de Google de la empresa)
1. Arriba, selector de proyectos → «Proyecto nuevo» → nombre **LAROVA** → Crear (o usa el que ya usa la Agenda de la web).
2. Menú ☰ → **APIs y servicios → Pantalla de consentimiento de OAuth** (o «Google Auth Platform → Branding»): tipo **Externo**; nombre de la app **LAROVA**; correo de asistencia el de Sara; dominio autorizado `lanarosacrochet.com`; correo de contacto del desarrollador. En permisos (Scopes / Acceso a los datos) deja solo los básicos: **openid, email, profile**. Al final, **Publicar la app** (pasar de «Prueba» a «En producción») para que cualquier colaboradora pueda entrar; con esos permisos básicos Google no pide verificación.
3. **Credenciales → Crear credenciales → ID de cliente de OAuth → Aplicación web**, nombre **LAROVA**.
   - *Orígenes autorizados de JavaScript:* `https://larova.lanarosacrochet.com` (y `https://lana-rosa-erp.pages.dev` si sigue activo).
   - *URI de redireccionamiento autorizados:* `https://ngjoognzvehwjtpqwrqe.supabase.co/auth/v1/callback`
   - Crear → copia el **ID de cliente** y el **Secreto del cliente**.

**B) Supabase** (proyecto del ERP/SO)
1. **Authentication → Sign In / Providers → Google** → activar **Enable** → pegar ID de cliente y Secreto → **Save**.
2. **Authentication → URL Configuration → Redirect URLs** → agregar `https://larova.lanarosacrochet.com/erp/` y `https://larova.lanarosacrochet.com/erp/**` (y la de pages.dev si sigue activa) → Save.

**Prueba:** entrar con una cuenta de Google que sea colaboradora (debe entrar al ERP) y con otra que no (debe salir el aviso de sin acceso). Falta: SO y CRM son otros repos con su propia pantalla de entrada (nota en su resumen).
