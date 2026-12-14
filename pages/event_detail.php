<?php
require_once __DIR__ . '/../includes/events.php';
$user = require_login();

$id = (int) ($_GET['id'] ?? 0);
$ev = load_event($id);
if (!$ev || !is_member_of((int) $ev['org_id'])) { flash('That event is not available.', 'error'); redirect('pages/events.php'); }
$orgId = (int) $ev['org_id'];
$isOfficer = is_officer_of($orgId);
$canEdit = $isOfficer || ((int) $ev['proposed_by'] === (int) $user['id'] && $ev['status'] === 'proposed');

$st = db()->prepare('SELECT p.user_id, p.rsvp_status, p.attended, u.name FROM participation p JOIN users u ON u.id = p.user_id WHERE p.event_id = ? ORDER BY u.name');
$st->execute([$id]);
$parts = $st->fetchAll();
$mine = null; $counts = ['going' => 0, 'maybe' => 0, 'not_going' => 0];
foreach ($parts as $p) { $counts[$p['rsvp_status']]++; if ((int) $p['user_id'] === (int) $user['id']) $mine = $p['rsvp_status']; }

$st = db()->prepare('SELECT r.id, r.role_name, u.name FROM event_roles r JOIN users u ON u.id = r.user_id WHERE r.event_id = ? ORDER BY r.role_name');
$st->execute([$id]);
$roles = $st->fetchAll();

$members = [];
if ($isOfficer) {
    $st = db()->prepare('SELECT u.id, u.name FROM memberships m JOIN users u ON u.id = m.user_id WHERE m.org_id = ? ORDER BY u.name');
    $st->execute([$orgId]);
    $members = $st->fetchAll();
}

$pageTitle = $ev['title'];
require __DIR__ . '/../includes/header.php';
$hid = fn() => csrf_field() . '<input type="hidden" name="event_id" value="' . $id . '">';
$btn = 'rounded-md border px-3 py-1.5 text-sm font-medium';
?>
<a href="<?= url('pages/events.php') ?>" class="text-sm text-brand underline">All events</a>
<div class="mt-2 mb-6">
  <div class="flex flex-wrap items-center gap-3">
    <h1 class="font-display text-3xl font-bold"><?= e($ev['title']) ?></h1><?= status_badge($ev['status']) ?>
  </div>
  <p class="mt-2 font-medium"><?= e(fmt_when($ev['start_at'], $ev['end_at'])) ?></p>
  <p class="text-ink/70"><?= e($ev['org_name']) ?><?= $ev['location'] ? ', ' . e($ev['location']) : '' ?></p>
  <?php if ($ev['description']): ?><p class="mt-3 max-w-2xl whitespace-pre-line"><?= e($ev['description']) ?></p><?php endif; ?>
  <p class="text-xs text-ink/50 mt-3">Proposed by <?= e($ev['proposer']) ?></p>
  <?php if ($ev['review_note']): ?><p class="mt-2 text-sm rounded-md bg-white border border-line px-3 py-2 max-w-2xl"><span class="font-medium">Officer note:</span> <?= e($ev['review_note']) ?></p><?php endif; ?>
</div>

<?php if ($canEdit): ?>
<div class="flex flex-wrap gap-2 mb-8">
  <a href="<?= url('pages/event_form.php?id=' . $id) ?>" class="<?= $btn ?> border-line bg-white hover:border-ink">Edit</a>
  <?php if ($isOfficer): ?>
    <?php foreach (['approved' => [['complete', 'Mark completed'], ['cancel', 'Cancel event']], 'cancelled' => [['reopen', 'Reopen']], 'completed' => [['reopen', 'Reopen']]][$ev['status']] ?? [] as [$do, $label]): ?>
      <form method="post" action="<?= url('actions/event_status.php') ?>"><?= $hid() ?><input type="hidden" name="do" value="<?= $do ?>"><button class="<?= $btn ?> border-line bg-white hover:border-ink"><?= $label ?></button></form>
    <?php endforeach; ?>
  <?php endif; ?>
  <form method="post" action="<?= url('actions/event_status.php') ?>" onsubmit="return confirm('Delete this event permanently?')"><?= $hid() ?><input type="hidden" name="do" value="delete"><button class="<?= $btn ?> border-red-300 text-red-700 hover:bg-red-50">Delete</button></form>
</div>
<?php endif; ?>

<?php if ($ev['status'] === 'proposed' && $isOfficer): ?>
<section class="bg-white border border-gold rounded-lg p-5 mb-8">
  <h2 class="font-display text-xl font-bold mb-2">Review this proposal</h2>
  <form method="post" action="<?= url('actions/event_review.php') ?>" class="space-y-3">
    <?= $hid() ?>
    <label for="note" class="block text-sm font-medium">Note to the proposer (optional)</label>
    <input id="note" name="note" maxlength="255" class="<?= INPUT ?>">
    <div class="flex gap-2">
      <button name="decision" value="approve" class="rounded-md bg-green-700 text-white font-semibold px-4 py-2 hover:bg-green-800">Approve</button>
      <button name="decision" value="reject" class="rounded-md border border-red-300 text-red-700 font-semibold px-4 py-2 hover:bg-red-50">Reject</button>
    </div>
  </form>
