#!/bin/sh
# Lee un módulo de PostgreSQL. SGH_SOURCE_URL es la dirección de conexión de la base.
set -eu
case "$1" in
  admision) archivo=admission ;;
  agendamiento_medico) archivo=scheduling ;;
  economia) archivo=economy ;;
  atenciones|cirugia|farmacia|personal|configuracion) archivo="$1" ;;
  *) exit 1 ;;
esac
exec psql "$SGH_SOURCE_URL" -XqtA -v ON_ERROR_STOP=1 -v VERBOSITY=verbose -f "/app/postgres/$archivo.sql"
