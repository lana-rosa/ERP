-- Reparto sugerido de la nómina total (actividad 18) en la lista de chequeo. Decisión de Jennifer (4-dic-2026).
-- Sara autoempleo $1.750.905; el resto por igual entre Jennifer y Manuela. Mes 4: por confirmar si va Sara.
update fe_plan_operativo_conceptos set monto_sugerido = jsonb_build_object(
'1', jsonb_build_object('monto',5384384,'nota','Sara $1.750.905; Jennifer $1.816.740; Manuela $1.816.739'),
'2', jsonb_build_object('monto',5384384,'nota','Sara $1.750.905; Jennifer $1.816.740; Manuela $1.816.739'),
'3', jsonb_build_object('monto',6259836,'nota','Sara $1.750.905; Jennifer $2.254.466; Manuela $2.254.465'),
'4', jsonb_build_object('monto',3750231,'nota','Sara $1.750.905; $999.663 cada una (por confirmar si va Sara)'))
where numero_actividad = 18 and rubro_avance = 'nomina';
