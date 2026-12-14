<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();
if ($_SERVER['REQUEST_METHOD'] !== 'POST') redirect('pages/orgs.php');
csrf_check();

$orgId  = (int) ($_POST['org_id'] ?? 0);
$target = (int) ($_POST['user_id'] ?? 0);
$back   = 'pages/org_detail.php?id=' . $orgId;

if (org_role($orgId, $user['id']) !== 'officer' && !is_admin()) { flash('Only officers can remove members.', 'error'); redirect($back); }
if ($target === (int) $user['id']) { flash('Use Leave to remove yourself.', 'error'); redirect($back); }

if (org_role($orgId, $target) === 'officer') {
    $st = db()->prepare("SELECT COUNT(*) FROM memberships WHERE org_id = ? AND role = 'officer'");
    $st->execute([$orgId]);
    if ((int) $st->fetchColumn() <= 1) { flash('You cannot remove the only officer.', 'error'); redirect($back); }
}
db()->prepare('DELETE FROM memberships WHERE org_id = ? AND user_id = ?')->execute([$orgId, $target]);
flash('Member removed.');
redirect($back);
