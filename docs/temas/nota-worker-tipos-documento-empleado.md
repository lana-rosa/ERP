# Nota para quien administra el Worker de ventas (`lana-rosa-os-pos`): tipos de documento del empleado
> De: chat de Personal (ERP), 2-dic-2026. El ERP no puede editar el Worker; es un cambio de una línea.

## Qué se pidió
En Talento Humano → ficha de la persona → 📁 Documentos, agregar tres tipos: **«Autorización de datos»**, **«Reglamento Interno firmado»** y **«Manual de funciones firmado»**.

## Qué ya está hecho
- **Base de datos (aplicado el 2-dic):** la regla de la tabla `documentos_empleado` ya acepta `autorizacion_datos`, `reglamento_firmado` y `manual_funciones_firmado` además de los 9 tipos de antes (la tabla estaba vacía; probado con marcha atrás).
- **Pantalla (ERP, `index.html`, sw v115):** el menú «Tipo de documento» y las etiquetas ya incluyen los tres tipos nuevos.

## Qué falta en el Worker (una línea)
En `handleSubirDocumento` (ruta `POST /api/pos/rh/documentos`), la lista fija:
```
const tiposValidos = ["hoja_vida", "contrato", "cedula", "afiliacion_eps", "afiliacion_pension", "afiliacion_arl", "afiliacion_ccf", "certificado", "otro"];
```
debe quedar:
```
const tiposValidos = ["hoja_vida", "contrato", "cedula", "afiliacion_eps", "afiliacion_pension", "afiliacion_arl", "afiliacion_ccf", "certificado", "otro", "autorizacion_datos", "reglamento_firmado", "manual_funciones_firmado"];
```
Mientras no se cambie, subir un documento de un tipo nuevo responde «Tipo de documento inválido» (la lista de tipos y la descarga de lo ya subido siguen funcionando).

## Cómo probar
En la ficha de una persona, subir un archivo de prueba con cada tipo nuevo: debe aparecer en la lista con su etiqueta. Luego borrarlo.
