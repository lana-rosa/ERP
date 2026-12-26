# Plan corto: que la DIAN acepte LAROVA como software propio (13-dic-2026)

**Aprobado el 26-dic-2026 con el plan acelerado (ver al final): meta vie 12-feb-2027.** Base: `docs/auditoria-dian-software-propio.md` (etapas A–F, 24-nov). Decisión de Jennifer del 8-dic: la apertura del sáb 26-dic se hace con la **solución gratuita de la DIAN**; LAROVA se construye en paralelo con `DIAN_ENABLED` apagada.

**Las fechas son metas, no plazos de la DIAN.** Dependen de las respuestas del contador, del certificado de firma y de las esperas de la DIAN, que no están confirmadas. Ninguna decisión tributaria se toma aquí: lo que es del contador queda como pregunta.

| Fase | Fechas (meta) | Qué se hace | Quién |
|---|---|---|---|
| 0 · Preparar | lun 14 – mar 22-dic | Preguntas 1 a 4 al contador (desde cuándo hay que usar software propio y si mientras tanto sigue la gratuita; si la numeración LRCT sirve con LAROVA; numeración de contingencia; cuántas pruebas pide el set). Descargar los documentos de la DIAN de la etapa B (o dejar entrar `dian.gov.co` en la red de la sesión). Cotizar el certificado de firma digital (entidad acreditada ONAC). Protecciones **C2** (no anular ni devolver una venta facturada sin nota crédito) y **C6** (revisar las funciones abiertas sin sesión), cada una con el sí de Jennifer. | Jennifer/Sara (contador, documentos, certificado); Chat 4 (C2, C6) |
| Pausa · Apertura | mié 23 – dom 27-dic | **Nada nuevo en la base ni en ventas.** Apertura del sáb 26 con la solución gratuita. Botón «✅ El sistema volvió» listo para contingencias. | Todas |
| 1 · Cimientos apagados | lun 28-dic – vie 15-ene (festivos 1 y 11-ene) | Protecciones **C3** (control de numeración con alertas) y **C8** (documentos expedidos no se pueden modificar), con el sí de Jennifer. Tablas propias de LAROVA para la DIAN, cola de envío con reintentos, parámetros con su fecha y fuente, bandera `DIAN_ENABLED` apagada. Prueba corta de que la firma funciona (necesita el certificado). | Chat 4; Jennifer compra el certificado |
| 2 · Generador | lun 18-ene – vie 26-feb | Armar la factura en el formato de la DIAN (anexo v1.9), su código único (CUFE), la firma, el envío y la lectura de la respuesta. Notas crédito y débito. Contingencia. Pruebas contra los ejemplos oficiales. Todo apagado: no toca las ventas reales. | Chat 4 |
| 3 · Habilitación | lun 1 – vie 19-mar | Registrar LAROVA en el portal de la DIAN como software propio (nombre y PIN). Pasar el set de pruebas en el ambiente de habilitación. Pedir o asociar la numeración según lo que diga el contador. | Jennifer/Sara en el portal; Chat 4 con las pruebas |
| 4 · Salida | mar 23-mar – vie 9-abr (festivo 22-mar; Semana Santa 25–26-mar) | Ensayo con una factura real, acompañada. Si sale bien y Jennifer da el sí, se enciende `DIAN_ENABLED`. Qué pasa con la solución gratuita desde ese día: pregunta al contador. | Jennifer da el sí; Chat 4 |

## Plan acelerado (APROBADO por Jennifer el 26-dic-2026; reemplaza las fechas de la tabla de arriba)
Jennifer pidió hacerlo lo antes posible. La programación se hace en paralelo con los trámites; las tareas no cambian.

| Frente | Fechas (meta) |
|---|---|
| Trámites: respuestas de la contadora, certificado de firma, documentos DIAN | 28-dic – 8-ene |
| Programar (protecciones, bases y generador), todo apagado | 28-dic – 22-ene |
| Habilitación ante la DIAN | 25-ene – 5-feb |
| Salida | 8 – 12-feb-2027 |

Condición: certificado y respuestas a más tardar el 8-ene; cada día de atraso corre la meta.

**Meta:** LAROVA facturando hacia el **vie 9-abr-2027**. Trabajo estimado: 25 a 45 días, más las esperas de la DIAN y del certificado.

**Qué puede mover las fechas**
1. Si el contador dice que hay que usar software propio antes de abril, se vuelve a planear (y se mira si conviene un proveedor tecnológico mientras tanto).
2. Si la numeración LRCT no sirve con LAROVA, hay que pedir una nueva en la fase 3.
3. Si el certificado de firma tarda o la firma no funciona en la prueba de la fase 1, se corre todo lo que sigue.
4. El número de pruebas del set no está confirmado (las fuentes se contradicen).

**Lo que debe estar listo antes de la fase 1:** respuestas 1 a 4 del contador, documentos de la DIAN descargados y certificado cotizado.
