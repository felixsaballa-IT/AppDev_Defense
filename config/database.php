<?php
// XAMPP defaults: user "root", empty password. Change these when you deploy.
define('DB_HOST', 'localhost');
define('DB_NAME', 'org_tracker');
define('DB_USER', 'root');
define('DB_PASS', '');
define('BASE_URL', '/org-tracker');   // folder name inside htdocs

function db(): PDO {
    static $pdo = null;
    if ($pdo === null) {
        try {
            $pdo = new PDO(
                'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=utf8mb4',
                DB_USER, DB_PASS,
                [
                    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                    PDO::ATTR_EMULATE_PREPARES   => false,
                ]
            );
        } catch (PDOException $e) {
            http_response_code(500);
            exit('Database connection failed. Check that MySQL is running and that database/schema.sql was imported.');
        }
    }
    return $pdo;
}
