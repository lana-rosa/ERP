# Nota para quien administra el Worker de ventas (`lana-rosa-os-pos`): SENA e ICBF en el reporte PILA
> De: chat de Personal (ERP), 2-dic-2026. **Pedido:** que el reporte PILA y el paquete de evidencias del SENA muestren SENA e ICBF, y que el texto sobre la exoneración deje de estar escrito a mano. El ERP no puede editar el Worker; esto lo hace quien lo administra. Nada de esto cambia datos: solo lee columnas que ya existen.

## Qué cambió en la base (ya aplicado el 2-dic)
- La tabla `liquidaciones_nomina` tiene dos columnas nuevas: `aporte_sena_empleador` y `aporte_icbf_empleador` (en $; valen 0 cuando la exoneración del art. 114-1 está activa).
- Las tarifas y la exoneración son parámetros con vigencia: tablas `nomina_aportes_vigencia` (salud empleador 8,5 %, SENA 2 %, ICBF 3 %) y `nomina_exoneracion_114_1` (interruptor: `activa_desde`, `activa_hasta`; **apagada hoy**). El cálculo de cada liquidación ya los usa.

## Qué hay que cambiar en el Worker (dos funciones, según el código leído)
1. **`handleReportePila`** (reporte PILA del período): en `detalle_por_empleado` agregar `aporte_sena: Number(l.aporte_sena_empleador)` y `aporte_icbf: Number(l.aporte_icbf_empleador)`; en `totales` agregar `total_sena` y `total_icbf` (con valor inicial 0 en el `reduce`).
2. **`handleGenerarPaqueteEvidenciasSena`**: lo mismo en `pila.detalle` (`aporte_sena`, `aporte_icbf`) y en `pila.totales` (`total_sena`, `total_icbf`).
3. **Texto fijo `nota_exoneracion`** (al final de `handleReportePila`): hoy dice que SENA (2 %) e ICBF (3 %) están exonerados siempre. Ya no es cierto: hasta que se active la exoneración **sí se pagan**. Cambiarlo por un texto calculado: leer `nomina_exoneracion_114_1` (fila `id = 1`) y decir «Exoneración art. 114-1 **activa desde AAAA-MM-DD**: salud empleador, SENA e ICBF en $0» o «Exoneración **apagada**: se pagan salud empleador 8,5 %, SENA 2 % e ICBF 3 %». Mantener «verificar con el contador».
4. (Opcional) Los totales de salud usan `aporte_salud_empleador`, que ya viene correcto con la exoneración; no hay que cambiarlos.

## Qué haría el ERP después
La pantalla (Nómina → liquidación → reporte PILA) mostraría las columnas SENA e ICBF en cuanto el Worker las envíe. El ERP ya tolera que falten (no se rompe), así que el orden no importa: primero el Worker, luego la pantalla (la preparo al recibir el aviso).

## Cómo probar
Con la exoneración apagada, liquidar un período de prueba: SENA = 2 % e ICBF = 3 % del salario devengado y el reporte debe mostrarlos. Con la exoneración activa desde la fecha del período: ambos en 0 y la nota debe decir «activa».
