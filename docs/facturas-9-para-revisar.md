# Las 9 facturas por emitir en la solución gratuita de la DIAN (preparado 20-dic-2026)

Encargo de Jennifer vía el Orquestador (20-dic). **No se ha emitido ni registrado nada:** espera el sí de Jennifer. **Pregunta abierta (sin respuesta al 26-dic):** «¿Las 9 facturas quedan así para emitirlas en el portal de la DIAN?» Datos leídos de la base (`fn_fe_ventas`, solo lectura). Sin datos personales: las 9 van a **consumidor final** (decisión de Sara, 24-nov) y este repositorio es público.

**Para todas:** comprador «Consumidor final», documento 222222222222; forma de pago **contado**, medio **efectivo** (decisión de Sara, 24-nov); **IVA $0**, porque Sara **no es responsable de IVA** (RUT del 19-sep-2026, decisión registrada por Jennifer el 3-dic); sin retenciones. Observaciones: el texto de la política de cambios que sale en Por facturar → «📋 Datos para la DIAN».

| # | Pedido | Fecha de la venta | Línea 1 (producto) | Línea 2 (envío) | Total |
|---|---|---|---|---|---|
| 1 | PED-2026-00541 | 22-oct-2026 | 2 parejas de amigurumis personalizados en llavero de 10 cm · 2 × $65.000 = $130.000 | — | $130.000 |
| 2 | PED-2026-00545 | 1-nov-2026 | 3 llaveros (lápiz, colibrí y manzana) · $62.000 | Envío $13.000 | $75.000 |
| 3 | PED-2026-00549 | 1-nov-2026 | Llavero amigurumi · 1 × $25.000 | Envío $5.000 | $30.000 |
| 4 | PED-2026-00553 | 5-nov-2026 | Tórtola personalizada 15 cm · 1 × $95.000 | — | $95.000 |
| 5 | PED-2026-00554 | 9-nov-2026 | Perico amigurumi · 1 × $25.000 | Envío $13.000 | $38.000 |
| 6 | PED-2026-00555 | 9-nov-2026 | Amigurumi personalizado 15 cm · 1 × $95.000 | Envío $5.000 | $100.000 |
| 7 | PED-2026-00550 | 11-nov-2026 | Amigurumi personalizado 20 cm · 1 × $115.000 | Envío $18.000 | $133.000 |
| 8 | PED-2026-00565 | 13-nov-2026 | 4 productos: llavero de frailejón y colibríes · $107.000 | Envío $13.500 | $120.500 |
| 9 | PED-2026-00563 | 17-nov-2026 | Peluche oso perezoso beige 25 cm · 1 × $110.000 | — | $110.000 |
| | | | | **Total** | **$831.500** |

**Los 2 detalles por revisar.** La nota de las 7 facturas no dice cuáles eran; estos son los dos que se ven en los datos:
1. **PED-2026-00545:** 3 llaveros por $62.000 no da un precio redondo por unidad ($20.666,67). Propuesta: una sola línea «3 llaveros» por $62.000, igual que la 00565.
2. **Nombres de personajes:** en el ERP la 00549 dice «Goku», la 00555 «messi» y la 00565 «Frailejón Ernesto Pérez». Propuesta: en la factura van nombres genéricos (como en la tabla), por el tema de «inspirado en» que tiene la abogada.

**Preguntas para la contadora (Ana Marcela), sin decidir aquí:** la factura sale con la fecha del día en que se emite; ¿se anota la fecha real de la venta en las observaciones? ¿Hay algo más que hacer por emitirlas tarde (ventas del 22-oct al 17-nov)? Es la misma pregunta del 12-nov.

**Resolución LRCT** (N° 18764117094883 del 14-oct-2026, rango 1–100.000): en el ERP hay **0 facturas registradas**, así que, si no se emitió ninguna directo en el portal, quedan los **100.000 números** y la primera sería **LRCT1**. **La fecha de vencimiento no está en el ERP** (`vigencia_hasta` vacío) y desde aquí no se puede entrar a la página de la DIAN: hay que mirarla en el portal (consulta de numeración) y anotarla en Facturación → Configuración.
