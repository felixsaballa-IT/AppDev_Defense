<?php
require_once __DIR__ . '/../includes/events.php';
$user = action_guard();
$id = (int) ($_POST['event_id'] ?? 0);
$ev = load_event($id);
if (!$ev || !is_officer_of((int) $ev['org_id'])) { flash('Only officers can assign roles.', 'error'); redirect('pages/events.php'); }
$back = 'pages/event_detail.php?id=' . $id;

if (($_POST['do'] ?? '') === 'remove') {
    db()->prepare('DELETE FROM event_roles WHERE id = ? AND event_id = ?')->execute([(int) ($_POST['role_id'] ?? 0), $id]);
    flash('Role removed.'); redirect($back);
}
$uid = (int) ($_POST['user_id'] ?? 0);
$name = trim($_POST['role_name'] ?? '');
if (mb_strlen($name) < 2 || mb_strlen($name) > 60) { flash('Enter a role name (2 to 60 characters).', 'error'); redirect($back); }
if (org_role((int) $ev['org_id'], $uid) === null) { flash('That person is not in this organization.', 'error'); redirect($back); }
db()->prepare('INSERT INTO event_roles (event_id, user_id, role_name) VALUES (?,?,?)')->execute([$id, $uid, $name]);
if ($uid !== (int) $user['id']) notify($uid, 'You were assigned as ' . $name . ' for "' . $ev['title'] . '".');
flash('Role assigned.');
redirect($back);
