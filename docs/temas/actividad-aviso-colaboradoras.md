# Registro de actividad: textos para la abogada (Ley 1581 de 2012) — 3-dic-2026

> **BORRADOR para revisión de la abogada.** No es asesoría legal. Responde al pedido de Jennifer: que las colaboradoras sepan que el sistema anota su actividad. Coordinar con el Chat 9 (Personal) para la autorización de datos de trabajadores.

## Qué se registra (hechos, para que la abogada los verifique)
- **Quién** (nombre y rol), **cuándo** (fecha y hora), **qué módulo y acción** (crear, editar, anular, borrar, aprobar, exportar), ingresos y salidas de sesión (método: Google o correo y contraseña; dirección IP y navegador) y cierres por inactividad.
- **No se registra:** ubicación, pantalla, teclado, mensajes ni nada fuera de la plataforma LAROVA. **No se guardan** contraseñas, salarios, motivos de permisos o licencias, datos de salud, documentos de identidad, cuentas bancarias ni datos de clientas: en esas tablas solo queda anotado QUE un campo cambió, no su valor.
- **Quién lo ve:** solo las administradoras (Sara y Jennifer), desde Configuración → Actividad del equipo. Nadie puede modificar ni borrar los movimientos.
- **Cuánto se conserva:** 2 años; luego se borran solos (el día 1 de cada mes).
- **Para qué:** seguridad de la información, trazabilidad de operaciones (caja, inventario, contabilidad, nómina), control interno y atención de reclamos o requerimientos de autoridades. No se usa para evaluar el desempeño ni para sancionar sin el debido proceso.

## Texto propuesto 1 — Política de tratamiento de datos (sección de trabajadores/colaboradoras)
«Lana Rosa Crochet registra la actividad de las personas que usan sus sistemas de información (LAROVA: ERP, Gestión Colaboradores, Marketing y demás módulos): nombre, rol, fecha y hora de cada ingreso, salida y operación realizada, dirección IP y navegador. Esta información se usa para garantizar la seguridad de la información, la trazabilidad de las operaciones de la empresa y el control interno, y puede ser consultada únicamente por la administración. No se registra la actividad fuera de las plataformas de la empresa ni la ubicación de la persona. Estos datos se conservan por dos (2) años y luego se eliminan. El titular puede ejercer sus derechos de conocer, actualizar, rectificar y suprimir sus datos, y revocar la autorización cuando no exista un deber legal o contractual de conservarlos, escribiendo a [correo de contacto de la empresa].»

## Texto propuesto 2 — Reglamento interno de trabajo / política de uso de sistemas
«Los sistemas de información de la empresa son herramientas de trabajo. Su uso queda registrado (quién, cuándo y qué operación), con fines de seguridad, trazabilidad y control interno. Cada persona debe usar únicamente su propia cuenta, no compartir su contraseña y cerrar su sesión al terminar. El registro no se usa para vigilar actividades personales ni fuera de la plataforma.»

## Texto propuesto 3 — Línea para la autorización de datos de trabajadores (Gestión Colaboradores)
«Autorizo a Lana Rosa Crochet a registrar y conservar por dos (2) años los datos de mi actividad en los sistemas de la empresa (ingresos, salidas y operaciones realizadas, con fecha, hora, dirección IP y navegador), para fines de seguridad, trazabilidad y control interno, conforme a la política de tratamiento de datos.»

## Aviso visible a las colaboradoras (propuesta, no aplicado)
Una línea al pie de la pantalla de entrada: «Tu actividad en LAROVA queda registrada por seguridad. Más información en la política de datos.» → es un cambio de pantalla (🟡): se hace solo con el sí de Jennifer, junto con la guía en Guías de usuario.

## Estado técnico
Depuración a 2 años hecha (migración `actividad_usuarios_fase5_depuracion`, tarea `depurar-actividad-usuarios`, día 1 a las 3:20 a. m. hora de Colombia; anota «Depuración automática: se borraron N movimientos»). Cambiar los 2 años = nueva migración con `interno.depurar_actividad(N)` (mínimo 1).
