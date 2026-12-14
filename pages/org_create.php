<?php
require_once __DIR__ . '/../includes/auth.php';
$user = require_login();

$errors = [];
$name = $desc = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_check();
    $name = trim($_POST['name'] ?? '');
    $desc = trim($_POST['description'] ?? '');

    if (mb_strlen($name) < 3 || mb_strlen($name) > 120) $errors['name'] = 'Use 3 to 120 characters for the name.';
    if (mb_strlen($desc) > 1000) $errors['description'] = 'Keep the description under 1000 characters.';
    if (!$errors) {
        $st = db()->prepare('SELECT 1 FROM organizations WHERE name = ?');
        $st->execute([$name]);
        if ($st->fetch()) $errors['name'] = 'An organization with this name already exists.';
    }

    if (!$errors) {
        $pdo = db();
        $pdo->beginTransaction();
        $pdo->prepare('INSERT INTO organizations (name, description, created_by) VALUES (?, ?, ?)')
            ->execute([$name, $desc, $user['id']]);
        $orgId = (int) $pdo->lastInsertId();
        $pdo->prepare("INSERT INTO memberships (user_id, org_id, role, position) VALUES (?, ?, 'officer', 'Founder')")
            ->execute([$user['id'], $orgId]);
        $pdo->commit();
        flash('Organization created. You are its first officer.');
        redirect('pages/org_detail.php?id=' . $orgId);
    }
}

$pageTitle = 'Create organization';
require __DIR__ . '/../includes/header.php';
?>
<div class="max-w-lg mx-auto">
  <h1 class="font-display text-3xl font-bold mb-1">Create an organization</h1>
  <p class="text-ink/70 mb-6">You will become its first officer and can assign roles to others.</p>
  <form method="post" class="space-y-4 bg-white border border-line rounded-lg p-5">
    <?= csrf_field() ?>
    <div>
      <label for="name" class="block text-sm font-medium mb-1">Organization name</label>
      <input id="name" name="name" required maxlength="120" value="<?= e($name) ?>"
             class="w-full rounded-md border <?= isset($errors['name']) ? 'border-red-400' : 'border-line' ?> px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand">
      <?php if (isset($errors['name'])): ?><p class="mt-1 text-sm text-red-700"><?= e($errors['name']) ?></p><?php endif; ?>
    </div>
    <div>
      <label for="description" class="block text-sm font-medium mb-1">Description</label>
      <textarea id="description" name="description" rows="4" maxlength="1000"
                class="w-full rounded-md border <?= isset($errors['description']) ? 'border-red-400' : 'border-line' ?> px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand"><?= e($desc) ?></textarea>
      <?php if (isset($errors['description'])): ?><p class="mt-1 text-sm text-red-700"><?= e($errors['description']) ?></p><?php endif; ?>
    </div>
    <div class="flex gap-3">
      <button class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90">Create organization</button>
      <a href="<?= url('pages/orgs.php') ?>" class="rounded-md border border-line px-4 py-2 hover:bg-white">Cancel</a>
    </div>
  </form>
</div>
<?php require __DIR__ . '/../includes/footer.php'; ?>
