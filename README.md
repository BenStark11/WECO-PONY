# WECO-PONY · Registro de paradas de máquina

App web para registrar las paradas de las máquinas **WECO** y **PONY** de la línea de empaque de arándano, por fecha y turno (Día / Noche).

- `index.html`: la app completa (un solo archivo). Funciona en iPhone, Android, tablets, PDA y computadora.
- `supabase/configuracion.sql`: crea las tablas de la base de datos en Supabase (ya ejecutado en el proyecto PONYWECO).

## Dónde se guardan los registros

En Supabase (proyecto PONYWECO). La app usa solo la clave **publishable** (pública). Nunca pongas aquí la clave *secret* ni *service_role*.

Si un equipo se queda sin internet, los registros quedan en cola en ese equipo y se envían solos al volver la conexión.

## Cálculo de tiempos

- Las paradas de WECO y PONY que coinciden en la misma fecha y turno se cuentan **una sola vez**.
- Línea parada = WECO + PONY − simultáneo.
- Disponibilidad = (tiempo de proceso − línea parada) / tiempo de proceso.
