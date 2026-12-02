# Nómina del avance del mes 1: qué se pide por cada persona (borrador, 3-dic-2026)
Datos dados por Sara: **2 empleados con contrato a término fijo de 1 año, salario mínimo, ingresaron el 1-dic-2026**; Sara también inició labores el 1-dic; el **contador por prestación de servicios, $350.000** (mensual). Al Fondo se le pide el salario y los demás pagos laborales que asume la empresa. Reglas: Instructivo de Pagos 2024, numeral 1.3 (nómina), PROC-E-001 y plan operativo firmado. Cifras con los parámetros 2026 del ERP (`parametros_nomina`): SMMLV $1.750.905, auxilio de transporte $249.095, pensión empleador 12 %, caja 4 %, ARL riesgo I 0,522 %, prima 8,33 %, cesantías 8,33 %, intereses 12 % de las cesantías, vacaciones 4,17 %. **El contador (Oscar) debe confirmar tarifas y exoneraciones antes de pedir.**

## Costo mensual de UN empleado con salario mínimo (caso base: exonerada de salud, SENA e ICBF)
| Concepto | Valor |
|---|---|
| Salario | $1.750.905 |
| Auxilio de transporte | $249.095 |
| Pensión empleador (12 %) | $210.109 |
| ARL riesgo I (0,522 %) | $9.140 |
| Caja de compensación (4 %) | $70.036 |
| Prima de servicios (8,33 % sobre salario + auxilio) | $166.600 |
| Cesantías (8,33 % sobre salario + auxilio) | $166.600 |
| Intereses sobre cesantías (12 % de las cesantías) | $19.992 |
| Vacaciones (4,17 % sobre salario) | $73.013 |
| **Total por empleado por mes** | **$2.715.490** |
Salud empleador, SENA e ICBF en $0 por exoneración del art. 114-1 del Estatuto Tributario (la tabla `nomina_exoneracion_114_1` del ERP está vacía y `nomina_aportes_vigencia` trae 8,5 % / 2 % / 3 %: **hay que confirmar con el contador** si la exoneración aplica a Sara como persona natural con 2 o más trabajadores y en el SIMPLE). Si NO aplicara: +$236.372 por empleado (salud $148.827, SENA $35.018, ICBF $52.527) = $2.951.862. La dotación ($300.000 al año, tres entregas) no se da en los primeros meses (exige 3 meses de servicio), por eso no está.

## Total del mes (diciembre 2026, mes completo)
| | Caso base | Si no hay exoneración |
|---|---|---|
| 2 empleados con contrato fijo | $5.430.980 | $5.903.724 |
| Contador (honorarios) | $350.000 | $350.000 |
| **Total a pedir con 2 empleados + contador** | **$5.780.980** | **$6.253.724** |
| Si Sara también va con contrato laboral a salario mínimo (+1 persona) | $8.496.470 | $9.205.586 |
El contador independiente paga su propia seguridad social: el Fondo cubre sus honorarios.

## Comparación con el plan operativo firmado (Nómina y honorarios)
Plan: mes 1 $5.384.384 · mes 2 $5.384.384 · mes 3 $6.259.836 · mes 4 $3.750.231 (total $20.778.835).
Con 2 empleados + contador (caso base, $5.780.980 al mes): **faltan $396.596 en el mes 1 y en el mes 2**, sobran $478.856 en el mes 3 y **faltan $2.030.749 en el mes 4**. El plan solo cubre 4 meses; los contratos duran 12.
**Propuesta para los $2.500.000 que se trasladan de adecuaciones a nómina** (en vez de ponerlos todos en el mes 1): mes 1: $396.596; mes 2: $396.596; mes 4: $1.706.808. Así cada mes cubre el costo real y no sobra dinero en el mes 1. Si Sara también va en nómina, el faltante es mucho mayor y la distribución cambia (el plan firmado no alcanza).

## Qué pide el Instructivo (1.3)
**Mes 1, empleados (1.3.1):** planilla de nómina firmada por la empresaria y el contador; contratos laborales firmados; cédulas; hojas de vida y soportes de estudio y experiencia; afiliaciones a salud, pensión, ARL y caja (formulario con sello de radicación y certificado de afiliación); preliquidación de la planilla de aportes de seguridad social.
**Mes 2 y siguientes (1.3.2):** liquidación de la planilla firmada; preliquidación de aportes; planilla de seguridad social del mes anterior pagado (debe mostrar salud, pensión y ARL); documento soporte de nómina electrónica del mes anterior; liquidación de prestaciones cuando se paguen. **Por empleado:** constancia de pago, comprobante de egreso de la planilla, soporte de la transferencia y certificado de paz y salvo de parafiscales firmado por la representante legal y el contador. Los soportes se anexan aunque la nómina se pague con recursos propios (nota 23).
**Cuenta:** los aportes se giran desde una cuenta a nombre de la empresa como persona jurídica; si no, el interventor puede avalar la cuenta de la emprendedora con: certificación bancaria antes del primer pago de nómina y carta de autorización a la interventoría para revisar sus operaciones.
**Contador, mes 1 (1.3.7):** propuesta del profesional elegido **con comparación de al menos 3 propuestas** y la razón de la elección; contrato firmado; RUT actualizado (menos de 1 año); cédula; hoja de vida; afiliación como independiente y ARL a nombre de la empresa; soportes de pago de aportes como independiente (ARL incluida) y planilla integrada del mes; tarjeta profesional; certificado de antecedentes disciplinarios de la Junta Central de Contadores (máx. 90 días); informe de actividades firmado y con visto bueno; contabilidad e informes al día. **Mes 2+ (1.3.8):** planilla integrada, informe de actividades y contabilidad al día. **Nota 25:** los honorarios del contador se pagan cuando la interventoría valide la contabilidad y la información tributaria del mes.
**Plazos:** la nómina se paga mes vencido; antes de pedirla deben estar cargados contratos, perfiles y cargos, y creadas las actividades de cada cargo en $0 (PROC-E-001). Los empleados «fijo 1 año» cubren a Sara frente al plan solo si el contrato lo permite.

## Ojo con el ERP
El ERP tiene 3 empleados registrados (propietaria, tejedora líder del taller, líder de la tienda) como **indefinido, ingreso 1-ago-2026**; lo real es 2 empleados a término fijo desde el 1-dic-2026 (más la situación de Sara). Esos datos alimentan la nómina y la nómina electrónica: hay que corregirlos antes de liquidar diciembre (con el sí de Sara).
