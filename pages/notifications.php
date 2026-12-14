<?php
require_once __DIR__ . '/../includes/events.php';
$user = require_login();
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_check();
    db()->prepare('UPDATE notifications SET is_read = 1 WHERE user_id = ?')->execute([$user['id']]);
    redirect('pages/notifications.php');
}
$st = db()->prepare('SELECT message, is_read, created_at FROM notifications WHERE user_id = ? ORDER BY id DESC LIMIT 50');
$st->execute([$user['id']]);
$items = $st->fetchAll();
$hasUnread = (bool) array_filter($items, fn($i) => !$i['is_read']);

$pageTitle = 'Alerts';
require __DIR__ . '/../includes/header.php';
?>
<div class="flex flex-wrap items-end justify-between gap-3 mb-6">
  <h1 class="font-display text-3xl font-bold">Alerts</h1>
  <?php if ($hasUnread): ?><form method="post"><?= csrf_field() ?><button class="rounded-md border border-ink px-4 py-2 text-sm font-medium hover:bg-ink hover:text-paper">Mark all as read</button></form><?php endif; ?>
</div>
<?php if (!$items): ?>
  <div class="bg-white border border-line rounded-lg p-6 text-center"><p class="font-medium">No alerts yet.</p><p class="text-sm text-ink/70 mt-1">You'll see proposal reviews and event changes here.</p></div>
<?php else: ?>
<ul class="space-y-2">
<?php foreach ($items as $i): ?>
  <li class="bg-white border rounded-lg px-4 py-3 <?= $i['is_read'] ? 'border-line' : 'border-gold' ?>">
    <p class="<?= $i['is_read'] ? '' : 'font-medium' ?>"><?= e($i['message']) ?></p>
    <p class="text-xs text-ink/50 mt-1"><?= e((new DateTime($i['created_at']))->format('M j, g:i A')) ?></p>
  </li>
<?php endforeach; ?>
</ul>
<?php endif; ?>
<?php require __DIR__ . '/../includes/footer.php'; ?>
