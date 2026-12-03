-- Lista de chequeo de avances (Fondo Emprender), pedido de Jennifer vía Orquestador general, aprobado por Sara el 3-dic-2026.
-- Requisitos en DATOS (fe_requisitos_avance) para poder ajustarlos sin tocar la pantalla; avances guardados en fe_avance_checklist.
alter table public.fe_plan_operativo_conceptos add column if not exists rubro_avance text;
alter table public.fe_plan_operativo_conceptos add column if not exists aviso_avance text;

create table if not exists public.fe_requisitos_avance (
  id uuid primary key default gen_random_uuid(),
  rubro text not null,
  orden int not null default 0,
  texto text not null,
  ayuda text,
  obligatorio boolean not null default true,
  condicion text check (condicion in ('mayor_6_smmlv', 'mes_1', 'mes_2_o_mas')),
  excluye text[],
  fuente text,
  activo boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.fe_avance_checklist (
  id uuid primary key default gen_random_uuid(),
  actividad_numero int not null,
  actividad_concepto text,
  rubro text not null,
  mes int not null check (mes between 1 and 12),
  proveedor text,
  monto numeric not null default 0,
  marcados jsonb not null default '[]'::jsonb,
  enlaces jsonb not null default '{}'::jsonb,
  notas text,
  estado text not null default 'en_preparacion' check (estado in ('en_preparacion', 'listo_para_subir', 'subido', 'aprobado', 'con_observaciones')),
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now(),
  updated_by uuid,
  updated_at timestamptz not null default now(),
  subido_por uuid,
  subido_at timestamptz
);
create unique index if not exists fe_avance_checklist_unico on public.fe_avance_checklist (actividad_numero, mes, rubro, coalesce(proveedor, ''));
alter table public.fe_requisitos_avance enable row level security;
alter table public.fe_avance_checklist enable row level security;
create policy "Admin y contador ven requisitos de avance" on public.fe_requisitos_avance for select to authenticated using (coalesce(public.fn_rol_actual()::text, '') in ('administrador', 'contador'));
create policy "Admin y contador ven avances guardados" on public.fe_avance_checklist for select to authenticated using (coalesce(public.fn_rol_actual()::text, '') in ('administrador', 'contador'));

-- Mes del contrato en que estamos (mes 1 = desde el acta de inicio; cambia el mismo día del mes del acta).
create or replace function public.fn_fe_mes_actual() returns int language plpgsql security definer set search_path = public stable as $$
declare v_acta date; v_hoy date := (now() at time zone 'America/Bogota')::date; v_m int;
begin
  select fecha_acta_inicio into v_acta from public.fe_config_proyecto limit 1;
  if v_acta is null or v_hoy < v_acta then return 1; end if;
  v_m := (extract(year from age(v_hoy, v_acta)) * 12 + extract(month from age(v_hoy, v_acta)))::int + 1;
  return least(greatest(v_m, 1), 12);
end $$;

create or replace function public.fn_fe_checklist_contexto() returns jsonb language plpgsql security definer set search_path = public stable as $$
begin
  perform public.fn_fondo_permiso();
  return jsonb_build_object('mes_actual', public.fn_fe_mes_actual(), 'hoy', (now() at time zone 'America/Bogota')::date,
    'seis_smmlv', (select smmlv * 6 from public.parametros_nomina order by anio desc limit 1),
    'actividades', coalesce((select jsonb_agg(jsonb_build_object('numero', numero_actividad, 'concepto', concepto, 'rubro', rubro_avance, 'aviso', aviso_avance, 'meses', cronograma_meses, 'total', monto_total_aprobado) order by numero_actividad)
                             from public.fe_plan_operativo_conceptos), '[]'::jsonb));
end $$;

-- Requisitos que aplican a una actividad, mes y monto (reglas automáticas: más de 6 SMMLV, mes 1 o mes 2 en adelante).
create or replace function public.fn_fe_checklist_items(p_rubro text, p_mes int, p_monto numeric) returns setof public.fe_requisitos_avance language sql security definer set search_path = public stable as $$
  select r.* from public.fe_requisitos_avance r
  where r.activo and (r.rubro = p_rubro or (r.rubro = 'comun' and not (p_rubro = any(coalesce(r.excluye, '{}')))))
    and (r.condicion is null
         or (r.condicion = 'mayor_6_smmlv' and coalesce(p_monto, 0) > coalesce((select smmlv * 6 from public.parametros_nomina order by anio desc limit 1), 0))
         or (r.condicion = 'mes_1' and p_mes = 1)
         or (r.condicion = 'mes_2_o_mas' and p_mes >= 2))
  order by (r.rubro <> 'comun'), r.orden;
$$;

create or replace function public.fn_fe_checklist_requisitos(p_actividad int, p_mes int, p_monto numeric, p_rubro text default null) returns jsonb language plpgsql security definer set search_path = public stable as $$
declare v_a record; v_rubro text;
begin
  perform public.fn_fondo_permiso();
  select * into v_a from public.fe_plan_operativo_conceptos where numero_actividad = p_actividad;
  if v_a.id is null then raise exception 'No se encontró la actividad.'; end if;
  v_rubro := coalesce(p_rubro, v_a.rubro_avance, 'comun');
  return jsonb_build_object('rubro', v_rubro, 'aviso', v_a.aviso_avance,
    'supera_6', coalesce(p_monto, 0) > coalesce((select smmlv * 6 from public.parametros_nomina order by anio desc limit 1), 0),
    'monto_plan', (v_a.cronograma_meses -> (p_mes - 1))::numeric,
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'grupo', case when i.rubro = 'comun' then 'comun' else 'rubro' end, 'texto', i.texto, 'ayuda', i.ayuda, 'obligatorio', i.obligatorio, 'condicion', i.condicion, 'fuente', i.fuente))
                       from public.fn_fe_checklist_items(v_rubro, p_mes, p_monto) i), '[]'::jsonb));
