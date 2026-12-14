<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();
if ($_SERVER['REQUEST_METHOD'] !== 'POST') redirect('pages/orgs.php');
csrf_check();

$orgId = (int) ($_POST['org_id'] ?? 0);
$st = db()->prepare('SELECT name FROM organizations WHERE id = ?');
$st->execute([$orgId]);
$org = $st->fetch();
if (!$org) { flash('That organization does not exist.', 'error'); redirect('pages/orgs.php'); }

db()->prepare("INSERT IGNORE INTO memberships (user_id, org_id, role) VALUES (?, ?, 'member')")
    ->execute([$user['id'], $orgId]);
flash('You joined ' . $org['name'] . '.');
redirect('pages/org_detail.php?id=' . $orgId);
