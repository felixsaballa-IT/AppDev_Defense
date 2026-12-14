<?php
require_once __DIR__ . '/../includes/events.php';
$user = action_guard();
$id = (int) ($_POST['event_id'] ?? 0);
$ev = load_event($id);
if (!$ev || !is_officer_of((int) $ev['org_id']) || $ev['status'] !== 'proposed') { flash('This proposal cannot be reviewed.', 'error'); redirect('pages/proposals.php'); }

$approve = ($_POST['decision'] ?? '') === 'approve';
$note = mb_substr(trim($_POST['note'] ?? ''), 0, 255);
db()->prepare('UPDATE events SET status = ?, reviewed_by = ?, review_note = ? WHERE id = ?')
    ->execute([$approve ? 'approved' : 'rejected', $user['id'], $note === '' ? null : $note, $id]);
notify((int) $ev['proposed_by'], 'Your proposal "' . $ev['title'] . '" was ' . ($approve ? 'approved.' : 'rejected.') . ($note ? ' Note: ' . $note : ''));
flash($approve ? 'Proposal approved and published.' : 'Proposal rejected.');
redirect('pages/proposals.php');
