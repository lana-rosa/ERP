-- Que la administradora o la contadora carguen la UVT y la tabla de renta de cada año desde el ERP (pedido de Jennifer, 20-dic-2026).
create or replace function public.fn_renta_guardar_parametros(p_anio int, p_valor_uvt numeric, p_tabla jsonb, p_fuente text)
returns void language plpgsql security definer set search_path = public as $fn$
declare r jsonb; v_prev numeric; v_n int; v_i int := 0;
begin
  if coalesce(public.fn_rol_actual()::text, '') not in ('administrador', 'contador') then
    raise exception 'Estos valores los cambian la administradora o la contadora.' using errcode = '42501';
  end if;
  if p_anio is null or p_anio < 2020 or p_anio > 2100 then raise exception 'Año no válido.'; end if;
  if p_valor_uvt is null or p_valor_uvt < 10000 or p_valor_uvt > 1000000 then raise exception 'El valor de la UVT no parece correcto.'; end if;
  if nullif(btrim(p_fuente), '') is null then raise exception 'Escribe la fuente (resolución de la DIAN).'; end if;
  if jsonb_typeof(p_tabla) <> 'array' or jsonb_array_length(p_tabla) = 0 then raise exception 'La tabla de renta necesita al menos un rango.'; end if;
  v_n := jsonb_array_length(p_tabla);
  for r in select * from jsonb_array_elements(p_tabla) loop
    v_i := v_i + 1;
    if jsonb_typeof(r) <> 'array' or jsonb_array_length(r) <> 4 then raise exception 'Cada rango lleva desde, hasta, tarifa y UVT fijas.'; end if;
    if jsonb_typeof(r -> 0) <> 'number' or jsonb_typeof(r -> 2) <> 'number' or jsonb_typeof(r -> 3) <> 'number' then raise exception 'Falta un número en el rango %.', v_i; end if;
    if v_i = 1 and (r ->> 0)::numeric <> 0 then raise exception 'El primer rango debe empezar en 0 UVT.'; end if;
    if v_prev is not null and (r ->> 0)::numeric <> v_prev then raise exception 'El rango % debe empezar donde termina el anterior (% UVT).', v_i, v_prev; end if;
    if (r ->> 2)::numeric < 0 or (r ->> 2)::numeric > 100 then raise exception 'Tarifa no válida en el rango %.', v_i; end if;
    if v_i < v_n then
      if jsonb_typeof(r -> 1) <> 'number' or (r ->> 1)::numeric <= (r ->> 0)::numeric then raise exception 'El «hasta» del rango % debe ser mayor que su «desde».', v_i; end if;
      v_prev := (r ->> 1)::numeric;
    elsif jsonb_typeof(r -> 1) <> 'null' then raise exception 'El último rango va sin «hasta» (sin límite).';
    end if;
  end loop;
  insert into public.parametros_renta_anual (anio, valor_uvt, renta_tabla_uvt, fuente, updated_at)
  values (p_anio, p_valor_uvt, p_tabla, btrim(p_fuente), now())
  on conflict (anio) do update set valor_uvt = excluded.valor_uvt, renta_tabla_uvt = excluded.renta_tabla_uvt, fuente = excluded.fuente, updated_at = now();
  perform public.fn_bitacora_registrar('parametros_renta', 'parametros_renta_anual', p_anio::text,
    jsonb_build_object('valor_uvt', p_valor_uvt, 'tabla', p_tabla, 'fuente', p_fuente));
end $fn$;
revoke all on function public.fn_renta_guardar_parametros(int, numeric, jsonb, text) from public, anon;
grant execute on function public.fn_renta_guardar_parametros(int, numeric, jsonb, text) to authenticated;