end $$;

create or replace function public.fn_fe_checklist_cargar(p_actividad int, p_mes int, p_rubro text, p_proveedor text) returns jsonb language plpgsql security definer set search_path = public stable as $$
declare v jsonb;
begin
  perform public.fn_fondo_permiso();
  select to_jsonb(c) into v from public.fe_avance_checklist c where c.actividad_numero = p_actividad and c.mes = p_mes and c.rubro = p_rubro and coalesce(c.proveedor, '') = coalesce(nullif(trim(p_proveedor), ''), '');
  return v;
end $$;

create or replace function public.fn_fe_checklist_guardar(p_actividad int, p_mes int, p_rubro text, p_proveedor text, p_monto numeric, p_marcados jsonb, p_enlaces jsonb, p_notas text) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_a record; v_prov text := nullif(trim(p_proveedor), ''); v_id uuid; v_estado text; v_total int; v_listos int; v_actual text;
begin
  perform public.fn_fondo_permiso();
  if p_mes > public.fn_fe_mes_actual() then raise exception 'No se pueden preparar avances de meses futuros: hoy estamos en el mes %.', public.fn_fe_mes_actual(); end if;
  select * into v_a from public.fe_plan_operativo_conceptos where numero_actividad = p_actividad;
  if v_a.id is null then raise exception 'No se encontró la actividad.'; end if;
  select count(*) filter (where i.obligatorio), count(*) filter (where i.obligatorio and p_marcados ? i.id::text) into v_total, v_listos from public.fn_fe_checklist_items(p_rubro, p_mes, p_monto) i;
  select id, estado into v_id, v_actual from public.fe_avance_checklist where actividad_numero = p_actividad and mes = p_mes and rubro = p_rubro and coalesce(proveedor, '') = coalesce(v_prov, '');
  v_estado := case when v_actual in ('subido', 'aprobado', 'con_observaciones') then v_actual when v_total > 0 and v_listos = v_total then 'listo_para_subir' else 'en_preparacion' end;
  if v_id is null then
    insert into public.fe_avance_checklist (actividad_numero, actividad_concepto, rubro, mes, proveedor, monto, marcados, enlaces, notas, estado)
    values (p_actividad, v_a.concepto, p_rubro, p_mes, v_prov, coalesce(p_monto, 0), coalesce(p_marcados, '[]'::jsonb), coalesce(p_enlaces, '{}'::jsonb), p_notas, v_estado) returning id into v_id;
  else
    update public.fe_avance_checklist set monto = coalesce(p_monto, 0), marcados = coalesce(p_marcados, '[]'::jsonb), enlaces = coalesce(p_enlaces, '{}'::jsonb), notas = p_notas, estado = v_estado, updated_by = auth.uid(), updated_at = now() where id = v_id;
  end if;
  return jsonb_build_object('id', v_id, 'estado', v_estado, 'listos', v_listos, 'total', v_total);