</section>
<?php endif; ?>

<?php if ($ev['status'] === 'approved' || $ev['status'] === 'completed'): ?>
<section class="mb-8">
  <h2 class="font-display text-xl font-bold mb-3">Your RSVP</h2>
  <?php if ($ev['status'] === 'approved'): ?>
  <form method="post" action="<?= url('actions/event_rsvp.php') ?>" class="flex flex-wrap gap-2">
    <?= $hid() ?>
    <?php foreach (['going' => 'Going', 'maybe' => 'Maybe', 'not_going' => 'Not going'] as $k => $label): ?>
      <button name="status" value="<?= $k ?>" class="rounded-md border px-4 py-2 font-medium <?= $mine === $k ? 'bg-ink text-paper border-ink' : 'bg-white border-line hover:border-ink' ?>"><?= $label ?></button>
    <?php endforeach; ?>
  </form>
  <?php endif; ?>
  <p class="text-sm text-ink/70 mt-2"><?= $counts['going'] ?> going, <?= $counts['maybe'] ?> maybe, <?= $counts['not_going'] ?> not going</p>
</section>

<section class="mb-8">
  <h2 class="font-display text-xl font-bold mb-3">Event roles</h2>
  <?php if (!$roles): ?><p class="text-sm text-ink/70">No roles assigned yet.</p><?php endif; ?>
  <ul class="space-y-2">
  <?php foreach ($roles as $r): ?>
    <li class="flex items-center justify-between bg-white border border-line rounded-lg px-4 py-2">
      <span><span class="font-medium"><?= e($r['role_name']) ?></span>: <?= e($r['name']) ?></span>
      <?php if ($isOfficer): ?>
        <form method="post" action="<?= url('actions/event_role.php') ?>"><?= $hid() ?><input type="hidden" name="do" value="remove"><input type="hidden" name="role_id" value="<?= $r['id'] ?>"><button class="text-sm text-red-700 underline">Remove</button></form>
      <?php endif; ?>
    </li>
  <?php endforeach; ?>
  </ul>
  <?php if ($isOfficer): ?>
  <form method="post" action="<?= url('actions/event_role.php') ?>" class="mt-3 flex flex-wrap items-end gap-2">
    <?= $hid() ?><input type="hidden" name="do" value="add">
    <div><label for="ru" class="block text-xs font-medium mb-1">Member</label>
      <select id="ru" name="user_id" required class="rounded-md border border-line bg-white px-2 py-2 text-sm"><?php foreach ($members as $m): ?><option value="<?= $m['id'] ?>"><?= e($m['name']) ?></option><?php endforeach; ?></select></div>
    <div><label for="rn" class="block text-xs font-medium mb-1">Role</label>
      <input id="rn" name="role_name" list="role-list" required maxlength="60" placeholder="Emcee" class="rounded-md border border-line bg-white px-2 py-2 text-sm">
      <datalist id="role-list"><option>Emcee</option><option>Logistics</option><option>Registration</option><option>Documentation</option><option>Program</option><option>Host</option></datalist></div>
    <button class="rounded-md bg-ink text-paper px-3 py-2 text-sm font-medium">Assign role</button>
  </form>
  <?php endif; ?>
</section>

<?php if ($isOfficer && $parts): ?>
<section class="mb-8">
  <h2 class="font-display text-xl font-bold mb-3">Attendance</h2>
  <form method="post" action="<?= url('actions/event_attendance.php') ?>" class="bg-white border border-line rounded-lg p-4">
    <?= $hid() ?>
    <ul class="divide-y divide-line">
    <?php foreach ($parts as $p): ?>
      <li class="py-2"><label class="flex items-center gap-3">
        <input type="checkbox" name="attended[]" value="<?= $p['user_id'] ?>" <?= $p['attended'] ? 'checked' : '' ?> class="h-4 w-4">
        <span class="flex-1"><?= e($p['name']) ?></span>
        <span class="text-xs text-ink/60">RSVP: <?= $p['rsvp_status'] === 'not_going' ? 'not going' : $p['rsvp_status'] ?></span>
      </label></li>
    <?php endforeach; ?>
    </ul>
    <button class="mt-3 rounded-md bg-ink text-paper px-4 py-2 text-sm font-medium">Save attendance</button>
  </form>
</section>
<?php endif; ?>
<?php endif; ?>
<?php require __DIR__ . '/../includes/footer.php'; ?>
