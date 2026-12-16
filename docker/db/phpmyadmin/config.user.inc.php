<?php
// Hide system databases in the UI that the application user cannot use
// anyway (see docs/04_scripts_sql.md).
// hide_db is a regular expression: it matches the full database name.
$cfg['Servers'][$i]['hide_db'] = '^(information_schema|mysql|performance_schema|sys)$';
