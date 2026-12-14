<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();

if (!is_admin()) {
    flash('Administrator access is required.', 'error');
    redirect('pages/dashboard.php');
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    redirect('pages/dashboard.php');
}

csrf_check();

$pdo = db();
$tables = $pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN);

$sql = "SET FOREIGN_KEY_CHECKS=0;\n\n";
foreach ($tables as $table) {
    $sql .= 'DROP TABLE IF EXISTS `' . str_replace('`', '``', $table) . '`;' . "\n";
    $create = $pdo->query('SHOW CREATE TABLE `' . str_replace('`', '``', $table) . '`')->fetch(PDO::FETCH_NUM);
    $sql .= $create[1] . ';' . "\n\n";

    $rows = $pdo->query('SELECT * FROM `' . str_replace('`', '``', $table) . '`')->fetchAll(PDO::FETCH_ASSOC);
    foreach ($rows as $row) {
        $columns = array_keys($row);
        $quotedColumns = array_map(fn($column) => '`' . str_replace('`', '``', $column) . '`', $columns);
        $values = [];
        foreach ($row as $value) {
            $values[] = $value === null ? 'NULL' : $pdo->quote((string) $value);
        }
        $sql .= 'INSERT INTO `' . str_replace('`', '``', $table) . '` (' . implode(', ', $quotedColumns) . ') VALUES (' . implode(', ', $values) . ");\n";
    }
    if ($rows) $sql .= "\n";
}
$sql .= "SET FOREIGN_KEY_CHECKS=1;\n";

header('Content-Type: application/sql');
header('Content-Disposition: attachment; filename="org_tracker_backup_' . date('Y-m-d') . '.sql"');
echo $sql;
exit;
