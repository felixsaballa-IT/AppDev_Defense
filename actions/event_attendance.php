<?php
require_once __DIR__ . '/../includes/events.php';
action_guard();
$id = (int) ($_POST['event_id'] ?? 0);
$ev = load_event($id);
if (!$ev || !is_officer_of((int) $ev['org_id'])) { flash('Only officers can mark attendance.', 'error'); redirect('pages/events.php'); }

$present = array_map('intval', (array) ($_POST['attended'] ?? []));
$st = db()->prepare('SELECT user_id FROM participation WHERE event_id = ?');
$st->execute([$id]);
$upd = db()->prepare('UPDATE participation SET attended = ? WHERE event_id = ? AND user_id = ?');
foreach ($st->fetchAll(PDO::FETCH_COLUMN) as $uid) $upd->execute([in_array((int) $uid, $present, true) ? 1 : 0, $id, $uid]);
flash('Attendance saved.');
redirect('pages/event_detail.php?id=' . $id);
