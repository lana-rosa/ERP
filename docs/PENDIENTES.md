# Pendientes ERP / CRM

Actualizado: 2026-11-12 (Orquestador)

> **Regla para los chats:** cada chat edita **solo su sección** (y marca con [x] lo que cierre, con fecha y PR). El orden de trabajo lo pone el Orquestador. No empieces algo de "En cola" hasta que el chat anterior haya publicado en `main`.

> **⚠️ Cambio de fechas (Orquestador general, 30-nov):** inauguración de la tienda física = **sábado 26-dic-2026, 2:00–6:00 p. m.**; horario normal desde el lunes 28-dic. Días sin tocar la base: **viernes 25 y sábado 26-dic** (antes 12–13-dic; los sábados 9 a. m.–7 p. m. siguen igual). Ensayo de caja: hasta el **23-dic**. Todo lo que «espera la inauguración» (provisión, etc.) apunta al **26-dic**; MFA y lo «desde el 14-dic» pasa al **28-dic**. Donde esta lista diga 13-dic o 14-dic, cada chat corrige su sección.

## Fechas límite
- **2-dic-2026:** informe bimestral a la interventora (empezar la semana del 23-nov; necesita ventas y estados financieros al día).
- Informes mensuales (producción, ventas, estados financieros): fecha por confirmar con la interventora.
- Respaldo mensual de facturación electrónica (desde oct-2026).