end $$;

create or replace function public.fn_fe_checklist_estado(p_id uuid, p_estado text) returns jsonb language plpgsql security definer set search_path = public as $$
declare c record; v_total int; v_listos int;
begin
  perform public.fn_fondo_permiso();
  if p_estado not in ('en_preparacion', 'subido', 'aprobado', 'con_observaciones') then raise exception 'Estado no permitido.'; end if;
  select * into c from public.fe_avance_checklist where id = p_id;
  if c.id is null then raise exception 'No se encontró el avance.'; end if;
  select count(*) filter (where i.obligatorio), count(*) filter (where i.obligatorio and c.marcados ? i.id::text) into v_total, v_listos from public.fn_fe_checklist_items(c.rubro, c.mes, c.monto) i;
  if p_estado = 'subido' and (v_total = 0 or v_listos < v_total) then raise exception 'Faltan documentos obligatorios (% de %): el avance se sube completo.', v_listos, v_total; end if;
  update public.fe_avance_checklist set estado = case when p_estado = 'en_preparacion' and v_total > 0 and v_listos = v_total then 'listo_para_subir' else p_estado end,
    subido_por = case when p_estado = 'subido' then auth.uid() else subido_por end, subido_at = case when p_estado = 'subido' then now() else subido_at end, updated_by = auth.uid(), updated_at = now() where id = p_id;
  return jsonb_build_object('id', p_id, 'estado', p_estado);
end $$;

create or replace function public.fn_fe_checklist_listar() returns jsonb language plpgsql security definer set search_path = public stable as $$
begin
  perform public.fn_fondo_permiso();
  return coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'actividad_numero', c.actividad_numero, 'actividad', c.actividad_concepto, 'rubro', c.rubro, 'mes', c.mes, 'proveedor', c.proveedor, 'monto', c.monto, 'estado', c.estado,
      'listos', (select count(*) from public.fn_fe_checklist_items(c.rubro, c.mes, c.monto) i where i.obligatorio and c.marcados ? i.id::text),
      'total', (select count(*) from public.fn_fe_checklist_items(c.rubro, c.mes, c.monto) i where i.obligatorio), 'actualizado', c.updated_at) order by c.mes, c.actividad_numero) from public.fe_avance_checklist c), '[]'::jsonb);
end $$;

revoke all on function public.fn_fe_mes_actual(), public.fn_fe_checklist_contexto(), public.fn_fe_checklist_items(text, int, numeric), public.fn_fe_checklist_requisitos(int, int, numeric, text), public.fn_fe_checklist_cargar(int, int, text, text),
  public.fn_fe_checklist_guardar(int, int, text, text, numeric, jsonb, jsonb, text), public.fn_fe_checklist_estado(uuid, text), public.fn_fe_checklist_listar() from public, anon;
grant execute on function public.fn_fe_mes_actual(), public.fn_fe_checklist_contexto(), public.fn_fe_checklist_items(text, int, numeric), public.fn_fe_checklist_requisitos(int, int, numeric, text), public.fn_fe_checklist_cargar(int, int, text, text),
  public.fn_fe_checklist_guardar(int, int, text, text, numeric, jsonb, jsonb, text), public.fn_fe_checklist_estado(uuid, text), public.fn_fe_checklist_listar() to authenticated;

-- Rubro de cada actividad (según el plan operativo) y avisos de lo que va en la solicitud de cambio del plan.
update public.fe_plan_operativo_conceptos set rubro_avance = case numero_actividad when 1 then 'arrendamiento' when 2 then 'adecuaciones' when 3 then 'muebles' when 4 then 'computo' when 5 then 'muebles' when 6 then 'materia_prima'
  when 7 then 'permisos' when 8 then 'muebles' when 9 then 'publicidad' when 10 then 'muebles' when 18 then 'nomina' else rubro_avance end where rubro_avance is null;
