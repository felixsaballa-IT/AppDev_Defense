<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();

$orgId = (int) ($_GET['id'] ?? 0);
$st = db()->prepare('SELECT o.*, u.name AS creator FROM organizations o JOIN users u ON u.id = o.created_by WHERE o.id = ?');
$st->execute([$orgId]);
$org = $st->fetch();
if (!$org) { http_response_code(404); flash('That organization does not exist.', 'error'); redirect('pages/orgs.php'); }

$myRole = org_role($orgId, $user['id']);
$isOfficer = $myRole === 'officer' || is_admin();

$st = db()->prepare('SELECT u.id, u.name, u.student_id, m.role, m.position, m.joined_at
                     FROM memberships m JOIN users u ON u.id = m.user_id
                     WHERE m.org_id = ? ORDER BY m.role = "officer" DESC, u.name');
$st->execute([$orgId]);
$members = $st->fetchAll();

$pageTitle = $org['name'];
require __DIR__ . '/../includes/header.php';
?>
<a href="<?= url('pages/orgs.php') ?>" class="text-sm text-brand underline">All organizations</a>
<div class="flex flex-wrap items-start justify-between gap-4 mt-2 mb-6">
  <div class="max-w-2xl">
    <h1 class="font-display text-3xl font-bold"><?= e($org['name']) ?></h1>
    <p class="text-ink/70 mt-2 whitespace-pre-line"><?= e($org['description']) ?: 'No description yet.' ?></p>
    <p class="text-xs text-ink/50 mt-2">Created by <?= e($org['creator']) ?></p>
  </div>
  <div>
    <?php if (!$myRole): ?>
      <form method="post" action="<?= url('actions/org_join.php') ?>">
        <?= csrf_field() ?><input type="hidden" name="org_id" value="<?= $orgId ?>">
        <button class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90">Join organization</button>
      </form>
    <?php else: ?>
      <form method="post" action="<?= url('actions/org_leave.php') ?>" onsubmit="return confirm('Leave this organization?')">
        <?= csrf_field() ?><input type="hidden" name="org_id" value="<?= $orgId ?>">
        <button class="rounded-md border border-line px-4 py-2 hover:bg-white">Leave</button>
      </form>
    <?php endif; ?>
  </div>
</div>

<h2 class="font-display text-xl font-bold mb-3">Members (<?= count($members) ?>)</h2>
<ul class="space-y-3">
<?php foreach ($members as $m): ?>
  <li class="bg-white border border-line rounded-lg p-4">
    <?php if ($isOfficer): ?>
      <form method="post" action="<?= url('actions/member_update.php') ?>" class="flex flex-wrap items-end gap-3">
        <?= csrf_field() ?>
        <input type="hidden" name="org_id" value="<?= $orgId ?>">
        <input type="hidden" name="user_id" value="<?= (int) $m['id'] ?>">
        <div class="min-w-[10rem] flex-1">
          <p class="font-medium"><?= e($m['name']) ?><?= $m['id'] == $user['id'] ? ' (you)' : '' ?></p>
          <p class="text-xs text-ink/60"><?= e($m['student_id']) ?></p>
        </div>
        <div>
          <label class="block text-xs font-medium mb-1" for="pos<?= $m['id'] ?>">Position</label>
          <input id="pos<?= $m['id'] ?>" name="position" maxlength="60" value="<?= e($m['position']) ?>" placeholder="e.g. President"
                 class="w-40 rounded-md border border-line px-2 py-1.5 text-sm focus:outline-none focus:ring-2 focus:ring-brand">
        </div>
        <div>
          <label class="block text-xs font-medium mb-1" for="role<?= $m['id'] ?>">Access</label>
          <select id="role<?= $m['id'] ?>" name="role" class="rounded-md border border-line px-2 py-1.5 text-sm focus:outline-none focus:ring-2 focus:ring-brand">
            <option value="member" <?= $m['role'] === 'member' ? 'selected' : '' ?>>Member</option>
            <option value="officer" <?= $m['role'] === 'officer' ? 'selected' : '' ?>>Officer</option>
          </select>
        </div>
        <div class="flex gap-2">
          <button class="rounded-md bg-ink text-paper px-3 py-1.5 text-sm font-medium hover:bg-ink/90">Save</button>
          <?php if ($m['id'] != $user['id']): ?>
            <button formaction="<?= url('actions/member_remove.php') ?>" onclick="return confirm(<?= e(json_encode('Remove ' . $m['name'] . ' from this organization?')) ?>)"
                    class="rounded-md border border-red-300 text-red-700 px-3 py-1.5 text-sm hover:bg-red-50">Remove</button>
          <?php endif; ?>
        </div>
      </form>
    <?php else: ?>
      <div class="flex flex-wrap items-center justify-between gap-2">
        <div>
          <p class="font-medium"><?= e($m['name']) ?><?= $m['id'] == $user['id'] ? ' (you)' : '' ?></p>
          <p class="text-xs text-ink/60"><?= e($m['position'] ?: 'Member') ?></p>
        </div>
        <?php if ($m['role'] === 'officer'): ?><span class="rounded-full bg-gold px-2.5 py-0.5 text-xs font-semibold">Officer</span><?php endif; ?>
      </div>
    <?php endif; ?>
  </li>
<?php endforeach; ?>
</ul>
<?php require __DIR__ . '/../includes/footer.php'; ?>
