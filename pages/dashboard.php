<?php
require_once __DIR__ . '/../includes/events.php';
$user = require_login();

$st = db()->prepare('SELECT o.id, o.name, m.role, m.position FROM memberships m JOIN organizations o ON o.id = m.org_id WHERE m.user_id = ? ORDER BY o.name');
$st->execute([$user['id']]);
$mine = $st->fetchAll();

$st = db()->prepare("SELECT e.id, e.title, e.start_at, e.end_at, o.name AS org_name FROM events e
    JOIN organizations o ON o.id = e.org_id JOIN memberships m ON m.org_id = e.org_id AND m.user_id = ?
    WHERE e.status = 'approved' AND COALESCE(e.end_at, e.start_at) >= ? ORDER BY e.start_at LIMIT 5");
$st->execute([$user['id'], date('Y-m-d H:i:s')]);
$upcoming = $st->fetchAll();

$st = db()->prepare("SELECT COUNT(*) FROM events e JOIN memberships m ON m.org_id = e.org_id AND m.user_id = ? AND m.role = 'officer' WHERE e.status = 'proposed'");
$st->execute([$user['id']]);
$pending = (int) $st->fetchColumn();

$st = db()->prepare("SELECT COUNT(*) FROM participation p JOIN events e ON e.id = p.event_id WHERE p.user_id = ? AND p.attended = 1");
$st->execute([$user['id']]);
$attended = (int) $st->fetchColumn();

$pageTitle = 'Dashboard';
require __DIR__ . '/../includes/header.php';
?>
<h1 class="font-display text-3xl font-bold mb-1">Hi, <?= e(explode(' ', $user['name'])[0]) ?></h1>
<p class="text-ink/70 mb-6">Student ID <?= e($user['student_id']) ?></p>
<?php if (is_admin()): ?>
<form method="post" action="<?= url('pages/backup.php') ?>" class="mb-6">
  <?= csrf_field() ?>
  <button type="submit" class="rounded-md border border-ink px-4 py-2 hover:bg-ink hover:text-paper">Backup database</button>
</form>
<?php endif; ?>

<div class="grid gap-3 sm:grid-cols-3 mb-8">
  <a href="<?= url('pages/orgs.php') ?>" class="bg-white border border-line rounded-lg p-4 hover:border-ink"><p class="font-display text-3xl font-bold"><?= count($mine) ?></p><p class="text-sm text-ink/70">Organizations joined</p></a>
  <a href="<?= url('pages/proposals.php') ?>" class="bg-white border <?= $pending ? 'border-gold' : 'border-line' ?> rounded-lg p-4 hover:border-ink"><p class="font-display text-3xl font-bold"><?= $pending ?></p><p class="text-sm text-ink/70">Proposals to review</p></a>
  <div class="bg-white border border-line rounded-lg p-4"><p class="font-display text-3xl font-bold"><?= $attended ?></p><p class="text-sm text-ink/70">Events attended</p></div>
</div>

<div class="flex items-center justify-between mb-3">
  <h2 class="font-display text-xl font-bold">Upcoming events</h2>
  <a href="<?= url('pages/events.php') ?>" class="text-sm text-brand underline">See all</a>
</div>
<?php if (!$upcoming): ?>
  <div class="bg-white border border-line rounded-lg p-5 mb-8"><p class="font-medium">Nothing coming up.</p><p class="text-sm text-ink/70 mt-1"><?= $mine ? 'Propose an event for your organization.' : 'Join an organization to see its events.' ?></p></div>
<?php else: ?>
  <ul class="space-y-2 mb-8">
  <?php foreach ($upcoming as $ev): ?>
    <li><a href="<?= url('pages/event_detail.php?id=' . $ev['id']) ?>" class="block bg-white border border-line rounded-lg px-4 py-3 hover:border-ink">
      <p class="font-medium"><?= e($ev['title']) ?></p>
      <p class="text-sm text-ink/70"><?= e(fmt_when($ev['start_at'], $ev['end_at'])) ?>, <?= e($ev['org_name']) ?></p>
    </a></li>
  <?php endforeach; ?>
  </ul>
<?php endif; ?>

<div class="flex items-center justify-between mb-3">
  <h2 class="font-display text-xl font-bold">Your organizations</h2>
  <a href="<?= url('pages/orgs.php') ?>" class="text-sm text-brand underline">Browse all</a>
</div>
<?php if (!$mine): ?>
  <div class="bg-white border border-line rounded-lg p-5">
    <p class="font-medium">You haven't joined an organization yet.</p>
    <div class="flex gap-3 mt-3">
      <a href="<?= url('pages/orgs.php') ?>" class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90">Find organizations</a>
      <a href="<?= url('pages/org_create.php') ?>" class="rounded-md border border-ink px-4 py-2 hover:bg-ink hover:text-paper">Create one</a>
    </div>
  </div>
<?php else: ?>
  <ul class="grid gap-3 sm:grid-cols-2">
  <?php foreach ($mine as $o): ?>
    <li><a href="<?= url('pages/org_detail.php?id=' . $o['id']) ?>" class="block bg-white border border-line rounded-lg p-4 hover:border-ink">
      <p class="font-display text-lg font-bold"><?= e($o['name']) ?></p>
      <p class="text-sm text-ink/70"><?= e($o['position'] ?: ucfirst($o['role'])) ?><?= $o['role'] === 'officer' ? ' (officer)' : '' ?></p>
    </a></li>
  <?php endforeach; ?>
  </ul>
<?php endif; ?>
<?php require __DIR__ . '/../includes/footer.php'; ?>