update public.fe_plan_operativo_conceptos set aviso_avance = case numero_actividad
  when 2 then 'Este avance no va hasta que se apruebe el cambio del plan: las adecuaciones ya se hicieron y pagaron con recursos propios; sus $2.500.000 se trasladan a nómina.'
  when 10 then 'Este avance no va hasta que se apruebe el cambio del plan: las vitrinas ya se pagaron con recursos propios; sus $3.500.000 se trasladan a materia prima.'
  when 18 then 'Este avance no va hasta que se apruebe el cambio del plan: faltan las actividades por cargo ($0) y la nómina se paga mes vencido, con contratos, perfiles y cargos ya cargados.'
  else aviso_avance end where aviso_avance is null and numero_actividad in (2, 10, 18);

-- ---- Datos de los requisitos (74 filas, cargados desde el Instructivo 2024; idempotente) ----
insert into public.fe_requisitos_avance (rubro, orden, texto, ayuda, obligatorio, condicion, excluye, fuente)
select * from (values
  ($q$comun$q$, 10, $q$PDF legible, fechado en el mismo mes de la solicitud, sin tachaduras ni enmendaduras$q$, $q$Todo se sube en PDF; si no se puede leer, se invalida el paso (nota 27 del Instructivo).$q$, true, null, null, $q$Instructivo 1.6, nota 27$q$),
  ($q$comun$q$, 20, $q$Cotización del proveedor elegido (una sola): de menos de 90 días, a nombre de la empresa y firmada por el proveedor$q$, $q$Para el arriendo, el contrato firmado cumple este papel: confirmar con la interventora.$q$, true, null, array['nomina','prestacion_servicios','contador']::text[], $q$Instructivo 1.2.1$q$),
  ($q$comun$q$, 30, $q$La cotización trae: NIT o cédula, régimen de IVA, cantidades y precio unitario, IVA desglosado (o nota de exento), datos de contacto, tiempos de entrega, garantía, forma de pago y vigencia de la oferta$q$, null, true, null, array['nomina','prestacion_servicios','contador']::text[], $q$Instructivo 1.2.1$q$),
  ($q$comun$q$, 40, $q$RUT del proveedor de menos de 1 año, con su CIIU$q$, $q$Incluye al arrendador, al contratista y al contador.$q$, true, null, array['nomina']::text[], $q$Instructivo 2.1$q$),
  ($q$comun$q$, 50, $q$Proveedor registrado en «Registro de beneficiarios» (sin el dígito de verificación del NIT) y pantallazo del registro guardado$q$, null, true, null, array['nomina']::text[], $q$Instructivo 2.1$q$),
  ($q$comun$q$, 60, $q$Confirmado: el proveedor no es funcionario ni contratista del SENA ni familiar de ellos$q$, $q$Acuerdo 010 de 2019, art. 4.$q$, true, null, array['nomina']::text[], $q$Instructivo 1.2$q$),
  ($q$comun$q$, 70, $q$Tabla de comparación de al menos 3 proveedores, con la justificación de la elección$q$, $q$Solo para compras de más de 6 SMMLV (dicho por la interventora, 2-dic-2026).$q$, true, $q$mayor_6_smmlv$q$, array['nomina','prestacion_servicios','contador']::text[], $q$Instructivo 1.2.1; interventora$q$),
  ($q$comun$q$, 80, $q$Contrato escrito con forma de pago, garantía, fecha y condiciones de entrega$q$, $q$Obligatorio para compras de más de 6 SMMLV.$q$, true, $q$mayor_6_smmlv$q$, array['nomina','prestacion_servicios','contador']::text[], $q$Instructivo 2.4.3$q$),
  ($q$comun$q$, 90, $q$Póliza de cumplimiento (y de calidad en maquinaria y equipo), revisada por la interventoría$q$, $q$Obligatoria para compras de más de 6 SMMLV.$q$, true, $q$mayor_6_smmlv$q$, array['nomina','prestacion_servicios','contador']::text[], $q$Instructivo 2.4.3$q$),
  ($q$comun$q$, 100, $q$En «Observaciones»: lista de los documentos adjuntos, el proveedor elegido y el porqué de la elección$q$, null, true, null, null, $q$Instructivo 1.1$q$),
  ($q$comun$q$, 110, $q$El avance se sube COMPLETO de una sola vez, hasta el día 7: clic en Enviar → Crear → recargar y verificar que quedó$q$, $q$Solo es válido lo que queda en la plataforma.$q$, true, null, null, $q$interventora; Instructivo nota 27$q$),
  ($q$arrendamiento$q$, 10, $q$Contrato de arriendo o comodato firmado$q$, $q$El contrato es obligatorio para el arrendamiento.$q$, true, null, null, $q$Instructivo 1.2.1 y 2.4.3$q$),
  ($q$arrendamiento$q$, 20, $q$Certificado de libertad y tradición del inmueble, de máximo 60 días$q$, $q$Primer avance de arrendamiento.$q$, true, $q$mes_1$q$, null, $q$Instructivo 1.2.1$q$),
  ($q$arrendamiento$q$, 30, $q$Documento de la autoridad competente que permita la actividad económica en el predio (uso de suelo)$q$, $q$Primer avance de arrendamiento.$q$, true, $q$mes_1$q$, null, $q$Instructivo 1.2.1$q$),
  ($q$arrendamiento$q$, 40, $q$Declaración firmada de la emprendedora sobre la calidad, idoneidad, seguridad y buen funcionamiento del inmueble$q$, $q$Primer avance de arrendamiento.$q$, true, $q$mes_1$q$, null, $q$Instructivo 1.2.1$q$),
  ($q$arrendamiento$q$, 50, $q$Cédula del arrendador o de su representante$q$, $q$Primer avance de arrendamiento.$q$, true, $q$mes_1$q$, null, $q$Instructivo 1.2.1$q$),
  ($q$arrendamiento$q$, 60, $q$Si arrienda alguien distinto del propietario: documento que pruebe su capacidad jurídica para arrendar$q$, $q$Solo si aplica.$q$, false, $q$mes_1$q$, null, $q$Instructivo 1.2.1$q$),
  ($q$arrendamiento$q$, 70, $q$Si el canon supera en más de 30 % lo previsto en el plan: 3 cotizaciones de arrendamientos comparables$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.1$q$),
  ($q$arrendamiento$q$, 80, $q$Cuenta de cobro o factura del canon del mes$q$, null, true, null, null, $q$Instructivo 2$q$),
  ($q$adecuaciones$q$, 10, $q$Cotización detallada: adecuaciones a realizar, mano de obra y materiales$q$, null, true, null, null, $q$Instructivo 1.2.2$q$),
  ($q$adecuaciones$q$, 20, $q$Concepto técnico de un profesional idóneo sobre el alcance, la pertinencia y si requiere licencia urbanística$q$, $q$Documentos del primer avance de adecuaciones.$q$, true, null, null, $q$Instructivo 1.2.2$q$),
  ($q$adecuaciones$q$, 30, $q$Tarjeta profesional y antecedentes disciplinarios de quien emite el concepto, con fecha de máximo 3 meses$q$, $q$Documentos del primer avance de adecuaciones.$q$, true, null, null, $q$Instructivo 1.2.2$q$),
  ($q$adecuaciones$q$, 40, $q$Contrato por escrito si el pago es en 2 o más desembolsos (forma de pago, póliza, fechas y condiciones de entrega, montaje e instalaciones)$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.2$q$),
  ($q$adecuaciones$q$, 50, $q$Si lo hace una persona natural por prestación de servicios: pago de su seguridad social$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.2$q$),
  ($q$adecuaciones$q$, 60, $q$Si se paga en un solo desembolso: recibido a satisfacción de la emprendedora después del pago$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.2, nota 14$q$),
  ($q$maquinaria$q$, 10, $q$Ficha o especificaciones técnicas del fabricante, consistentes con el plan de negocio$q$, null, true, null, null, $q$Instructivo 1.2.3$q$),
  ($q$maquinaria$q$, 20, $q$Contrato por escrito u orden de compra (contrato si se fabrica a la medida)$q$, null, true, null, null, $q$Instructivo 1.2.3$q$),
  ($q$maquinaria$q$, 30, $q$Garantía del fabricante o del proveedor$q$, null, true, null, null, $q$Instructivo 1.2.3$q$),
  ($q$computo$q$, 10, $q$Ficha o especificaciones técnicas del fabricante del equipo, consistentes con el plan$q$, null, true, null, null, $q$Instructivo 1.2.4$q$),
  ($q$computo$q$, 20, $q$Contrato por escrito u orden de compra$q$, null, true, null, null, $q$Instructivo 1.2.4$q$),
  ($q$computo$q$, 30, $q$Garantía del fabricante o del proveedor$q$, null, true, null, null, $q$Instructivo 1.2.4$q$),
  ($q$muebles$q$, 10, $q$Especificaciones técnicas de los muebles, enseres o dotaciones$q$, null, true, null, null, $q$Instructivo 1.2.5$q$),
  ($q$muebles$q$, 20, $q$Orden de compra (hasta 6 SMMLV) o contrato (si supera 6 SMMLV)$q$, $q$Una gran superficie puede dar orden de compra en lugar de contrato.$q$, true, null, null, $q$Instructivo 1.2.5$q$),
  ($q$muebles$q$, 30, $q$Garantía del fabricante o del proveedor$q$, null, true, null, null, $q$Instructivo 1.2.5$q$),
  ($q$muebles$q$, 40, $q$Si el mueble es a la medida: certificación de las condiciones específicas (documento aparte o párrafo en la cotización)$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.5, nota 17$q$),
  ($q$materia_prima$q$, 10, $q$Contrato firmado si hay 2 o más entregas (forma de pago, garantía, fecha y condiciones de entrega)$q$, $q$El plan paga la materia prima en 3 meses: normalmente son 2 o más entregas. El contrato no reemplaza la factura.$q$, false, null, null, $q$Instructivo 1.2.8$q$),
  ($q$materia_prima$q$, 20, $q$Un solo proveedor por actividad y por mes (si son varios, crear actividades separadas antes de pedir el avance)$q$, $q$PROC-E-001.$q$, true, null, null, $q$PROC-E-001$q$),
  ($q$empaques$q$, 10, $q$Contrato firmado que estipule forma de pago y condiciones de entrega$q$, null, true, null, null, $q$Instructivo 1.2.10$q$),
  ($q$publicidad$q$, 10, $q$Contrato firmado que estipule forma de pago y condiciones de entrega$q$, null, true, null, null, $q$Instructivo 1.2.11$q$),
  ($q$publicidad$q$, 20, $q$Si el proveedor es persona natural y es un servicio: pago de su seguridad social como independiente$q$, $q$No aplica si es un elemento (souvenir, gorras, pocillos).$q$, false, null, null, $q$Instructivo 1.2.11$q$),
  ($q$publicidad$q$, 30, $q$Para legalizar después: evidencia de la publicidad con los logos del SENA y del Fondo Emprender únicamente$q$, null, false, null, null, $q$Instructivo 1.4.6$q$),
  ($q$software$q$, 10, $q$Matriz de requerimientos técnicos y especificaciones del fabricante, consistentes con el plan$q$, null, true, null, null, $q$Instructivo 1.2.7$q$),
  ($q$software$q$, 20, $q$Si es desarrollo de software: plan de trabajo con fechas de entrega y de avances en la cotización$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.7$q$),
  ($q$software$q$, 30, $q$Si hay 2 o más desembolsos: contrato autenticado por el proveedor y la emprendedora$q$, $q$Solo si aplica.$q$, false, null, null, $q$Instructivo 1.2.7$q$),
  ($q$software$q$, 40, $q$Licencia de uso, para subir en «Documentos legales»$q$, null, true, null, null, $q$Instructivo 1.2.7, nota 19$q$),
  ($q$permisos$q$, 10, $q$Cotización, recibo o liquidación de la entidad que expide el permiso, licencia, registro o servicio$q$, $q$El Instructivo no trae una lista propia para este rubro: confirmar con la interventora.$q$, true, null, null, $q$Instructivo 1.2 (general)$q$),
  ($q$nomina$q$, 10, $q$Nómina mes vencido: se pide cuando el mes ya se trabajó y están cargados los contratos, perfiles y cargos$q$, $q$No va si todavía no existen las actividades por cargo.$q$, true, null, null, $q$Instructivo 2.4.3.6; PROC-E-001$q$),
  ($q$nomina$q$, 20, $q$Una actividad por cada cargo ($0 en «FONDO») y «NÓMINA TOTAL» con los recursos, ya aprobadas en el plan operativo$q$, $q$Por NÓMINA TOTAL se piden los avances y pagos.$q$, true, null, null, $q$PROC-E-001$q$),
  ($q$nomina$q$, 30, $q$Cuenta de los aportes: cuenta de la empresa como persona jurídica, o cuenta de la emprendedora avalada (certificación bancaria + carta a la interventoría)$q$, null, true, null, null, $q$Instructivo 1.3.2$q$),
  ($q$nomina$q$, 40, $q$Planilla de nómina firmada por la empresaria y el contador$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.1$q$),
  ($q$nomina$q$, 50, $q$Contratos laborales suscritos y copia de la cédula de cada empleado$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.1$q$),
  ($q$nomina$q$, 60, $q$Hojas de vida y soportes de estudio y experiencia de cada empleado$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.1$q$),
  ($q$nomina$q$, 70, $q$Afiliaciones a salud, pensión, ARL y caja de compensación (formulario con sello de radicación y certificado de afiliación)$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.1$q$),
  ($q$nomina$q$, 80, $q$Preliquidación de la planilla de pago de aportes a seguridad social$q$, null, true, null, null, $q$Instructivo 1.3.1 y 1.3.2$q$),
  ($q$nomina$q$, 90, $q$Liquidación de la planilla de nómina firmada por la empresaria y el contador$q$, null, true, $q$mes_2_o_mas$q$, null, $q$Instructivo 1.3.2$q$),
  ($q$nomina$q$, 100, $q$Planilla de seguridad social del mes anterior pagado (debe mostrar salud, pensión y ARL)$q$, null, true, $q$mes_2_o_mas$q$, null, $q$Instructivo 1.3.2$q$),
  ($q$nomina$q$, 110, $q$Documento soporte de nómina electrónica del mes anterior$q$, null, true, $q$mes_2_o_mas$q$, null, $q$Instructivo 1.3.2$q$),
  ($q$nomina$q$, 120, $q$Constancia de pago por empleado: comprobante de egreso, soporte de la transferencia y certificado de paz y salvo de parafiscales firmado por la representante legal y el contador$q$, null, true, $q$mes_2_o_mas$q$, null, $q$Instructivo 1.3.2$q$),
  ($q$nomina$q$, 130, $q$Si se pagan prestaciones: liquidación de las prestaciones sociales$q$, $q$Solo si aplica.$q$, false, $q$mes_2_o_mas$q$, null, $q$Instructivo 1.3.2$q$),
  ($q$prestacion_servicios$q$, 10, $q$Contrato de prestación de servicios firmado$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.5$q$),
  ($q$prestacion_servicios$q$, 20, $q$Cédula, hoja de vida con soportes y RUT actualizado (menos de 1 año) del contratista$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.5$q$),
  ($q$prestacion_servicios$q$, 30, $q$Afiliación a seguridad social como independiente (certificación de menos de 30 días) y ARL a nombre de la empresa$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.5$q$),
  ($q$prestacion_servicios$q$, 40, $q$Soportes de pago de aportes a seguridad social como independiente, ARL incluida (salud, pensión y ARL del mes)$q$, null, true, null, null, $q$Instructivo 1.3.5 y 1.3.6$q$),
  ($q$prestacion_servicios$q$, 50, $q$Informe de actividades firmado por el contratista y con visto bueno de la empresaria$q$, null, true, null, null, $q$Instructivo 1.3.5 y 1.3.6$q$),
  ($q$prestacion_servicios$q$, 60, $q$Factura o documento equivalente$q$, null, true, null, null, $q$Instructivo 1.3.5 y 1.3.6$q$),
  ($q$prestacion_servicios$q$, 70, $q$Declaración juramentada para disminuir la base gravable$q$, null, true, null, null, $q$Instructivo 1.3.5 y 1.3.6$q$),
  ($q$contador$q$, 10, $q$Propuesta del contador elegido con la comparación de al menos 3 propuestas y la razón de la elección$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.7$q$),
  ($q$contador$q$, 20, $q$Contrato de prestación de servicios firmado$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.7$q$),
  ($q$contador$q$, 30, $q$Cédula, hoja de vida con soportes y RUT actualizado (menos de 1 año) del contador$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.7$q$),
  ($q$contador$q$, 40, $q$Tarjeta profesional y certificado de antecedentes disciplinarios de la Junta Central de Contadores (máximo 90 días)$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.7$q$),
  ($q$contador$q$, 50, $q$Afiliación como independiente y ARL a nombre de la empresa$q$, null, true, $q$mes_1$q$, null, $q$Instructivo 1.3.7$q$),
  ($q$contador$q$, 60, $q$Planilla integrada de pago de seguridad social del mes y soporte del pago (salud, pensión y ARL)$q$, null, true, null, null, $q$Instructivo 1.3.7 y 1.3.8$q$),
  ($q$contador$q$, 70, $q$Informe de actividades firmado por el contador y con visto bueno de la empresaria$q$, null, true, null, null, $q$Instructivo 1.3.7 y 1.3.8$q$),
  ($q$contador$q$, 80, $q$Contabilidad e informes contables al día (los honorarios se pagan cuando la interventoría valide la contabilidad del mes)$q$, $q$Nota 25 del Instructivo.$q$, true, null, null, $q$Instructivo 1.3.8, nota 25$q$)
) v(rubro, orden, texto, ayuda, obligatorio, condicion, excluye, fuente)
where not exists (select 1 from public.fe_requisitos_avance);

