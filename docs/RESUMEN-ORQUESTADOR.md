# Resumen del Orquestador ERP (16-nov-2026)
Detalle por tema en `docs/temas/`; pendientes en `docs/PENDIENTES.md`. Equipo: Sara y Jennifer (administradoras), Manuela (Líder de Tienda), Hernando (contador, prestación de servicios).

**⚠️ 18-dic: la inauguración del 26-dic se aplazó sin fecha nueva; lo que dependía del 26 o 28-dic (inauguración, provisión, MFA desde el 28, días sin tocar la base 25-26) queda en espera hasta que Jennifer anuncie la fecha; el ensayo de caja con Manuela puede seguir.**

## ⚠️ Aviso para TODOS los chats del ERP (Orquestador general, 30-nov-2026)
Jennifer corrió la **inauguración de la tienda física al SÁBADO 26-dic-2026, 2:00–6:00 p. m.**; horario normal desde el **lunes 28-dic**. Cambios: 1) los días sin tocar la base pasan del 12–13-dic al **viernes 25 y sábado 26-dic** (los sábados de 9 a. m. a 7 p. m. siguen igual); 2) el ensayo de caja con Manuela puede hacerse **hasta el 23-dic**; 3) la provisión y todo lo que «espera la inauguración» apunta ahora al **26-dic**; 4) MFA y demás «desde el 14-dic» pasan al **28-dic**. Donde este archivo o `PENDIENTES.md` diga 13-dic o 14-dic, léase 26-dic o 28-dic: cada chat corrige su sección.

## Chats del ERP y estado
- **1 Ventas (19-dic):** publicados cierre de caja (firmado en el sistema, bancos→Nequi, acceso directo), cotizaciones, nequi/Bre-B, sin internet y anular→caja; turnos viejos cuadrados y POS-14 ajustado (8-dic). **Ensayo de Manuela sin hacer** (inauguración aplazada); pedidos 588/589 por verificar.
  Pregunta abierta a Jennifer: «¿Metió alguien un valor a mano en el saldo de la caja departamental Tienda el 7-ago-2026 (+$95.000 sin movimiento)?». Detalle: `docs/PENDIENTES.md` (Chat 1) y `docs/temas/ventas-pos.md`.
