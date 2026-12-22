# Copy to config.local.ps1, edit locally, then run: . .\config.local.ps1
# Do not commit config.local.ps1. This file contains placeholders only.
$env:WMS_ORACLE_DSN = "database-host:1521/service-name"
$env:WMS_ORACLE_USER = "QUERY_USER"
$env:WMS_ORACLE_PASSWORD = "REPLACE_LOCALLY"
$env:WMS_BATCH_WRITE_DSN = "database-host:1521/service-name"
$env:WMS_BATCH_WRITE_USER = "WRITE_USER"
$env:WMS_BATCH_WRITE_OWNER = "RESULT_SCHEMA"
$env:WMS_BATCH_WRITE_TABLE = "ORDER_BATCH_DATA"
$env:WMS_BATCH_WRITE_PASSWORD = "REPLACE_LOCALLY"