## Orden de trabajo (turnos)
Dos chats no deben cambiar `index.html` en la misma zona a la vez.
1. **Chat 1 Ventas** — venta de prueba verificada (24-nov); quedan: arreglo de caja al anular (necesita "sí" de Sara) y probar Nequi/Bre-B.
2. **Chat 2 Pedidos** — en curso: textos legales en recibos → luego lote de pedidos (ver su sección).
3. **Chat 3 Compras SENA** — en curso: ajustes del nuevo modelo de desembolsos (zona Compras, no choca con el chat 2).
4. **Chat 6 Producción** — en cola: empieza **cuando el chat 2 publique** su lote de pedidos.
5. **Chat 8 Menú/Interfaz** — hecho: barra de búsqueda en celular + buscadores de Productos y Clientes (v44).
- Chat 4 DIAN: resolución registrada; editar cliente publicado (PR #124); falta emitir las 7 facturas. Chat 5 Impuestos: preguntas para el contador listas (PR #113).

## Por chat

### Chat 1 · Ventas
- [x] **No deja registrar ventas** — CERRADO 24-nov: venta de prueba real verificada (efectivo + débito, inventario, caja, asiento, sin factura DIAN automática; anuladas después). Causas: token vencido sin refrescar + cuenta sin rol + turno viejo (arreglos en PR #143 y siguientes). Detalle abajo y en `docs/temas/ventas-pos.md`.
- [x] 24-nov: **Anular una venta ahora devuelve el dinero a la caja departamental** (`fn_anular_venta_pos` + `fn_revertir_caja_venta_pos`) y se ajustaron los $16.000 de las ventas de prueba (saldo caja Tienda $3.995.733). Migración en `docs/migraciones/2026-11-24-anular-venta-revierte-caja.sql`.
- [x] 25-nov: protocolo "sin internet" en borrador (`docs/temas/protocolo-sin-internet.md`): qué hace hoy el POS offline, riesgos y preguntas al contador. [x] 28-nov: corregido el bloqueo de "cuenta sin rol" que cerraba la sesión al recargar sin internet (sw v100; solo bloquea si la base responde "sin fila"). Publicado solo con el sí directo de Jennifer/Sara. [ ] Librerías en caché para que el POS abra sin red: preparado en la rama (sw v101, PR abierto), falta el sí directo para publicar. [ ] Otras mejoras offline (anti-duplicado, cliente no bloquea, librerías en caché, control 48 h): ver sección 3 del protocolo.
- [ ] 🟡 **Ensayo de caja de Manuela** (1-dic, preparado: `docs/temas/ensayo-caja-apertura.md`). Antes: crear código de autorización para anular (Talento Humano → Códigos; hoy no hay ninguno), cerrar turno de Sara del 13-nov ($0), decidir cuenta de tarjeta/Wompi, confirmar que Manuela sabe su contraseña, elegir fecha (hasta el 23-dic; no sábados 9–19 ni vie 25 / sáb 26-dic).
- [ ] 🔴 Control de 48 h de contingencia (DIAN): preparado en la rama (sw v104) + migración `2026-12-01-contingencia-plazo-48h.sql` probada con rollback y SIN aplicar; falta el sí directo para aplicarla y publicar. Plazo prudente = 48 h desde la venta; confirmar la regla con el contador.
- [ ] 🟡 Venta sin internet con datos de cliente: preparado en la rama (sw v103, PR abierto), falta el sí directo para publicar.
- [ ] 🔴 Anti-duplicado de ventas sin internet: preparado en la rama (sw v102, PR abierto), falta el sí directo para publicar y, después, comprobar en SQL (solo lectura) que la primera venta real guarda la marca `[LR#…]` en `ventas_pos_pagos.referencia`.
- [ ] 🔴 Sara decide: POS-2026-00014 (7-ago, $95.000, anulada) no revirtió su ingreso en la caja departamental. ¿Ajustar con la misma función (resta $95.000 al saldo)? Solo con su "sí".
- [x] 24-nov: Nequi / Bre-B va a la cuenta Nequi (111010), decidido por Sara; cuenta Nequi activada en Supabase. [ ] Falta probar una venta real con el Worker y botón en modo feria.
- [ ] Daviplata y tarjetas (débito/crédito) hoy se contabilizan en Bancolombia 111005 (predeterminada), pero Bancolombia no recibe pagos (solo recursos Fondo Emprender). Sara debe decir a qué cuenta van; luego se liga en `medios_pago_cuenta` y/o se quita la marca "predeterminada" de Bancolombia.
- [ ] Turno de Sara del 13-nov (`ba4aa95b…`) sigue abierto sin ventas (solo un pedido por transferencia de $60.500): cerrarlo con efectivo contado $0. Regla nueva de Sara (24-nov): cerrar turno todos los días al cierre del local.
- [x] 24-nov: turno de Jennifer cerrado por error con $0 (faltante −$100.000) → corregido a $100.000, diferencia $0 (con "sí" de Sara).
- (histórico) Mensaje: "No hay turno de caja abierto." (lo da el Worker). Causas probables: (a) el turno abierto el 19-oct lleva +24 días y el Worker ya no lo reconoce; (b) Sara tiene 2 cuentas (la del ERP `…@gmai.com`, administrador; otra `…@gmail.com` sin rol, creada 3-nov). 13/15-nov: además "Token inválido o expirado" al abrir turno. Arreglos publicados en el PR (token siempre vigente + bloqueo de cuentas sin rol). **Falta (Sara):** entrar con la cuenta del ERP, cerrar el turno del 19-oct con arqueo, abrir uno nuevo y hacer una venta de prueba; luego marcar [x]. Ver `docs/temas/ventas-pos.md`.

### Chat 2 · Pedidos y anticipos (enviado 12-nov, en este orden)
- [x] Recibos: el texto de cambios/retracto/garantía respeta saltos de línea y va alineado a la izquierda (venta y anticipo).
- [x] (hecho; falta que Sara pegue el texto) Nuevo campo "Anticipos y cancelación de pedidos personalizados" (en Supabase), solo en recibo de anticipo y en el mensaje del pedido antes de pagar.
- [x] 🔴 Recibo dice "pendiente de pago" aunque el anticipo se cobró al crear el pedido.
- [x] 🔴 Se abren 2 órdenes de producción para el mismo pedido de un solo producto (hecho: bloqueo en Supabase). **Sara decide:** hoy hay 1 duplicada, PED-2026-00555 → OP-0037 (en proceso) y OP-0038 (terminada); no se borró.
- [x] Pedido entregado/despachado debe salir de órdenes de producción (la orden "en proceso" no se cierra sola: se avisa).
- [x] Número del pedido en el mensaje de WhatsApp y en la imagen del recibo.
- [x] Editar datos del cliente en un pedido ya registrado.
- [x] Cambiar el valor del domicilio (recalcular saldo).
- [x] 12-nov: pedido de varios productos ahora permite abrir una orden por producto (Pedidos por elaborar). Sara decidió (12-nov): OP-0046 de PED-2026-00565 se deja como orden única de los 4 productos. Cerrado: OP-0037 (duplicada de OP-0038, PED-2026-00555) anulada con motivo, sin borrar.
- [x] 13-nov: cambiar la fecha de entrega de un pedido con motivo e historial (botón en Pedidos Web/Redes). Falta: pantalla que muestre el cumplimiento de entregas (`fn_cumplimiento_entregas`).
- [x] 18-nov: pago manual de pedidos web (PR #167): panel "Pedidos de la web esperando pago manual" en Pedidos Web/Redes, migración aplicada, asesor de seguridad sin hallazgos graves, chat 6 de la web avisado.
**Abiertos (28-nov-2026), con quién decide:**
- [ ] 🔴 Nequi y Bre-B salen bloqueados ("falta la cuenta contable"): **decide la dueña + chat 7** (Contabilidad) cuando exista la cuenta Davivienda en el ERP; el chat 7 inserta las filas de `medios_pago_cuenta` (Bre-B → Davivienda, Nequi manual → cuenta Nequi). Hoy solo "Transferencia" confirma pagos manuales.
- [ ] Probar el cobro del anticipo con el Worker real (que cobre el monto escrito y no el 50 %; que `pagar-anticipo` acepte 'nequi'/'breb'): **la dueña** con un pedido de prueba pequeño; si el Worker no lo acepta, hay que cambiarlo en Cloudflare (no se edita desde aquí).
- [ ] Pegar en Políticas legales el texto de la abogada para "Anticipos y cancelación de pedidos personalizados" (el campo existe y está vacío): **la dueña**.
- [ ] Pantalla del tablero de cumplimiento de entregas (`fn_cumplimiento_entregas` ya existe en Supabase, sin pantalla): **la dueña decide si lo quiere** (propuesto para después de la apertura).
- [ ] Menor: el recibo por correo de un pedido aún dice "Recibo de venta N.°" (`enviarReciboVentaCorreo`).

### Chat 3 · Compras SENA (enviado 12-nov)
- [x] Textos: paga Sara desde la cuenta exclusiva; sin efectivo (12-nov, PR #103).
- [x] Comprobante de transferencia obligatorio y extracto opcional (12-nov, PR #103).
- [x] Pantalla de soportes de pago del Fondo (12-nov, PR #104).
- [ ] Evidencia de entrega (foto/acta/remisión).
- [ ] Estado por compra: "lista para legalizar" / "falta: …".
- [ ] Aviso si el proveedor no está aprobado en el plan operativo.
- [ ] Aviso si el valor pagado ≠ valor de la factura.
- [ ] Control por desembolso: recibido, legalizado, saldo (depende de la respuesta de la interventora).
- [ ] Probar con archivos reales.

### Chat 4 · Facturación DIAN
- [x] Resolución de numeración registrada (12-nov-2026): N° 18764117094883, prefijo LRCT, rango 1–100.000, habilitada desde 14-oct. Falta anotar su vigencia (no salía en la captura de la DIAN).
- [ ] Numeración de documento soporte y primer respaldo mensual (Sara).
- [ ] Emitir en la DIAN las 7 facturas marcadas "facturar" ($601.000: PED-2026-00541, 545, 549, 553, 554, 555, 550) y registrarlas en Por facturar.
- [x] **Editar datos del cliente de una venta/pedido** (pedido de Sara 13-nov, regla: solo si NO tiene factura DIAN registrada). Publicado 13-nov (PR #124, función `fn_editar_cliente_venta` aplicada en Supabase). Botón "✏️ Datos del cliente" en Por facturar. 13-nov: también en Historial de ventas (Tienda y WhatsApp/Redes), publicado (PR #126).
- **Para otro chat (Chat 2 Pedidos):** el panel "Editar datos del cliente" del pedido usa `fn_editar_cliente_pedido_canal`, que sí deja a un cajero editar, modifica el cliente compartido y no revisa si ya hay factura. Conviene que ese panel llame a `fn_editar_cliente_venta('pedido_canal', ...)` o que se bloquee si hay factura.
- [x] **Auditoría y plan DIAN con software propio, etapas A–F** (24-nov-2026, solo lectura; encargo de Jennifer): `docs/auditoria-dian-software-propio.md`. Lo de la DIAN quedó «pendiente de confirmar» (sitio bloqueado desde la sesión).
- [ ] Descargar los documentos DIAN de la etapa B (anexos v1.9 FEV, DEE v1.0 y documento soporte v1.1; título de facturación de la Res. 227/2025; instructivo y set de pruebas vigente; anexos de exógena y prevalidador 2025/2026) — Jennifer/Sara, o habilitar `dian.gov.co` en la red de la sesión.
- [ ] Protecciones que no dependen de la DIAN (propuestas, sin construir; cada una con visto bueno de Sara): bloquear anular/devolver venta con factura y exigir nota crédito (C2); control de numeración con alertas (C3); revisar las 69 funciones abiertas sin sesión (C6); bloqueo de modificación de documentos (C8).
- [ ] Elegir la ruta para el 13-dic (recomendada: solución gratuita + protecciones, software propio en paralelo con `DIAN_ENABLED` apagada). No se ha hablado con el Chat 7 para repartir informes y exógena.
- **Preguntas nuevas para el contador (ver sección Contador):** software propio desde cuándo y si puede seguir con la gratuita; si LRCT sirve con otro software; numeración de contingencia; número de pruebas del set; documento equivalente POS; exógena obligada y formatos; IVA de compras y agente retenedor; anticipos.
- [x] **Facturas de las 9 ventas con «facturar» preparadas (24-nov):** 7 de antes + PED-2026-00565 ($120.500) y PED-2026-00563 ($110.000); total $831.500; todas a consumidor final y **en efectivo** por decisión de Sara (la 00565 como una sola línea «4 productos: llavero de frailejón y colibríes» $107.000 + envío $13.500). Falta emitirlas en la DIAN y registrarlas (Sara).
- [x] **Medio de pago corregido a efectivo (24-nov, decisión de Sara):** PED-2026-00565 (anticipo $60.000 y saldo $60.500) y PED-2026-00563 (saldo $55.000) estaban como transferencia y asentados en Bancolombia ****7905, pero esa plata nunca entró ahí (la cuenta está en ceros para el Fondo). Se revirtieron los 3 asientos (#161, #163, #168) y se rehicieron en Caja 1105 con las mismas fechas; se actualizaron `pedidos_canal_pagos` y el medio en los pedidos; valores del pedido sin cambios; queda en `bitacora_contable` (acción `corregir_medio_pago_pedido`). **Efecto:** Caja 1105 tiene $175.500 más de efectivo del que hay físicamente (se verá en el arqueo). Pregunta al contador abajo.
- Revisión 12-nov de ventas sin factura desde el 14-oct: 14 ventas, $2.821.200 (7 con "facturar" definido, $601.000; 6 del punto de venta POS-2026-00016 a 00021, $2.205.000, y PED-2026-00559, $15.200, sin definir).

### Chat 5 · Impuestos
- [x] 12-nov: lista de 22 preguntas para Hernando con los números del ERP, en `docs/temas/impuestos-preguntas-contador.md` (PR #113). Sara dio el "sí".
- [ ] Provisión mensual en espera de la fecha de inauguración del almacén (decide: dueña; no activar antes).
- Pendientes del chat (28-nov, sin trabajo nuevo). Los decide el **contador (hoy Oscar; Hernando quedó inactivo)** con las 22 preguntas de `docs/temas/impuestos-preguntas-contador.md`, que aún hay que enviarle (decide cuándo: la dueña): [ ] UVT 2026 · [ ] tarifas SIMPLE 2026/2027 (hoy 0 cargadas, el SIMPLE sale "—") · [ ] verificar ICA Villamaría (preguntas 15–19) · [ ] renta de Sara 2027 (SIMPLE vs ordinaria; topes 2026: patrimonio $235.683.000, ingresos $73.323.600) · [ ] exógena (qué formatos aplican) · [ ] industria y comercio 2027 (municipio, mínimo, grupos). Cuando respondan: cargar UVT y tarifas en Contabilidad → Impuestos → Impuesto SIMPLE y parámetros del ICA.

### Chat 6 · Producción e inventario (en cola, después del chat 2)
- [x] La administradora asigna cada pedido/orden a una tejedora (reusa tejedoras del plan; v43).
- [x] Hasta 3 imágenes de referencia visibles en la orden de producción (se suben en la orden, v43).
- [x] Insumos automáticos al abrir la entrega de material (ficha técnica → última orden terminada); no mueve inventario hasta "Entregar".
- [x] Patrones: enlaces de Telegram en la ficha técnica + botón "Ver patrón" en la orden.
- [x] Llaveros sin tejedora: asignados (Jennifer: pollos y frailejón; Sara: el resto), 0,6 h provisional. OP-0046 partida (OP-0051 frailejón → Jennifer).
- [ ] Sara: medir horas reales por llavero (las 0,6 h son provisionales).
- [ ] Sara: pegar en cada ficha técnica el enlace Telegram de su patrón y llenar fichas faltantes.
- Revisión 12-nov: 8 agotados sin mínimo, 3 bajo mínimo, 32 productos sin horas por unidad, llaveros de pollo sin tejedora.

### Chat 7 · Contabilidad (activo; estado al 24-nov-2026)
- **Hecho y publicado:** reunión con el contador y la interventora (24-nov) → puntos 1 (catálogo de cuentas), 2 (gastos y compras por categoría), 3 (facturas electrónicas de compras: leer ZIP/XML, borradores y botón «Registrar compra →»), 7 (informe mensual del Fondo, sin extracto/conciliación), 10 (soportes de pagos y seguridad social, tabla `soportes_mensuales_contables`); preguntas al contador sobre libros; Asistente financiero activo (pantalla + función + límites; falta revisión formal de abogada y contador y medir costo por consulta); cuenta Davivienda creada (111015) con solo Bre-B.
- **Pendiente:** 4 documento soporte (Chat 4), 5 conciliación con extracto en PDF (después de la apertura), 6 libros (espera al contador), 8 y 9 salario de Sara y nómina electrónica (esperan confirmación escrita del contador, 🔴); Wompi (cambio de cuenta, Nequi puente), mapeo de Wompi/transferencia/tarjeta a su cuenta, Davivienda predeterminada, Bancolombia como «Fondo Emprender», y dejar Bancolombia en ceros antes del desembolso (diciembre, 🔴 con sí de Sara); probar con un ZIP real de proveedor.
- **Respondido por Sara (24-nov tarde):** transferencias a Nequi (activo); recordatorio del 1-dic creado; Davivienda queda como cuenta PERSONAL de Sara. **Resuelto:** Davivienda no recibe pagos de Lana Rosa; solo Nequi; el medio Bre-B ya apunta a Nequi (24-nov). Ajustar `fn_cuenta_medio_pago('transferencia')`, que hoy asienta en Bancolombia 111005, hacia Nequi 111010 (con el sí de Sara).
- **Para el Chat 7 (24-nov, dato de Sara):** la cuenta Bancolombia ****7905 está **exonerada del 4x1000** y marcada **inembargable** por solicitud del Fondo Emprender; solo debe recibir giros y pagos del Fondo, en ceros hoy. (Davivienda ya existe en el ERP desde el 24-nov, no predeterminada.) Hasta definirlo, las transferencias nuevas se siguen asentando por defecto en Bancolombia (`fn_cuenta_medio_pago('transferencia')` = 111005): resolverlo antes de las conciliaciones de diciembre.
- Sin tareas de código. Ver preguntas al contador.
- [ ] 🔴 Bancolombia en ceros antes del desembolso del Fondo (diciembre): recordatorio del 1-dic CREADO en el Panel del contador; lo que sea de Lana Rosa se traslada a la cuenta de la operación (Nequi) con soporte y se concilia. Ver `docs/temas/contabilidad-decisiones.md`.
- [x] 24-nov: cuenta Davivienda creada en el ERP (111015, no predeterminada) con solo Bre-B asignado; falta lo de Wompi/transferencia/tarjeta, dejar Davivienda predeterminada, pasar los $13.888 y marcar Bancolombia como «Fondo Emprender». Ver `docs/temas/contabilidad-decisiones.md`.
- [ ] 🔴 Mapeo de medios (19-nov, Sara): Bre-B → Davivienda; Nequi manual → Nequi; Wompi → Nequi (pedido a Wompi el 18-nov, falta aprobación). Aplicar con el sí de Sara cuando exista la cuenta Davivienda en el ERP (necesito tipo y número) y se confirme si es el mismo Nequi.
- [ ] 🔴 Wompi → Nequi puente (18-nov): Wompi solo desembolsa a Bancolombia/Nequi; plan Wompi → Nequi (puente) → Davivienda. Propuesta en `docs/temas/contabilidad-decisiones.md`; en el ERP NO se cambian medios de pago hasta que Sara confirme que Wompi ya desembolsa al Nequi (y dé el sí). Si luego se migra a ePayco/Davivienda, esa cuenta puente se cierra.
- [ ] 🔴 Wompi urgente (18-nov) — sustituido por la línea de arriba: el desembolso de la página web no debe llegar a Bancolombia (cuenta del Fondo). Sara ya tiene Davivienda a su nombre; **Sara cambia la cuenta de desembolso en el panel de Wompi** (puede pedir documentos). Cuando Wompi apruebe, ese mismo día Claude crea Davivienda en el ERP, la deja predeterminada, asigna Wompi/transferencia/tarjeta a Davivienda y pasa los $13.888 (necesita: número y tipo de la cuenta y el sí de Sara).
- [ ] 🔴 Bancos (18-nov): Davivienda = operación, Bancolombia = solo Fondo Emprender. Propuesta escrita en `docs/temas/contabilidad-decisiones.md`; **falta el sí de Sara** para tocar cuentas/libros. Pregunta a Sara: ¿a qué cuenta consigna Wompi? Conciliación automática por extractos: solo propuesta, para después de la apertura.
- [x] 24-nov: Asistente financiero activo (función + pantalla, v92): en rama; falta el sí de Sara para fusionar. Probar con una pregunta real. Pendiente: revisión formal de abogada y contador, costo real por consulta.
- [x] 24-nov: punto 3 etapa 2 (botón «Registrar compra →» en cada borrador: abre el formulario normal de compra con los datos de la factura; v90): en rama; falta el sí de Sara para fusionar. Sin registrar solo, a propósito (reglas de dinero/SENA en el Worker).
- [x] 24-nov: punto 3 etapa 1 (leer ZIP/XML de facturas de compras y mostrar borradores, sin registrar; v89): en rama; falta el sí de Sara para fusionar y para la etapa 2.
- [x] 24-nov: punto 10 (soportes de pagos y seguridad social con enlace al Drive, Panel del contador, tabla `soportes_mensuales_contables`, v88): listo en rama, falta el sí de Sara para fusionar.
- [x] 24-nov: informes de solo lectura listos en rama (catálogo de cuentas, gastos y compras por categoría, informe mensual del Fondo); falta el sí de Sara para fusionar a `main`. Faltan del plan: extracto+conciliación del Fondo en el informe mensual, y los puntos 3 a 6 y 8 a 10.
- [x] Resumen de pendientes contables listo para llevarle a Hernando: `docs/resumen-contador.md` (llevarlo junto con las 22 preguntas del chat 5) — 12-nov-2026

### Chat 8 · Menú/Interfaz
- [x] 24-nov — hecho por este chat: recuperación de contraseña ERP (solo colaboradores, 3 por hora, aviso neutro, textos iguales al CRM); correo de Sara = `saralmunoz1301@gmail.com` (cuenta de tienda de prueba borrada con su sí); Marketing en LAROVA con colores por marca, filtro por tipo/Stories, guion largo y Resultados; app instalable «LAROVA» (ícono rosado redondeado, fondo blanco, `?v=4`); mudanza a `larova.lanarosacrochet.com` hecha; respaldo automático mejorado.
- [x] 🔴 (24-nov) Recuperación de contraseña: función de borde que revise y envíe por dentro y responda IGUAL a todos (con pausa aleatoria y tope por correo), y cerrar el EXECUTE de `fn_correo_es_colaborador` para anon/authenticated (el CRM ya lo hizo, PR 40). **Esperando el sí de Sara.** Hasta entonces la función pública permite averiguar qué correos son de colaboradores (riesgo anotado en `personal.md`).
- [ ] Rosina del ERP desactualizada (`rosina-erp-actualizacion.md`): cargar horario nuevo, recuperación y Marketing en `asistente_ia_base_conocimiento` y corregir `casas_lana_rosa`; los textos de Colaboradores, Asistente financiero e Informes del contador los redactan sus chats. **Esperando sí.** Si sigue con el horario viejo, es el prompt del Worker (solo Sara).
- [ ] Probar con correo real: recuperar contraseña (llegada en español, abre «Crea tu nueva contraseña») y Marketing/Resultados con cuenta de administradora real. Falta que Sara/Jennifer activen Pages en `lana-rosa.github.io` para privatizar el repo.
- [ ] Inicio del ERP por módulos tipo portada LAROVA, menú lateral solo dentro de cada módulo, sin «Gestión» (18-nov, v63) + portada LAROVA sin la tarjeta de Rosina: listo en la rama, **falta el sí de Jennifer** (🟡, fotos antes/después). El menú oscuro con acordeones (v62) se descartó. Plazo: probado el 4-dic o queda para después de la apertura; nunca el 12 ni el 13-dic.
- [ ] 🔴 Pasar `lana-rosa/ERP` a privado (preparado 18-nov, NO aplicado): ver `docs/temas/privatizar-erp.md` y `docs/privatizar-erp/`. Orden: larova estable (4-dic) → repo público mínimo de redirección → privado → verificar. Falta el sí final de Jennifer.
- [x] Respaldo del ERP (18-nov): función `fn_exportar_respaldo` aplicada (0 advertencias nuevas) y botón publicado (v61). [ ] Jennifer: descargar la primera copia y guardarla fuera del repo; probar el Excel. [ ] Restaurar (Worker) probablemente con el mismo límite: revisar. [x] Copia automática: YA EXISTE en `lanarosa-copias` (diaria, cifrada, 90 días, con prueba de restauración); mejoras preparadas en la rama `mejoras-copia` (Gestión incluida, reintentos, aviso si falla): falta el sí para pasarlas a `main`; el CRM sigue sin copia. [ ] Confirmar la causa en los registros del Worker. Ver `respaldo-copias.md`.
- [x] LAROVA 18-nov: Sara verificó `/erp/` y el ingreso único ERP↔Gestión (entra directo); CRM pide su propio ingreso (esperado). [ ] Falta: venta de prueba, revisar un pedido, app instalable, botón «Volver» en Gestión/CRM con cuentas reales, aviso al CRM chat 5. Plazo vie 4-dic.
- [x] LAROVA `/gestion/` y `/CRM/` (18-nov): reenvío en Pages Functions, probado en local. Botón «Volver a LAROVA» en Gestión y CRM (inyectado por el reenvío). [ ] Sara: probar en `larova.lanarosacrochet.com` (ingreso único ERP↔Gestión, CRM). Plazo duro vie 4-dic. Ver `hosting.md`.
- [x] LAROVA paso 2 (18-nov): dominio `larova.lanarosacrochet.com` activo; Worker acepta la dirección. [ ] Sara: borrar token «Claude ERP Worker 2»; probar en `/erp/` inicio de sesión, venta de prueba, pedidos, app instalable. [ ] Yo: `/gestion/` y `/crm/`. Plazo duro vie 4-dic. Ver `hosting.md`.
- [ ] 🔴 LAROVA paso 2 EMPEZADO (17-nov): `larova.lanarosacrochet.com`, plazo duro estable el vie 4-dic (si no, se retoma tras la apertura; del 5 al 13-dic no se toca). `scripts/build-larova.sh` listo. Falta: proyecto en Cloudflare Pages (Jennifer), Worker (orígenes), `/gestion/` y `/crm/`, pruebas de ventas/caja/pedidos, aviso de sesiones cerradas. Ver `hosting.md`.
- [x] Portada LAROVA paso 1 (17-nov, v60): `larova.html` con enlaces a ERP, CRM, Gestión y web; ítem «Volver a LAROVA» y «Gestión» en el menú del ERP. [ ] Paso 2 (después del 13-dic): dirección única `larova.lanarosacrochet.com`, filtro de tarjetas por rol, un solo inicio de sesión. Solo proponer, no construir antes.
- [ ] 🕒 Futuro (desde el 14-dic, después de la apertura): verificación en dos pasos (MFA TOTP, Supabase Auth) solo para administradoras: inscribir factor con QR, pedir código al iniciar sesión y plan de recuperación (códigos de respaldo o restablece la otra administradora). No construir antes. Ver `menu-lateral.md`.
- [x] Ítem "Sistema Operativo" en el menú (admin, Gerencia SO, Taller SO), 14-nov v55. Al mudar de dominio: cambiar `URL_SISTEMA_OPERATIVO`.
- [x] Inicio de sesión: botón 👁 para ver la contraseña y error que sugiere revisar el correo (13-nov, v47).
- [x] Worker de ventas ya acepta la dirección nueva (13-nov). [ ] Sara: crear el proyecto en Cloudflare Pages (reintentar), decidir comando de compilación para no publicar `docs/` y `supabase/`, borrar el token de Cloudflare. [ ] Luego probar inicio de sesión, venta de prueba, pedidos y app instalable. Detalle en `docs/temas/hosting.md`.
- [x] 🔴 Sin sesión se veía el ☰ y se abría el menú (13-nov): corregido, nada visible sin iniciar sesión.
- [x] 🔴 Supabase: 5 tablas con política abierta a cualquiera con la llave pública: cerradas 13-nov con el "sí" de Sara (ver menu-lateral.md).
- [x] Buscadores de **Productos** (Gestionar inventario) y **Clientes**: al entrar solo la caja; la lista aparece al escribir.
- [x] Celular: la barra de búsqueda ya no queda por encima del fondo oscuro del menú, no tapa la barra rosada y el texto cabe.
- [x] Menú lateral oculto sin forma de volver a mostrarlo (PR #100).

### Chat 9 · Personal
- [ ] 🔴 Reglas laborales y de nómina 2026 (1-dic, de Jennifer vía orquestador): guardadas completas en `docs/temas/reglas-laborales-2026.md` (2-dic, con autorización de Sara y Jennifer), **sin aplicar**. Falta el visto bueno en este chat (por ítem: fichas, valor de la hora, recargos, vacaciones/permisos, dotación), Oscar (÷210 vs ÷180, exoneración art. 114-1, tarifas, quincenal) y el abogado (modelo de contrato, recargos). Avisar a Contabilidad con la ruta del archivo (avisado el 2-dic). Aclaración de Jennifer y Sara (2-dic): la remuneración de Sara es por su trabajo, costo operativo, cotiza sobre 1 SMMLV; cuenta contable por confirmar por escrito con Oscar.
- [ ] 🔴 Autorizaciones v1 (1-dic, según la respuesta de la abogada): 4 hojas (aviso de privacidad, candidatos, trabajadores, imagen opcional), versión `v1-borrador-2026-12-01`, PDF `docs/temas/Autorizaciones-datos-v1-BORRADOR.pdf`. Base aplicada (columnas `tipo`, `acepta_futuras`, `ubicacion_archivo` y `gestion_colab_autorizacion_registrar_v1`); pantalla en la rama, falta el visto bueno de Sara/Jennifer a los textos. Pendientes de la abogada: confirmar plazo de 6 meses (candidatos no seleccionados) y de 12 meses (hojas de vida para futuras vacantes, propuesto por nosotras), enlace de la política y su visto bueno final. Alerta de conservación de 6 meses ya visible en candidatos descartados (no borra nada).
- [ ] 🔴 Contratación 1-dic (30-nov): base APLICADA (tablas `gestion_colab_candidatos`, `_contratacion_items`, `_autorizaciones_datos`; funciones `candidato_guardar`, `contratacion_lista`, `contratacion_item_set`, `contratar`, `autorizacion_registrar`, `puede_seleccion`). Pantallas «Vacantes y candidatos» y «Autorización de datos» en `colaboradores.html` (publicadas el 30-nov, PR 261, con el «apruebo todo» de Jennifer): texto de la autorización aprobado como borrador (`docs/temas/Autorizacion-datos-BORRADOR.pdf`, borrador pendiente de la abogada). Contratar enlaza a una ficha de empleado ya creada (no duplica); la bienvenida se asigna si ya tiene cuenta.
- [x] 🔴 CORRECCIÓN DE SEGURIDAD (30-nov): `fn_rol_actual() <> 'administrador'` daba nulo para cuentas sin rol y no bloqueaba; 13 funciones del módulo (`gestion_colab_*`, `fn_so_acceso_*`) ahora usan `coalesce(fn_rol_actual()::text,'')`. Probado con una cuenta sin rol y administradora. Migración `docs/migraciones/2026-11-30-gestion-colab-fix-rol-nulo.sql`. Las 111 funciones endurecidas el 23-nov se probaron con cuenta sin rol y no tenían el problema.
- [ ] 🟡 Reunión con el contador (24-nov, vía orquestador) — ANOTADO, sin tocar la base: (1) el salario de Sara NO es anticipo de utilidades: se paga como a cualquier empleado (autoempleo) → ajustar su ficha/contrato; (2) todos los empleos a TÉRMINO FIJO; (3) todos afiliados a ARL, parafiscales y prestaciones; (4) subir cada fin de mes los soportes de pago de seguridad social, con lugar para adjuntar; (5) nómina electrónica obligatoria (hoy solo resumen mensual para copiar); (6) reglamento interno de trabajo visible con lista de quienes intervinieron y manuales de funciones (con el SO); (7) SG-SST para menos de 10 empleados (SO). Propuesta lista en `docs/temas/personal-propuesta-reunion-contador.md` (esperan visto bueno de Sara/Oscar); si toca contabilidad, avisar al Chat 7.
- [x] Autorización permanente acotada de Jennifer (24-nov) para migraciones aditivas de Gestión Colaboradores: ver `gestion-colaboradores.md` §9. Onboarding aplicado el 24-nov bajo ella (8 tablas del módulo con seguridad por fila, 0 funciones abiertas a anon); pantalla publicada el 24-nov (PR 225). Centro de cumplimiento (requisitos y alertas) publicado el 24-nov (PR 226); falta subir archivos a la carpeta (almacenamiento) y confirmar el plan de Supabase.
- [ ] 🟡 Permisos del SO por proceso (30-nov): el ERP ya ofrece las 21 claves `so-proceso-*` en Permisos personalizados (publicado el 30-nov, PR 256). Propuesta de vencimiento y MFA para externos en `docs/temas/so-accesos-externos-propuesta.md`, sin aplicar. Vencimiento: migración `docs/migraciones/2026-11-30-so-acceso-vencimiento.sql` probada con rollback, **APLICADA el 30-nov con el sí de Jennifer** (tabla `so_acceso_vencimiento` con seguridad por fila, funciones `fn_so_acceso_fijar_vencimiento` y `fn_so_acceso_vigente`, 0 abiertas a anon). Campo «vence el…» en la pantalla de permisos hecho en la rama, falta «¿Lo pongo?». **Sin efecto hasta que el SO agregue `and public.fn_so_acceso_vigente(pm.user_id, pm.modulo_clave)` a su `fn_puede_ver_proceso`.
- [ ] 🟡 Preguntas para el abogado laboralista (24-nov): `docs/temas/preguntas-abogado-laboralista.md` (15, por urgencia); falta enviarlas y registrar sus respuestas.
- [ ] 🟡 Texto nuevo de requisitos (24-nov): solo lo nuevo en `docs/temas/gestion-colaboradores-delta.md` (7 ítems, orden por valor); ítems 1, 2 y 6 con base APLICADA el 24-nov (6 contenidos en borrador, 5 valores, 12 tablas del módulo con seguridad por fila, 0 funciones abiertas a anon); pantallas publicadas el 24-nov (PR 228); ítem 3 (ficha con pestañas): base aplicada 24-nov (`gestion_colab_atributos`, 2 funciones), pantalla publicada el 24-nov (PR 229); **no cargar datos reales hasta que la abogada revise el aviso de privacidad (Ley 1581)**. Falta que Jennifer complete historia, misión, valores y normas.
- [ ] 🟡 Ampliación «cumplimiento laboral» (Talento LR): solo plan en `docs/temas/gestion-colaboradores-cumplimiento.md`, Fase 1 (requisitos, carpeta, alertas): migración `docs/migraciones/2026-11-24-gestion-colab-fase1-requisitos.sql` probada con rollback (12 requisitos, alertas crítica/preventiva, cajera bloqueada, bitácora sin cambios), **APLICADA el 24-nov con el sí de Jennifer** (12 requisitos, 5 tablas con seguridad por fila, 0 funciones abiertas a anon; el asesor solo marca las 7 funciones esperadas). Onboarding: migración `docs/migraciones/2026-11-24-gestion-colab-onboarding.sql` probada con rollback, falta «¿Lo aplico?» de Jennifer. Jennifer pidió **cerrar primero el onboarding**: no abrir la pantalla de cumplimiento hasta entonces. Falta cerrar la frontera con el SO.
- [ ] 🟡 Ampliación «cumplimiento laboral» (Talento LR): solo plan en `docs/temas/gestion-colaboradores-cumplimiento.md`, Fase 1 (requisitos, carpeta, alertas): migración `docs/migraciones/2026-11-24-gestion-colab-fase1-requisitos.sql` probada con rollback (12 requisitos, alertas crítica/preventiva, cajera bloqueada, bitácora sin cambios), **sin aplicar: falta «¿Lo aplico?» de Jennifer**. Falta cerrar la frontera con el SO.
- [x] Fase 1 — Ficha del empleado (15-nov): cargo, área, jornada, tipo y fin de contrato, caja de compensación, cuenta de acceso (rol) y avisos de documentos que faltan y de contrato por vencer (ver `docs/temas/personal.md`).
- [x] Fase 2 — Turnos y asistencia (15-nov): turnos por semana, copiar semana, festivos, resumen de asistencia y del mes, corregir marcaciones, "Mi horario" en el menú (ver `docs/temas/personal.md`).
- [x] Fase 3 — Vacaciones y permisos (15-nov): la empleada pide desde Mi perfil, una administradora aprueba o rechaza en Talento Humano, saldo de días, y la asistencia no cuenta como ausente lo aprobado (ver `docs/temas/personal.md`).
- [ ] Fase 4 — Tejedoras · Fase 5 — Exportar novedades / resumen mensual para la DIAN.
- [x] Avisos para cada persona (24-nov): a Manuela cuando le aprueban o rechazan una autorización de compra y a cada empleada cuando le responden vacaciones o permiso (inicio «🔔 Para ti» + número en el menú). Crear empleado ya pide cargo, área, jornada, tipo y fin de contrato, caja y cuenta de acceso. Los avisos a administradoras siguen dentro del ERP (sin correo ni WhatsApp, decisión de Sara).
- [x] Vacaciones: pantalla para que una administradora registre una ausencia a nombre de otra persona (hecha el 30-nov, en Talento Humano → Vacaciones y permisos; queda aprobada). [x] Ausencias aprobadas en el calendario del equipo (30-nov, sw v107): se ven en la pantalla Calendario con nombre y tipo, sin motivo; la base decide quién las ve (administradora todas, cada persona las suyas).
- [x] Asistencia ↔ turno de caja (17-nov, aprobado por Sara): cruce de solo lectura en Talento Humano → Turnos y asistencia → "Caja y asistencia" (ver `docs/temas/personal.md`). No cambia cómo se abre o cierra el turno (eso pasa por el Worker). Para que sirva hay que conectar cada ficha con su cuenta (hoy todo sale "sin ficha").
- [x] Privacidad de las horas (15-nov, aprobado por Sara): `registro_horas_empleado` ya no la lee cualquier usuario; cada empleada ve las suyas, el líder de área las de su área, administradoras y contador todas (ver `docs/temas/personal.md`).
- **Para otro chat (Contabilidad/Calendario):** `fn_festivos_colombia` fallaba siempre (devolvía fecha con hora en los festivos que pasan a lunes). Se corrigió el tipo de dato el 15-nov sin cambiar ninguna fecha; conviene que quien use festivos lo confirme.
- [x] Permisos de Manuela (15-nov): rol "Líder de Tienda" (base cajero) con Proveedores y Órdenes de compra visibles; pedidos a proveedores quedan "por aprobar" y los aprueba una administradora; cuenta el inventario de la Tienda y la administradora finaliza la toma. Detalle en `docs/temas/personal.md`.
- [x] 🔴 Seguridad de funciones de dinero (17-nov, aprobado por Sara): se restringieron **20 funciones** (nómina, pago de nómina, retiros del propietario y socias, reparto de utilidades, honorarios, cierre contable, eliminar período, reinicio de datos, alertas y saldo de vacaciones) a administradora (el saldo de vacaciones también al contador). El Worker y las tareas del sistema no se afectan. Detalle en `docs/temas/personal.md`.
- [x] Seguridad paso 2 (19-nov, aprobado por Sara): se restringieron **23 funciones** más (bancos y conciliación: administradora y contador; transferencias internas, activos fijos, presupuesto, Fondo Emprender y capital: solo administradora). En total **43 funciones** con el candado nuevo.
- [x] Seguridad paso 3 (23-nov, aprobado por Sara): **58 funciones más** (67 versiones) pasaron al candado por rol: ventas y devoluciones, pedidos y anticipos, caja y turnos, inventario y traslados, producción e insumos, kits, notas crédito, facturación electrónica y contabilizar ventas. Cada una quedó con **los mismos roles que ya le exigía el Worker** (administradora; administradora y cajera; con taller; con contador, según el caso). Con esto, **111 versiones tienen candado por rol**.
- [ ] 🟡 **Seguridad, lo que se dejó a propósito (20 funciones, candado débil):** las usan flujos que no pasan por un solo rol o que son de la web: `fn_marcar_entrada` y `fn_marcar_salida` (todo colaborador, también tejedoras), `fn_incrementar_uso_codigo` y `fn_validar_codigo_descuento` (códigos de descuento), `fn_contabilizar_pago_pedido_canal` (pedidos de la web y CRM), `fn_correo_compra_web`, `fn_correo_membresia` y `fn_avisos_membresia` (correos y cron), `fn_cuenta_banco_medio` y `fn_cuenta_medio_pago` (ayudantes de cuentas usados por ventas, pagos y nómina), `fn_costos_fijos_linea`, `fn_parametros_costeo`, `fn_valor_en_proceso`, `fn_valor_encargos_terminados`, `fn_valor_hora_honorarios`, `fn_op_mano_obra`, `fn_prevision_impuestos` (costos y previsión: las leen varios roles), `fn_reporte_departamento`, `fn_reporte_presupuesto` (los ven todos los roles) y `fn_marcar_cuentas_vencidas`. Son lectura, avisos o procesos automáticos; revisar con Ventas/Contabilidad si algún día se quiere cerrarlas más. Consulta: `pg_proc` con `fn_rol_actual() is null and not public.fn_es_tejedora()`.
- [ ] Manuela y las compras: hoy puede registrar compras y gastos de Tienda (ya podía como cajero) escogiendo quién las aprobó; no hay aprobación real. ¿Se deja así o solo las registra una administradora?
- [x] Aviso a las administradoras de lo que está por responder (24-nov): en el inicio sale «⏳ Por responder» con botones (autorizaciones de compra, pedidos a proveedor por aprobar y solicitudes de vacaciones o permiso) y el menú muestra el número en cada opción. Ver `docs/temas/personal.md`.
- **Para otro chat (Inventario/Compras):** el Worker deja crear/ver órdenes de compra y manejar tomas de inventario solo a `administrador` (no editable desde aquí); por eso se hicieron funciones en Supabase para la Tienda. El directorio de proveedores incluye al equipo y a tejedoras (honorarios): la Tienda los ve.
- [x] Horario de la tienda y límite legal de 42 horas (19-nov, pedido de Sara): lunes a viernes 8:30–12:30 y 2:30–6:00 p. m., sábado 8:30–1:00 p. m. = **42,0 h por semana**, justo en el límite. Botón «Cargar el horario de la tienda» en Turnos y asistencia, contador de horas por persona (rojo si pasa de 42), tope de 42 en la ficha y en la base de datos. Ver `docs/temas/personal.md`.
- [ ] 🔴 **Preguntas laborales para el contador Oscar (23-nov; el contador cambió, ya no es Hernando):** documento en `docs/temas/personal-preguntas-contador.md` y **PDF listo para enviarle** en `docs/temas/Preguntas-laborales-para-Oscar-Lana-Rosa.pdf` (16 preguntas: quién va en nómina, contrato y salario, 42 horas y horas extra, vacaciones y permisos, nómina electrónica y tarifas). Falta que Sara se lo envíe y que Oscar responda; su cuenta del ERP **ya está creada** (Oscar Rondon, rol `contador` con el rol personalizado «Contador»; creada el 20-nov; **aún no ha entrado**; la de Hernando está inactiva); las marcadas 🔴 son para antes de firmar contratos (apertura 13-dic). Incluye y reemplaza la línea de abajo sobre el horario de 42 h.
- [ ] 🟠 **Para el contador (horario de 42 h):** con 42 h exactas no hay margen: cualquier minuto extra es hora extra con recargo. Confirmar: (a) que 42 h/semana es el límite aplicable hoy (Ley 2101 de 2021, 42 h desde el 15-jul-2026); (b) la base para el valor de la hora de extras (hoy `salario ÷ (horas por semana × 4,3333)` con 42); (c) si la pausa de 2 h 30 min del mediodía no cuenta como tiempo de trabajo; (d) semanas con festivo (menos horas) y cómo pagar el festivo trabajado.
- [x] Compras de Manuela con autorización previa de una administradora (23-nov, decisión de Sara: «permiso antes de comprar, y la administradora aprueba»): pantalla Compras → Autorizar compras. Ver `docs/temas/personal.md`. Pendiente: que Manuela y una administradora lo prueben con una compra real; **Regla de Sara (23-nov): solo desde $1.000.000 hace falta la autorización previa** (por debajo de ese valor se registra como siempre, eligiendo quién aprobó). Riesgo anotado: dos compras de, p. ej., $900.000 seguidas no piden permiso; revisar el Registro de compras de vez en cuando.
- [ ] 🟠 **Supabase plan Pro (Sara, 19-nov, «pide que sea Pro»):** la protección contra contraseñas filtradas solo está en el plan Pro. Solicitado al orquestador general (el plan es de todo el proyecto compartido: Web, ERP, CRM y SO); lo paga/decide quien administra la cuenta de Supabase.
- [ ] «Gestión Colaboradores» (antes «Talento»; Jennifer): **diseño FINAL aprobado por Jennifer el 23-nov-2026** (`docs/temas/gestion-colaboradores.md`: módulo dentro de LAROVA como página aparte `colaboradores.html`, misma base y sesión del ERP, permisos por rol). **No construir ni tocar la base hasta que Jennifer fije la fecha.** Pendiente de ella: la fecha de construcción y el texto de su especificación original, si quiere cruzarlo con el diseño.
- [x] Al crear un empleado nuevo, pedir cargo/área/jornada/fin de contrato desde el inicio (hoy se llenan al "Editar"). (hecho el 24-nov)
- [x] Recuperar contraseña desde el inicio de sesión (18-nov, pedido de Sara): enlace "¿Se te olvidó la contraseña?" en la pantalla de entrada; envía un correo con un enlace para elegir una contraseña nueva (ver `docs/temas/personal.md`). Falta una prueba real por correo (Sara o Jennifer).
- [x] Correo de Sara mal escrito (resuelto): el 18-nov se pasó al alias `+erp` y el 19-nov, por decisión de Sara (el pedido de la tienda era de prueba), el chat 8 lo dejó en el correo exacto `saralmunoz1301@gmail.com` y borró su cuenta de clienta web. Verificado el 19-nov: misma contraseña, rol administradora activo, 95 asientos, ficha conectada. **Ya no se usa el `+erp`.** Solo falta que Sara pruebe "¿Se te olvidó la contraseña?" con ese correo. Detalle en `docs/temas/personal.md`.
- [ ] 🟠 Seguridad de acceso (asesor de Supabase, 18-nov): **activar la protección contra contraseñas filtradas** (Authentication → Password security, en el panel de Supabase; no se puede desde aquí); 33 tablas tienen seguridad activa pero sin reglas (solo las usa el Worker; informativo); 24 funciones se pueden ejecutar sin iniciar sesión y son las públicas de la tienda web (esperado).
- **Fuera del ERP (14-nov, Orquestador):** lista de chequeo 5S y todo lo de SG-SST viven en el Sistema Operativo (`sistema_operativo.auditorias_5s`); no se construyen aquí.
- **Para otro chat:** nada por ahora.

## Sara
- [ ] 🔴 Mensaje exacto/captura del error de ventas → chat 1.
- [ ] Decidir el "sí" del chat 5 (Impuestos).
- [x] Datos de la resolución DIAN → chat 4 (entregados 12-nov; falta la vigencia).
- [ ] Pegar en Políticas legales los textos de la abogada (cambios y anticipos) cuando el chat 2 publique; revisar que la tienda web diga lo mismo.
- [ ] Servicios públicos y arriendo de octubre (atrasado, fecha 2026-10-05).
- [ ] Arqueo físico de caja (última referencia $1.353.066).
- [ ] Fecha de inauguración del almacén.
- [ ] Personal: nombres de las 2 tejedoras y de quien atiende el almacén (¿Manuela?), con jornada y salario de cada una; decidir si las filas actuales (Sara, Jennifer, Manuela, hoy "indefinido") se quedan o se reemplazan por los 3 contratos a término fijo de 1 año. Sara y Jennifer: ver pregunta al contador.
- [x] Personal: cuentas conectadas con las fichas (17-nov, hecho por Claude con visto bueno de Sara): Sara, Jennifer y Manuela. Falta repetirlo con cada persona nueva (Nómina → Empleados → Editar → Cuenta de acceso).
- [ ] Excel de gramos por orden.
- [ ] Cambiar los 3 códigos de barras internos por GS1.
- [ ] Asignar tejedoras y horas en el plan de tejido.
- [ ] Llenar fichas técnicas de insumos.
- [ ] Certificación bancaria de la cuenta exclusiva del Fondo (si no la tiene).

## Interventora
- [ ] ¿El Formato de Solicitud de Desembolso y las pestañas AVANCE/PAGOS ya aplican a nuestro proyecto? ¿La cuenta exclusiva ya está validada?
- [ ] Fecha de los informes mensuales.
- [ ] Aprobación del lugar de operaciones y plan operativo.
- [ ] Contrato para cada proveedor nuevo.
- [ ] Informes: bimestral (2-dic-2026), mensuales, 5 contrapartidas.

## Abogada
- [ ] ¿Se puede decir "anticipo de **al menos** el 50 %"? (el ERP permite 50/70/100 % y menos con autorización).

## Contador (Hernando)
- [ ] Personal (15-nov): vacaciones y permisos. ¿Los días de vacaciones se cuentan de lunes a sábado o de lunes a viernes (hoy lunes a sábado sin festivos)? ¿Se mantiene 15 días hábiles por año, desde cuándo se pueden tomar, y con cuánto aviso se piden? ¿Los permisos y la calamidad doméstica se pagan, se descuentan o se reponen? ¿Hay vacaciones compensadas en dinero? Mientras tanto la administradora ajusta los días al aprobar.
- [ ] Personal (15-nov): recargos de horas extra y trabajo en domingo/festivo (diurnas, nocturnas, dominicales; desde cuándo cuenta la hora nocturna), jornada máxima semanal, tolerancia para llegadas tarde y qué hacer con el descanso. El ERP hoy solo suma horas y marca domingos y festivos.
- [ ] Personal (14-nov): ¿Sara (y Jennifer si es socia) pueden ir como empleadas siendo persona natural, o siguen como retiros del propietario (3805) u honorarios? Prestaciones, seguridad social y tipo de contrato de los 3 empleados; si las 2 tejedoras dejan de pagarse por honorarios y desde qué fecha; campos y plazo mensual de la nómina electrónica gratuita de la DIAN.
- [ ] Impuestos no se pagan desde la cuenta del Fondo; cómo registrar los giros del Fondo (cuenta exclusiva, sin mezclar).
- [ ] UVT y tarifas SIMPLE, escenario de provisión, tabla de renta — lista de 22 preguntas en `docs/temas/impuestos-preguntas-contador.md`. Faltan: UVT 2026 confirmada y tarifas SIMPLE 2026/2027 (hoy 0 cargadas).
- [ ] Verificar ICA Villamaría (preguntas 15–19 del mismo archivo).
- [ ] Códigos CUIF de 10 dígitos.
- [ ] Aplicabilidad del documento soporte.
- [ ] Pagos corregidos a efectivo (24-nov): $175.500 de PED-2026-00565 y PED-2026-00563 se registraron como efectivo en Caja aunque los clientes pagaron por transferencia a una cuenta que no es la de Bancolombia/Fondo; ¿cómo se refleja correctamente ese dinero (cuenta donde realmente entró, aporte o retiro del propietario) y cómo queda el arqueo? Las facturas de esos pedidos salen en efectivo.
- [ ] DIAN software propio (24-nov, `docs/auditoria-dian-software-propio.md`): ¿desde cuándo debe operar con software propio y puede seguir con la solución gratuita mientras tanto? ¿La numeración LRCT se puede usar con otro software? ¿Tiene numeración de contingencia autorizada? ¿Cuántas pruebas pide hoy el set de habilitación? ¿Está obligada al documento equivalente electrónico POS? ¿Cuándo se factura un pedido con anticipo? ¿Obligada a exógena y con qué formatos? ¿IVA de las compras y agente retenedor? ¿Qué informe mensual de ventas y facturación necesita?
- [ ] Ventas desde el 14-oct-2026 (ya facturadora electrónica) que quedaron solo con recibo del ERP, sin factura electrónica: 6 del punto de venta (POS-2026-00016 a 00021, $2.205.000) y 1 pedido (PED-2026-00559, $15.200, parece prueba). Además 7 pedidos con "facturar" definido a consumidor final ($601.000). Pregunta: ¿se emite factura electrónica extemporánea a consumidor final por cada una, o cómo se regulariza? (12-nov-2026)
- [ ] Libro fiscal y contabilidad de microempresa (punto 6, 24-nov): qué libros exige, qué marco contable aplica, si se pueden llevar solo desde el ERP, qué le falta al ERP. Preguntas en `docs/resumen-contador.md` (punto 8). De esto depende el punto 6 del plan.
- [ ] Retenciones, libros y declaraciones como sociedad.
- [ ] Bancos (18-nov, contador nuevo el viernes 20-nov): confirmar la decisión Davivienda (operación) / Bancolombia (Fondo) y qué hacer con lo ya registrado en Caja por cobros hechos en Nequi; reemplaza la decisión del 14-oct.
- [ ] Wompi en Nequi (18-nov, viernes 20-nov): ¿cómo se tratan los desembolsos de Wompi que llegan a un Nequi (ingreso por venta, comisión, retención si aplica)? ¿Qué reporta la DIAN de los pagos por pasarelas y a nombre de quién? ¿Límites de Nequi (monto por mes) y riesgo de que se mezcle con lo personal, o conviene un Nequi exclusivo? ¿Cómo se registra el traslado semanal a Davivienda?
- [ ] Viejos: retiros 3805 vs honorarios, aportes vs deuda, arriendo mayo/junio, confirmación escrita de 27 recibos, medio de pago de 17 ventas antiguas.

## Compras SENA — entregas del Fondo (24-nov-2026)
- [x] Calendario de entregas sembrado + alerta en LAROVA + descarga .ics (sw.js v86)
- [x] Campo "cuenta desde la que pagaste" fusionado (PR #188)
- [ ] Sara: subir el informe contable de noviembre a la plataforma SENA el vie 4-dic (lo prepara Contabilidad, chat 7)
- [ ] Sembrar las entregas de enero en adelante (informes mensuales, bimestral de marzo) y las de mercadeo/contrapartidas cuando haya fecha
- [x] Alerta por correo diaria 8 a. m. (24-nov): tarea `avisos-entregas-fondo`
- [x] Correo de prueba de la alerta recibido por Sara (24-nov); funciona de punta a punta

## Compras SENA — desembolsos y legalización (24-nov-2026)
- [x] Fase 1 completa: plan y columnas exactas en `docs/temas/sena-desembolsos-legalizacion.md`; originales en `docs/fondo-emprender/`
- [x] Fase 2: desembolsos y formato de Legalización en Excel/PDF (24-nov; tablas `fondo_desembolsos` y `fondo_desembolso_lineas`)
- [x] Fase 3: Formato 1 «Solicitud de desembolso» en Excel/PDF con validaciones (24-nov)
- [x] Fase 4: tablero del ciclo con estados, alertas y siguiente paso; fecha límite de legalización con alerta 2 días antes (25-nov)
- [ ] Sara: preguntar a la interventora cuántos días hay para legalizar cada desembolso y escribir la fecha límite en el ERP
- [ ] Contabilidad (chat 7): definir qué retenciones (retefuente, reteIVA, reteICA) aplican a cada compra del Fondo
- [ ] Sara: registrar el desembolso de diciembre cuando llegue y probar el Excel con datos reales

## Compras SENA — acta de inicio (25-nov-2026)
- [x] Fecha del acta de inicio corregida a 6-nov-2026 (era 24-sep) en la configuración y en el hito; plazo hasta 6-nov-2027
- [x] Primera visita de interventoría = 6-nov-2026 (Sara confirmó 25-nov: el acta del 24-sep no quedó en firme por cambio de funcionario del SENA y no tiene validez); hito y evento del calendario corregidos
- [x] Entregas sembradas en el calendario para todo el plazo (45 hasta el 6-nov-2027): mensuales, bimestrales, visitas y fin de plazo
- [ ] Cargar los festivos de 2027 en `fe_festivos_co` (hoy solo llega a 2026)
- [ ] Sara: cuando la interventora fije las visitas (aprox. 6-mar y 6-jul-2027), ajustar las fechas en el calendario

## Opcionales (Claude, si se pide)
- [ ] Enlazar soporte de compras a crédito
- [ ] Soporte para facturas manuales antiguas
- [ ] Ingesta de facturas por correo (solo borrador)
- [ ] Probar sincronización CRM↔ERP y pedidos de la tienda virtual
- [ ] Borrar edge functions sin uso y columnas/función antiguas en Supabase

- [x] Correo de Sara (19-nov): cuenta del ERP ahora `saralmunoz1301@gmail.com` (exacto); cuenta de clienta de prueba y su pedido borrados con el sí de Sara. Falta que Sara pruebe la recuperación de contraseña con ese correo.
