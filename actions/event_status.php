<?php
require_once __DIR__ . '/../includes/events.php';
$user = action_guard();
$id = (int) ($_POST['event_id'] ?? 0);
$do = $_POST['do'] ?? '';
$ev = load_event($id);
if (!$ev) redirect('pages/events.php');

$isOfficer = is_officer_of((int) $ev['org_id']);
$ownProposal = (int) $ev['proposed_by'] === (int) $user['id'] && $ev['status'] === 'proposed';
if (!$isOfficer && !($do === 'delete' && $ownProposal)) { flash('Only officers can do that.', 'error'); redirect('pages/event_detail.php?id=' . $id); }

if ($do === 'delete') {
    db()->prepare('DELETE FROM events WHERE id = ?')->execute([$id]);
    flash('Event deleted.'); redirect('pages/events.php');
}
$map = ['cancel' => 'cancelled', 'complete' => 'completed', 'reopen' => 'approved'];
if (!isset($map[$do])) redirect('pages/event_detail.php?id=' . $id);
db()->prepare('UPDATE events SET status = ? WHERE id = ?')->execute([$map[$do], $id]);

if ($do === 'cancel') {
    $st = db()->prepare("SELECT user_id FROM participation WHERE event_id = ? AND rsvp_status IN ('going','maybe')");
    $st->execute([$id]);
    foreach ($st->fetchAll(PDO::FETCH_COLUMN) as $uid) notify((int) $uid, '"' . $ev['title'] . '" was cancelled.');
}
flash('Event updated.');
redirect('pages/event_detail.php?id=' . $id);
