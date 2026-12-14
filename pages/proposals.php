<?php
require_once __DIR__ . '/../includes/events.php';
$user = require_login();

$st = db()->prepare("SELECT e.id, e.title, e.start_at, o.name AS org_name, p.name AS proposer
    FROM events e JOIN organizations o ON o.id = e.org_id JOIN users p ON p.id = e.proposed_by
    JOIN memberships m ON m.org_id = e.org_id AND m.user_id = ? AND m.role = 'officer'
    WHERE e.status = 'proposed' ORDER BY e.created_at");
$st->execute([$user['id']]);
$pending = $st->fetchAll();

$st = db()->prepare('SELECT e.id, e.title, e.status, e.review_note, o.name AS org_name FROM events e JOIN organizations o ON o.id = e.org_id
    WHERE e.proposed_by = ? ORDER BY e.created_at DESC LIMIT 30');
$st->execute([$user['id']]);
$mine = $st->fetchAll();

$pageTitle = 'Proposals';
require __DIR__ . '/../includes/header.php';
?>
<div class="flex flex-wrap items-end justify-between gap-3 mb-6">
  <div><h1 class="font-display text-3xl font-bold">Proposals</h1><p class="text-ink/70">Event ideas waiting for review, and the ones you've sent.</p></div>
  <a href="<?= url('pages/event_form.php') ?>" class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90">Propose an event</a>
</div>

<?php if ($pending || is_admin()): ?>
<h2 class="font-display text-xl font-bold mb-3">Waiting for your review</h2>
<?php if (!$pending): ?><p class="text-sm text-ink/70 mb-8">Nothing to review.</p><?php else: ?>
<ul class="space-y-3 mb-8">
<?php foreach ($pending as $p): ?>
  <li><a href="<?= url('pages/event_detail.php?id=' . $p['id']) ?>" class="block bg-white border border-gold rounded-lg p-4 hover:border-ink">
    <p class="font-display text-lg font-bold"><?= e($p['title']) ?></p>
    <p class="text-sm text-ink/70"><?= e($p['org_name']) ?>, proposed by <?= e($p['proposer']) ?>, on <?= e((new DateTime($p['start_at']))->format('M j, Y')) ?></p>
  </a></li>
<?php endforeach; ?>
</ul>
<?php endif; endif; ?>

<h2 class="font-display text-xl font-bold mb-3">Your proposals</h2>
<?php if (!$mine): ?>
  <div class="bg-white border border-line rounded-lg p-6 text-center"><p class="font-medium">You haven't proposed an event yet.</p></div>
<?php else: ?>
<ul class="space-y-3">
<?php foreach ($mine as $p): ?>
  <li><a href="<?= url('pages/event_detail.php?id=' . $p['id']) ?>" class="flex flex-wrap items-center justify-between gap-2 bg-white border border-line rounded-lg p-4 hover:border-ink">
    <div><p class="font-medium"><?= e($p['title']) ?></p><p class="text-sm text-ink/70"><?= e($p['org_name']) ?><?= $p['review_note'] ? ': ' . e($p['review_note']) : '' ?></p></div>
    <?= status_badge($p['status']) ?>
  </a></li>
<?php endforeach; ?>
</ul>
<?php endif; ?>
<?php require __DIR__ . '/../includes/footer.php'; ?>
