<?php
require_once __DIR__ . '/../includes/events.php';
$user = action_guard();
$id = (int) ($_POST['event_id'] ?? 0);
$status = $_POST['status'] ?? '';
$ev = load_event($id);
if (!$ev || !is_member_of((int) $ev['org_id']) || $ev['status'] !== 'approved' || !in_array($status, ['going', 'maybe', 'not_going'], true)) {
    flash('You cannot RSVP to this event.', 'error'); redirect('pages/events.php');
}
db()->prepare('INSERT INTO participation (event_id, user_id, rsvp_status) VALUES (?,?,?) ON DUPLICATE KEY UPDATE rsvp_status = VALUES(rsvp_status)')
    ->execute([$id, $user['id'], $status]);
flash('RSVP saved.');
redirect('pages/event_detail.php?id=' . $id);
