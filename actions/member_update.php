<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();
if ($_SERVER['REQUEST_METHOD'] !== 'POST') redirect('pages/orgs.php');
csrf_check();

$orgId  = (int) ($_POST['org_id'] ?? 0);
$target = (int) ($_POST['user_id'] ?? 0);
$role   = $_POST['role'] ?? '';
$pos    = trim($_POST['position'] ?? '');
$back   = 'pages/org_detail.php?id=' . $orgId;

if (org_role($orgId, $user['id']) !== 'officer' && !is_admin()) { flash('Only officers can change roles.', 'error'); redirect($back); }
if (!in_array($role, ['officer', 'member'], true)) { flash('Choose a valid access level.', 'error'); redirect($back); }
if (mb_strlen($pos) > 60) { flash('Keep the position under 60 characters.', 'error'); redirect($back); }

$current = org_role($orgId, $target);
if (!$current) { flash('That person is not in this organization.', 'error'); redirect($back); }

if ($current === 'officer' && $role === 'member') {
    $st = db()->prepare("SELECT COUNT(*) FROM memberships WHERE org_id = ? AND role = 'officer'");
    $st->execute([$orgId]);
    if ((int) $st->fetchColumn() <= 1) { flash('An organization needs at least one officer.', 'error'); redirect($back); }
}

db()->prepare('UPDATE memberships SET role = ?, position = ? WHERE org_id = ? AND user_id = ?')
    ->execute([$role, $pos === '' ? null : $pos, $orgId, $target]);
flash('Member updated.');
redirect($back);