-- Ajuste del 3-dic-2026 (Sara): el canon de arrendamiento desde el segundo mes se pide con documento soporte de la DIAN.
update public.fe_requisitos_avance set texto = 'Cuenta de cobro o factura del canon (primer avance)', condicion = 'mes_1', fuente = 'Instructivo 2' where rubro = 'arrendamiento' and orden = 80;
insert into public.fe_requisitos_avance (rubro, orden, texto, ayuda, obligatorio, condicion, fuente)
select 'arrendamiento', 85, 'Documento soporte electrónico de la DIAN del canon del mes', 'Del segundo mes en adelante el canon se pide con documento soporte de la DIAN (dicho por Sara, 3-dic-2026).', true, 'mes_2_o_mas', 'Sara; Instructivo 2'
where not exists (select 1 from public.fe_requisitos_avance where rubro = 'arrendamiento' and orden = 85);

-- Corrección del 3-dic-2026 (Sara): el avance del canon se solicita SIEMPRE (desde el mes 1) con documento soporte de la DIAN.
update public.fe_requisitos_avance set activo = false where rubro = 'arrendamiento' and orden = 80;
update public.fe_requisitos_avance set condicion = null, texto = 'Documento soporte electrónico de la DIAN del canon (con el que se solicita el avance del arriendo)', ayuda = 'El avance del pago del arrendamiento se solicita con documento soporte de la DIAN, más los demás documentos del avance (dicho por Sara, 3-dic-2026).' where rubro = 'arrendamiento' and orden = 85;