- **2 Pedidos (listo para archivar, 28-nov):** anticipos, recibos, OP por línea, editar cliente/domicilio, cambiar fecha de entrega y pago manual de pedidos web (#107–#167).
  Abiertos (detalle en PENDIENTES, Chat 2): Nequi/Bre-B bloqueados hasta que el chat 7 asigne cuenta (decide la dueña); probar cobro con el Worker real; texto de la abogada para anticipos; tablero de cumplimiento (si la dueña lo quiere).
- **3 Compras SENA (19-dic, chat renovado → «Compras SENA 2»):** publicado y probado: lista de chequeo de avances (+ autoempleo de Sara), carpetas de Drive como enlaces, reparto de la nómina Fondo/recursos propios, pago al proveedor el día siguiente (fecha límite automática + «Listo para pagar»), inventario al corte en 3 grupos; acta de la visita 1 resumida y calendario ajustado.
  Falta: cotizaciones NUEVAS (ninguna aprobada, Miratex incluida; ¿redacto el mensaje a proveedores?), mercancía 1435 sale en $0, «día siguiente» calendario o hábil (Jennifer), compartir carpetas con Ana Marcela, contador $600.000 vs $350.000 y meses de empleos (interventora). Detalle: `docs/temas/compras-sena.md` y `docs/PENDIENTES.md`.
- **4 DIAN (26-dic, renovado a «Facturación DIAN 2»; antes 8-dic):** resolución LRCT registrada; editar cliente solo sin factura (#124/#126); auditoría software propio A–F (`docs/auditoria-dian-software-propio.md`); contingencia 48 h; política de cambios en la factura.
  Hecho después: ruta decidida (gratuita; LAROVA en paralelo, 8-dic); botón «El sistema volvió» publicado (#380); plan LAROVA en borrador (`docs/plan-larova-dian.md`, espera el sí).
  Falta: **emitir 9 facturas ($831.500) y registrarlas (0 registradas)**: tabla lista el 20-dic en `docs/facturas-9-para-revisar.md`, espera el sí de Jennifer; vigencia de la resolución (mirar en el portal; quedan los 100.000 números); documento soporte y 1.er respaldo.
- **5 Impuestos / 7 Contabilidad:** 22 preguntas para el contador publicadas (28-nov: sin enviar aún; esperan al contador Oscar: UVT 2026, tarifas SIMPLE, ICA, renta 2027, exógena). Provisión en espera de la inauguración. Chat 5 listo para archivar; arranque en `docs/temas/impuestos-prevision.md`. Chat 7 (24-nov): puntos 1, 2, 3, 7 y 10 de la reunión hechos; Asistente financiero activo (falta revisión de abogada/contador); Davivienda creada en el ERP; pendientes en `docs/PENDIENTES.md` (Chat 7).
- **6 Producción:** tejedora en la orden, imágenes, insumos automáticos, enlace de patrones Telegram (#111). Espera Excel de patrones (exportación de Telegram en curso, ordenar con Cowork).
- **8 Menú (24-nov):** inicio por módulos, menú plegable y celular compacto, app instalable LAROVA, `larova.lanarosacrochet.com` activo (/erp, /gestion, /CRM), Marketing en LAROVA (colores, filtro, Resultados), recuperación de contraseña (solo colaboradores, 3 por hora), correo de Sara corregido, respaldo mejorado. Pendiente: función de borde de recuperación (sí de Sara), textos de Rosina, privatizar el repo, MFA desde el 14-dic.
- **9 Personal:** ficha, turnos/asistencia, permisos de Manuela, privacidad de horas, vacaciones (#133–#139). En revisión: cruce asistencia ↔ turno de caja.

## Decisiones vigentes
Publicar sin preguntar salvo ventas/caja, dinero, DIAN/impuestos o borrar datos. Nómina electrónica con la solución gratuita DIAN. Contratos a término fijo 1 año. 5S y SG-SST viven en el SO. CRM usa la base del ERP (solo lectura, tablas `crm_*`). Dominio futuro `erp.lanarosacrochet.com`; repo ERP pasará a privado.

## Pendientes de la dueña
Venta de prueba; revisar 2 detalles de las 7 facturas (propuestos el 20-dic en `docs/facturas-9-para-revisar.md`); sí a vincular 16 pedidos (CRM PR #29); borrar token temporal de Cloudflare (vence 20-nov); reintentar Cloudflare Pages; textos de la abogada en Políticas legales; Excel de patrones; reunión con Hernando (pago de la dueña, salarios, nómina DIAN, tejedoras de honorarios a nómina).

## Riesgos para la apertura (inauguración 26-dic; antes 13-dic)
1. Ventas sin confirmar con una venta real. 2. Facturas de oct–nov sin emitir. 3. Permisos de cuentas nuevas (crear cuentas de Manuela y Hernando con su rol, nunca compartir usuario). 4. 24 funciones de la base ejecutables sin sesión por revisar. 5. Rotación de la llave service_role (planear después de la apertura). 6. Informe bimestral a la interventora: 2-dic.
- 30-nov Contabilidad: mapeo Wompi/tarjetas → Nequi 111010 aplicado; Nequi predeterminada; Bancolombia = Fondo Emprender.

- **Chat 9 Personal (cierre 13-dic):** Gestión Colaboradores, nómina con vigencia, SENA/ICBF, exoneración (interruptor APAGADO), licencias, dotación y avisos de extras/jornada flexible (PR 377), todo publicado.
  Falta: 2 contratos firmados → encender exoneración (preguntar a Jennifer); aviso <2 empleados y firma de Sara en planilla; reunión 3-dic (pago de Sara); abogadas, Worker (PILA), Supabase y SO. Arranque en `docs/temas/personal.md`.
- 2-dic: Calendario del ERP en Google Calendar (suscripción iCal solo lectura): base + función de borde calendario-ics + pestaña en Mi perfil publicados (PR 294, sw v115). Falta: entregas a cargo (CRM) y prueba real con Google.
- 7-dic Contabilidad (chat 7 renovado): bancos a Nequi/Fondo cerrados, informe del Fondo con conciliación y ejecución, importadores históricos de compras y ventas, auxiliares 3130.01–.04 y botones de aporte/retiro, repositorio contable en Drive; Sara en régimen ordinario (sin SIMPLE).
- 14–20-dic Contabilidad: cuentas de cobro, Libros del mes y renta ordinaria publicados; provisión apagada hasta la nueva fecha de inauguración; tributario 2027 investigado (UVT propuesta $55.673, reforma y calendario sin oficializar): nada aplicado, espera valores oficiales y a Ana Marcela.
- 20–25-dic Contabilidad: UVT/tabla editables publicadas (sw v160); Excel FINANZAS revisado (sin compras; ventas $23,2 M, ferias con fechas estimadas aprobadas por Jennifer), espera a Ana Marcela; chat 7 cerrado → «ERP Contabilidad 2».
- Pendiente: informes 2026 al Fondo el 15-dic, Bancolombia en ceros antes del 11-dic, pasivo 28XX y reclasificar 3130/3805 (esperan a Ana Marcela), costo de ventas histórico. Detalle: `docs/temas/contabilidad-decisiones.md` (Resumen al 7-dic) y `docs/PENDIENTES.md`.

- **Chat 8 Menú/Interfaz (26-dic):** desde el 8-dic: ícono suavizado (v146), «Restaurar copia» dentro de la base (v147) y textos de copias (v154), todo publicado. Abierto: la prueba de «Bloquear» con un turno real (pasos dados a Jennifer el 23-dic), MFA desde el 28-dic y privatizar el repo. El token de Cloudflare está vencido. Texto de arranque en `docs/temas/menu-lateral.md`.
- Falta: probar «Bloquear»/cierre de turno con turno real; Sara (Worker: Dashboard, código de desbloqueo); abogada + Chat 9 (textos de actividad); MFA admins desde el 14-dic; privatizar el repo; «Restaurar copia».
