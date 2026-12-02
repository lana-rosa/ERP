import { createClient } from 'npm:@supabase/supabase-js@2';

const enc = new TextEncoder();
const esc = (s: unknown) => String(s ?? '').replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\r?\n/g, '\\n');
// Pliega líneas a 75 bytes (RFC 5545), sin partir caracteres UTF-8.
function plegar(linea: string): string {
  if (enc.encode(linea).length <= 75) return linea;
  const partes: string[] = []; let actual = ''; let bytes = 0; let limite = 75;
  for (const ch of linea) {
    const b = enc.encode(ch).length;
    if (bytes + b > limite) { partes.push(actual); actual = ' '; bytes = 1; limite = 75; }
    actual += ch; bytes += b;
  }
  partes.push(actual);
  return partes.join('\r\n');
}
const dtUtc = (iso: string) => new Date(iso).toISOString().replace(/[-:]/g, '').replace(/\.\d{3}Z$/, 'Z');
const dtDia = (d: string) => d.slice(0, 10).replace(/-/g, '');

export function construirIcs(eventos: any[], ahora = new Date()): string {
  const stamp = ahora.toISOString().replace(/[-:]/g, '').replace(/\.\d{3}Z$/, 'Z');
  const L: string[] = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Lana Rosa//ERP Calendario//ES', 'CALSCALE:GREGORIAN', 'METHOD:PUBLISH',
    'X-WR-CALNAME:Lana Rosa ERP', 'X-WR-TIMEZONE:America/Bogota', 'REFRESH-INTERVAL;VALUE=DURATION:PT6H', 'X-PUBLISHED-TTL:PT6H'];
  for (const e of eventos) {
    L.push('BEGIN:VEVENT', 'UID:' + esc(e.uid) + '@erp.lanarosacrochet.com', 'DTSTAMP:' + stamp);
    if (e.dia_inicio) { L.push('DTSTART;VALUE=DATE:' + dtDia(e.dia_inicio), 'DTEND;VALUE=DATE:' + dtDia(e.dia_fin)); }
    else { L.push('DTSTART:' + dtUtc(e.inicio), 'DTEND:' + dtUtc(e.fin || e.inicio)); }
    L.push('SUMMARY:' + esc(e.titulo));
    if (e.ubicacion) L.push('LOCATION:' + esc(e.ubicacion));
    L.push('TRANSP:' + (e.dia_inicio ? 'TRANSPARENT' : 'OPAQUE'), 'END:VEVENT');
  }
  L.push('END:VCALENDAR');
  return L.map(plegar).join('\r\n') + '\r\n';
}

const noEncontrado = () => new Response('No encontrado', { status: 404, headers: { 'Content-Type': 'text/plain; charset=utf-8' } });

Deno.serve(async (req) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Método no permitido', { status: 405 });
  const m = new URL(req.url).pathname.match(/([0-9a-f]{64})\.ics$/);
  if (!m) return noEncontrado();
  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const { data, error } = await admin.rpc('fn_calendario_eventos_por_token', { p_token: m[1] });
  if (error) return new Response('Error temporal', { status: 503 });
  if (!data) return noEncontrado();
  if (data.limite) return new Response('Demasiadas peticiones', { status: 429, headers: { 'Retry-After': '3600' } });
  return new Response(construirIcs(data.eventos || []), {
    headers: { 'Content-Type': 'text/calendar; charset=utf-8', 'Cache-Control': 'private, max-age=900', 'Content-Disposition': 'inline; filename="lana-rosa-erp.ics"' },
  });
});
