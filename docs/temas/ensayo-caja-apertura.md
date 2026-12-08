# Ensayo completo de caja — inauguración de la tienda física (sábado 26-dic-2026, 2:00–6:00 p. m.)
Quién lo hace: **Manuela** con **su propia cuenta** (rol cajero + Líder de Tienda). Quién acompaña: Jennifer / Sara (y Claude revisa la base al final, solo lectura).
**Cuándo:** una fecha entre semana, **hasta el 23-dic** (aviso del Orquestador general, 30-nov). **NO** los sábados de 9 a. m. a 7 p. m. **ni el viernes 25 y sábado 26-dic** (días sin tocar la base). Horario normal desde el lunes 28-dic. Fecha elegida: ______________

---
## A. ANTES DEL ENSAYO (lo prepara el equipo, no Manuela) — estado al 1-dic
| # | Qué | Estado |
|---|---|---|
| A1 | Cuenta de Manuela (Laura Manuela Hoyos Correa): rol **cajero** + **Líder de Tienda** (Tienda/Mercería) | ✅ Existe y tiene los roles. ⚠️ **Nunca ha entrado desde el 18-jun** y su correo empieza con "caje…" (parece una cuenta genérica de cajero): confirmar que es suya y que sabe su contraseña |
| A2 | Arreglo de la sesión sin internet (PR #249) | ✅ Ya publicado (28/30-nov) |
| A3 | Anular venta devuelve la plata a la caja | ✅ Ya arreglado (24-nov, PR #214); verificado hoy en la base |
| A4 | (Ya no hace falta para el cierre de caja: lo aprueba Sara o Jennifer desde el sistema.) **Códigos de autorización** (paso 6). **No son para las compras** (las compras usan "autorizaciones de compra" aparte): sirven para **anular una venta, devolver dinero, cambiar un artículo, cuando un cajero se vende a sí mismo y para que los líderes autoricen traslados de stock**. Deben ser **dos**: uno de **Sara** (departamento *General*) y uno de **Manuela** (*Tienda/Mercería*) | 🔴 **No existe ninguno.** Cada una lo crea en **Talento Humano → Códigos → "Crear código"** (nombre, departamento y un PIN propio de 4+ caracteres). Nunca se guardan en texto plano ni se pueden volver a ver: **no compartirlos por chat**. Los crean **Sara o Jennifer**, no Claude |
| A5 | Turno de Sara del 13-nov sigue **abierto** | 🟡 Cerrarlo antes con efectivo contado **$0** |
| A6 | Tarjeta / Wompi (paso 4): hoy el ERP la contabiliza en **Bancolombia**, que **no recibe pagos** | 🟡 Decidir a qué cuenta va. Si no está decidido, **saltar el paso 4** |
| A7 | Un producto barato con stock (ej. Gato Separador de Libros, $8.000) y las **facturas de prueba**: se reversan con **nota crédito**, sin borrar nada | ✅ acordado |
| A8 | Datáfono / QR de Wompi listo | ❓ confirmar |

---
## B. LISTA PARA IMPRIMIR (Manuela, paso a paso)
> Usa siempre el **mismo producto barato** (ej. $8.000). Anota la hora de cada paso. **No cierres ni recargues la pestaña del ERP** durante todo el ensayo.

☐ **1. Abrir turno.** Punto de venta → Turno de caja → efectivo inicial **$50.000** → "Abrir turno".
   Debe pasar: queda el turno activo con $50.000.

☐ **2. Venta 1, efectivo.** 1 producto, factura a **Consumidor final**, pago **Efectivo** $8.000, "Confirmar venta".
   Debe pasar: sale el recibo; el stock baja 1.

☐ **3. Venta 2, Nequi / Bre-B.** Misma venta, pago **Nequi / Bre-B** $8.000. Pagar a la llave **320 507 2801** (LANA ROSA CROCHET) y **ver el pago en la app de Nequi** antes de confirmar.
   Debe pasar: queda como Nequi (va a la cuenta Nequi, **no** a la caja de efectivo).

☐ **4. Venta 3, tarjeta o QR de Wompi** (solo si A6 y A8 están listos). Pago **Tarjeta débito/crédito** $8.000.
   Debe pasar: queda registrada con ese medio.

☐ **5. Facturas.** Por facturar → "📋 Datos para la DIAN" de las ventas 2 y 3 → emitir en el portal de la DIAN → "📤 Subir factura de la DIAN (ZIP o XML)".
   Debe pasar: la venta sale de "Por facturar" y queda con su factura. *Cada factura de prueba se reversa después con nota crédito (no se borra).*

☐ **6. Anular la venta 1.** Historial de ventas → venta 1 → "❌ Anular venta" → "¿Seguro?" → **Sara (o Jennifer) escribe su código de autorización** (Manuela no se autoriza a sí misma). (Solo se puede anular dentro del **mismo turno**.) *Opcional: anular otra venta de prueba con el código de Manuela para ver si el de su departamento también funciona.*
   Debe pasar: la venta queda **anulada**, el stock sube 1 y el **efectivo esperado baja $8.000**.

☐ **6b. Cambiar y devolver** (Venta 5, efectivo $8.000, 1 producto, sin factura). En Historial de ventas → esa venta:
   **a)** "🔄 Cambiar artículo" (mismo producto) → Sara o Jennifer escribe su código. Debe pasar: "Cambio realizado… no hay diferencia".
   **b)** "💵 Devolver dinero" → la línea, forma **Efectivo** → código. Se devuelve **toda la línea** (no hay cantidad parcial). Debe pasar: "Se devolvieron $8.000" y el **efectivo esperado baja $8.000** (verificado en la base: `devoluciones_venta` con el turno descuenta del efectivo esperado en `fn_efectivo_turno`). Con esto el total del paso 8 sigue siendo $58.000.
   Casos para explicarle a Manuela (sin practicarlos): **se lleva más** → venta nueva por lo que falta; **forma de pago equivocada** → no hay botón: se anula ("❌ Anular venta", con código, solo mismo turno abierto) y se registra de nuevo; si el turno ya cerró, **avisar a Sara o Jennifer**.
   **Regla:** una venta con **factura electrónica DIAN no se anula ni se devuelve desde la caja** (hoy el sistema lo permite sin nota crédito; la protección C2 espera el visto bueno de Sara). Manuela avisa a Sara o Jennifer.

