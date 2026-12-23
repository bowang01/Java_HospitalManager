#!/bin/sh
set -eu

export MYSQL_PWD="${MYSQL_ROOT_PASSWORD:?MYSQL_ROOT_PASSWORD must be set}"
set -- mysql --protocol=TCP --host=mysql --user=root --database="${MYSQL_DATABASE:-hospital_manager}" --batch --skip-column-names

demo_accounts=$("$@" --execute="
    SELECT EXISTS(SELECT 1 FROM doctor WHERE d_id = 1000 AND d_password = '3d7dd7b26500bd0595573b651d0080fd')
       AND EXISTS(SELECT 1 FROM patient WHERE p_id = 2000 AND p_password = '3d7dd7b26500bd0595573b651d0080fd');
")

if [ "$demo_accounts" != 1 ]; then
    echo "Skipping demo seed: the database does not contain the baseline demo accounts."
    exit 0
fi

"$@" < /docker-entrypoint-initdb.d/02-hospital_demo_data.sql
echo "Hospital demo data applied."
