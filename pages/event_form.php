<?php
require_once __DIR__ . '/../includes/events.php';
$user = require_login();

$id = (int) ($_GET['id'] ?? 0);
$ev = null;
if ($id) {
    $ev = load_event($id);
    if (!$ev) { flash('That event does not exist.', 'error'); redirect('pages/events.php'); }
    $own = (int) $ev['proposed_by'] === (int) $user['id'] && $ev['status'] === 'proposed';
    if (!is_officer_of((int) $ev['org_id']) && !$own) { flash('You cannot edit this event.', 'error'); redirect('pages/event_detail.php?id=' . $id); }
}

$st = db()->prepare('SELECT o.id, o.name, m.role FROM memberships m JOIN organizations o ON o.id = m.org_id WHERE m.user_id = ? ORDER BY o.name');
$st->execute([$user['id']]);
$myOrgs = $st->fetchAll();

$dtv = fn($v) => $v ? (new DateTime($v))->format('Y-m-d\TH:i') : '';
$f = [
    'org_id' => (int) ($ev['org_id'] ?? $_GET['org'] ?? 0),
    'title' => $ev['title'] ?? '', 'description' => $ev['description'] ?? '', 'location' => $ev['location'] ?? '',
    'start_at' => $dtv($ev['start_at'] ?? null), 'end_at' => $dtv($ev['end_at'] ?? null),
];
$errors = [];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_check();
    if (!$ev) $f['org_id'] = (int) ($_POST['org_id'] ?? 0);
    foreach (['title', 'description', 'location', 'start_at', 'end_at'] as $k) $f[$k] = trim($_POST[$k] ?? '');

    if (!$ev && !is_member_of($f['org_id'])) $errors['org_id'] = 'Choose one of your organizations.';
    if (mb_strlen($f['title']) < 3 || mb_strlen($f['title']) > 150) $errors['title'] = 'Use 3 to 150 characters.';
    if (mb_strlen($f['description']) > 2000) $errors['description'] = 'Keep it under 2000 characters.';
    if (mb_strlen($f['location']) > 150) $errors['location'] = 'Keep it under 150 characters.';
    $start = parse_dt($f['start_at']);
    $end = $f['end_at'] !== '' ? parse_dt($f['end_at']) : null;
    if (!$start) $errors['start_at'] = 'Enter a start date and time.';
    if ($f['end_at'] !== '' && !$end) $errors['end_at'] = 'Enter a valid end date and time.';
    if ($start && $end && $end < $start) $errors['end_at'] = 'End must be after the start.';

    if (!$errors) {
        if ($ev) {
            db()->prepare('UPDATE events SET title=?, description=?, location=?, start_at=?, end_at=? WHERE id=?')
                ->execute([$f['title'], $f['description'], $f['location'], $start, $end, $id]);
            flash('Event updated.');
            redirect('pages/event_detail.php?id=' . $id);
        }
        $officer = is_officer_of($f['org_id']);
        db()->prepare('INSERT INTO events (org_id, title, description, location, start_at, end_at, status, proposed_by, reviewed_by) VALUES (?,?,?,?,?,?,?,?,?)')
            ->execute([$f['org_id'], $f['title'], $f['description'], $f['location'], $start, $end,
                       $officer ? 'approved' : 'proposed', $user['id'], $officer ? $user['id'] : null]);
        $newId = (int) db()->lastInsertId();
        if (!$officer) notify_officers($f['org_id'], $user['name'] . ' proposed "' . $f['title'] . '". Review it in Proposals.', (int) $user['id']);
        flash($officer ? 'Event created and published.' : 'Proposal sent. Officers will review it.');
        redirect('pages/event_detail.php?id=' . $newId);
    }
}

$pageTitle = $ev ? 'Edit event' : 'New event';
require __DIR__ . '/../includes/header.php';
$err = fn($k) => isset($errors[$k]) ? '<p class="mt-1 text-sm text-red-700">' . e($errors[$k]) . '</p>' : '';
?>
<div class="max-w-xl mx-auto">
  <h1 class="font-display text-3xl font-bold mb-1"><?= $ev ? 'Edit event' : 'New event' ?></h1>
  <?php if (!$ev): ?><p class="text-ink/70 mb-6">Officers publish events right away. Members' events go to officers for review.</p><?php else: ?><div class="mb-6"></div><?php endif; ?>
  <form method="post" class="space-y-4 bg-white border border-line rounded-lg p-5">
    <?= csrf_field() ?>
    <div>
      <label for="org_id" class="block text-sm font-medium mb-1">Organization</label>
      <?php if ($ev): ?>
        <p class="py-2"><?= e($ev['org_name']) ?></p>
      <?php else: ?>
        <select id="org_id" name="org_id" required class="<?= INPUT ?>">
          <option value="">Choose an organization</option>
          <?php foreach ($myOrgs as $o): ?><option value="<?= $o['id'] ?>" <?= $f['org_id'] == $o['id'] ? 'selected' : '' ?>><?= e($o['name']) ?><?= $o['role'] === 'officer' ? ' (officer)' : '' ?></option><?php endforeach; ?>
        </select><?= $err('org_id') ?>
      <?php endif; ?>
    </div>
    <div><label for="title" class="block text-sm font-medium mb-1">Title</label>
      <input id="title" name="title" required maxlength="150" value="<?= e($f['title']) ?>" class="<?= INPUT ?>"><?= $err('title') ?></div>
    <div class="grid gap-4 sm:grid-cols-2">
      <div><label for="start_at" class="block text-sm font-medium mb-1">Starts</label>
        <input id="start_at" name="start_at" type="datetime-local" required value="<?= e($f['start_at']) ?>" class="<?= INPUT ?>"><?= $err('start_at') ?></div>
      <div><label for="end_at" class="block text-sm font-medium mb-1">Ends (optional)</label>
        <input id="end_at" name="end_at" type="datetime-local" value="<?= e($f['end_at']) ?>" class="<?= INPUT ?>"><?= $err('end_at') ?></div>
    </div>
    <div><label for="location" class="block text-sm font-medium mb-1">Location</label>
      <input id="location" name="location" maxlength="150" value="<?= e($f['location']) ?>" class="<?= INPUT ?>"><?= $err('location') ?></div>
    <div><label for="description" class="block text-sm font-medium mb-1">Description</label>
      <textarea id="description" name="description" rows="4" maxlength="2000" class="<?= INPUT ?>"><?= e($f['description']) ?></textarea><?= $err('description') ?></div>
    <div class="flex gap-3">
      <button class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90"><?= $ev ? 'Save changes' : 'Submit event' ?></button>
      <a href="<?= url($ev ? 'pages/event_detail.php?id=' . $id : 'pages/events.php') ?>" class="rounded-md border border-line px-4 py-2 hover:bg-white">Cancel</a>
    </div>
  </form>
</div>
<?php require __DIR__ . '/../includes/footer.php'; ?>
