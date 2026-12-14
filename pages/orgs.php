<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();

$q = trim($_GET['q'] ?? '');
$sql = 'SELECT o.id, o.name, o.description,
               (SELECT COUNT(*) FROM memberships WHERE org_id = o.id) AS member_count,
               m.role AS my_role
        FROM organizations o
        LEFT JOIN memberships m ON m.org_id = o.id AND m.user_id = :uid';
$params = ['uid' => $user['id']];
if ($q !== '') { $sql .= ' WHERE o.name LIKE :q1 OR o.description LIKE :q2'; $params['q1'] = $params['q2'] = '%' . $q . '%'; }
$sql .= ' ORDER BY o.name';
$st = db()->prepare($sql);
$st->execute($params);
$orgs = $st->fetchAll();

$pageTitle = 'Organizations';
require __DIR__ . '/../includes/header.php';
?>
<div class="flex flex-wrap items-end justify-between gap-3 mb-6">
  <div>
    <h1 class="font-display text-3xl font-bold">Organizations</h1>
    <p class="text-ink/70">Find your organization and join it, or start a new one.</p>
  </div>
  <a href="<?= url('pages/org_create.php') ?>" class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90">Create organization</a>
</div>

<form method="get" class="mb-6 flex gap-2">
  <label for="q" class="sr-only">Search organizations</label>
  <input id="q" name="q" value="<?= e($q) ?>" placeholder="Search by name or description"
         class="flex-1 rounded-md border border-line bg-white px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand">
  <button class="rounded-md border border-ink px-4 py-2 font-medium hover:bg-ink hover:text-paper">Search</button>
</form>

<?php if (!$orgs): ?>
  <div class="bg-white border border-line rounded-lg p-6 text-center">
    <p class="font-medium"><?= $q !== '' ? 'No organizations match "' . e($q) . '".' : 'No organizations yet.' ?></p>
    <p class="text-sm text-ink/70 mt-1">Create the first one and invite your members.</p>
  </div>
<?php else: ?>
  <ul class="grid gap-4 sm:grid-cols-2">
  <?php foreach ($orgs as $o): ?>
    <li class="bg-white border border-line rounded-lg p-5 flex flex-col">
      <div class="flex items-start justify-between gap-3">
        <h2 class="font-display text-xl font-bold"><a class="hover:underline" href="<?= url('pages/org_detail.php?id=' . $o['id']) ?>"><?= e($o['name']) ?></a></h2>
        <?php if ($o['my_role']): ?>
          <span class="shrink-0 rounded-full px-2.5 py-0.5 text-xs font-semibold <?= $o['my_role'] === 'officer' ? 'bg-gold text-ink' : 'bg-brand/10 text-brand' ?>"><?= $o['my_role'] === 'officer' ? 'Officer' : 'Member' ?></span>
        <?php endif; ?>
      </div>
      <p class="text-sm text-ink/70 mt-2 flex-1"><?= e(mb_strimwidth($o['description'] ?? '', 0, 140, '...')) ?: 'No description yet.' ?></p>
      <div class="flex items-center justify-between mt-4 text-sm">
        <span class="text-ink/60"><?= (int) $o['member_count'] ?> member<?= $o['member_count'] == 1 ? '' : 's' ?></span>
        <?php if ($o['my_role']): ?>
          <a class="text-brand font-medium underline" href="<?= url('pages/org_detail.php?id=' . $o['id']) ?>">Open</a>
        <?php else: ?>
          <form method="post" action="<?= url('actions/org_join.php') ?>">
            <?= csrf_field() ?><input type="hidden" name="org_id" value="<?= (int) $o['id'] ?>">
            <button class="rounded-md bg-ink text-paper px-3 py-1.5 font-medium hover:bg-ink/90">Join</button>
          </form>
        <?php endif; ?>
      </div>
    </li>
  <?php endforeach; ?>
  </ul>
<?php endif; ?>
<?php require __DIR__ . '/../includes/footer.php'; ?>
