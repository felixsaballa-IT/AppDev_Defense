<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();
if ($_SERVER['REQUEST_METHOD'] !== 'POST') redirect('pages/orgs.php');
csrf_check();

$orgId = (int) ($_POST['org_id'] ?? 0);
$role = org_role($orgId, $user['id']);
if (!$role) redirect('pages/orgs.php');

if ($role === 'officer') {
    $st = db()->prepare("SELECT COUNT(*) FROM memberships WHERE org_id = ? AND role = 'officer'");
    $st->execute([$orgId]);
    $st2 = db()->prepare('SELECT COUNT(*) FROM memberships WHERE org_id = ?');
    $st2->execute([$orgId]);
    if ((int) $st->fetchColumn() === 1 && (int) $st2->fetchColumn() > 1) {
        flash('You are the only officer. Make another member an officer before you leave.', 'error');
        redirect('pages/org_detail.php?id=' . $orgId);
    }
}
db()->prepare('DELETE FROM memberships WHERE org_id = ? AND user_id = ?')->execute([$orgId, $user['id']]);
flash('You left the organization.');
redirect('pages/orgs.php');