-- Aclaración del asesor del Fondo (3-dic-2026): el canon de noviembre se pide prorrateado (6 al 30 de nov = 25 de 30 días = $1.500.000).
insert into public.fe_requisitos_avance (rubro, orden, texto, ayuda, obligatorio, condicion, fuente)
select 'arrendamiento', 86, 'Canon de noviembre PRORRATEADO: solo se cubre desde el acta de inicio (6-nov) hasta el 30-nov = 25 días de 30 = $1.500.000 (canon de $1.800.000 × 25/30); el monto a pedir y el del documento soporte deben coincidir', 'Dicho por el asesor del Fondo Emprender (3-dic-2026). Los $300.000 restantes del mes 1 no se piden: se pueden redistribuir después con una solicitud de cambio del plan.', true, 'mes_1', 'Asesor Fondo Emprender; acta de inicio 6-nov-2026'
where not exists (select 1 from public.fe_requisitos_avance where rubro = 'arrendamiento' and orden = 86);


-- Monto sugerido por actividad y mes (3-dic-2026): el arriendo del mes 1 se propone prorrateado ($1.500.000). Se ajusta en datos (fe_plan_operativo_conceptos.monto_sugerido).
alter table public.fe_plan_operativo_conceptos add column if not exists monto_sugerido jsonb;
update public.fe_plan_operativo_conceptos set monto_sugerido = '{"1": {"monto": 1500000, "nota": "Prorrateo del canon de noviembre: del 6 al 30 de noviembre son 25 de 30 días ($1.800.000 × 25/30), dicho por el asesor del Fondo."}}'::jsonb where numero_actividad = 1 and monto_sugerido is null;
-- fn_fe_checklist_contexto() ahora devuelve 'sugerido' en cada actividad (ver la función en la base).
