-- Lista de chequeo de avances: opción "Remuneración autoempleo Sara"
insert into fe_requisitos_avance (rubro, orden, texto, obligatorio, condicion, activo) values
('autoempleo', 10, 'Comprobante de pago de la remuneración de autoempleo ($1.750.905 al mes), hecho desde la cuenta exclusiva del proyecto (Bancolombia)', true, null, true),
('autoempleo', 20, 'Planilla PILA de independiente de Sara, pagada, del mes que se está soportando (salud, pensión y ARL según corresponda)', true, null, true),
('autoempleo', 30, 'Extracto bancario de la cuenta exclusiva donde se vea el pago', true, null, true),
('autoempleo', 40, 'Seguridad social: se pide según la PILA y la aprobación de la interventoría (no se cuenta como gasto de nómina de dependientes)', false, null, true);
update fe_requisitos_avance set excluye = array_append(coalesce(excluye, '{}'::text[]), 'autoempleo')
where rubro = 'comun' and orden in (20,30,40,50,60,70,80,90) and activo and not ('autoempleo' = any(coalesce(excluye,'{}'::text[])));