☐ **7. Sin internet.** Con el ERP abierto, **apagar el internet** (wifi/cable) unos minutos. Hacer la **Venta 4, efectivo $8.000** (otro cliente de prueba, sin datos).
   Debe pasar: aviso "📴 Sin conexión — la venta quedó guardada…" y el aviso rojo de ventas sin guardar. **No sale recibo del ERP** (usar el talonario). **No cerrar ni recargar.**
   **Volver el internet:** esperar hasta 1 minuto (o tocar el aviso rojo). Debe pasar: el aviso rojo desaparece y la venta aparece **UNA sola vez** en el Historial.

☐ **8. Cierre de caja** (botón "🧾 Cierre de caja" en Turno de caja). Revisa el **informe del día** (ventas, medio de pago y factura de cada una), cuenta el **efectivo físico** y escríbelo, deja la **base** en la caja y pulsa **"Enviar cierre de caja"**: queda firmado en el sistema con tu nombre.
   Debe pasar: "Debe tener en efectivo" = $50.000 (base) + $8.000 (venta 4) = **$58.000**, la caja **cuadra**, entregas $8.000 y queda la base de $50.000; salen ⚠️ las ventas sin factura (hasta emitirlas).

☐ **9. Sara o Jennifer aprueban** (con su cuenta): les aparece el aviso "1 cierre de caja por aprobar" (Reportes de turno → Cierres de caja → "Revisar y aprobar"). Cuentan el efectivo que Manuela les entregó ($8.000), lo escriben y aprueban el cuadre.
   Debe pasar: el cierre queda "✅ Aprobado" con el nombre de quien aprobó y la hora, y el informe se puede imprimir con las dos firmas del sistema.

**Si algo falla:** no repetir la venta. Copiar el mensaje exacto (o captura) y avisar a Jennifer/Sara.

---
## C. REVISIÓN EN LA BASE (Claude, solo lectura, después del ensayo)
1. `ventas_pos`: 4 ventas del turno (3 completadas + 1 anulada), consecutivos seguidos y sin duplicados.
2. `ventas_pos_pagos`: medios efectivo / nequi / tarjeta / efectivo; la marca `[LR#…]` está en la referencia (confirma que el Worker la guarda y la protección anti-duplicado funciona).
3. Contabilidad: asientos de cada venta cuadrados; el cobro Nequi en la cuenta **111010**; asiento de reversa de la venta anulada.
4. Caja: `fn_efectivo_turno` y `cajas_departamentales` (el saldo vuelve a bajar $8.000 al anular); movimientos de caja.
5. Inventario: stock del producto = inicial − 4 + 1 (anulada).
6. Facturas: `documentos_electronicos` con las facturas subidas; ventas sin factura quedan en Por facturar.
7. Turno: cierre con esperado $58.000, declarado $58.000, diferencia $0; `reportes_turno` sin novedad.
8. Resultado en **3 líneas**: qué salió bien / qué falló / qué toca arreglar.

## D. DESPUÉS
- Reversar las facturas de prueba con **nota crédito** (no borrar). Dejar anotado qué número de factura y de nota crédito.
- Anotar el resultado en `docs/temas/ventas-pos.md` y en `docs/PENDIENTES.md`.

> **Lista de una página para imprimir (8-dic):** `docs/temas/ensayo-caja-lista-imprimir.md`.

