<?php
require_once __DIR__ . '/../includes/events.php';
$user = require_login();

$st = db()->prepare('SELECT o.id, o.name FROM memberships m JOIN organizations o ON o.id = m.org_id WHERE m.user_id = ? ORDER BY o.name');
$st->execute([$user['id']]);
$myOrgs = $st->fetchAll();
$ids = array_column($myOrgs, 'id');
$view = ($_GET['view'] ?? '') === 'calendar' ? 'calendar' : 'list';
$org = (int) ($_GET['org'] ?? 0);
if (!in_array($org, $ids)) $org = 0;
$orgQ = $org ? '&org=' . $org : '';
$q = trim($_GET['q'] ?? '');
$qUrl = $q !== '' ? '&q=' . urlencode($q) : '';
$orgQ .= $qUrl;

$from = "FROM events e JOIN organizations o ON o.id = e.org_id
         JOIN memberships m ON m.org_id = e.org_id AND m.user_id = :uid WHERE e.status = 'approved'";
$params = ['uid' => $user['id']];
if ($org) { $from .= ' AND e.org_id = :org'; $params['org'] = $org; }

$events = []; $byDay = [];
if ($view === 'list') {
    if ($q !== '') {
        $from .= ' AND (e.title LIKE :q1 OR e.location LIKE :q2)';
        $params['q1'] = '%' . $q . '%';
        $params['q2'] = '%' . $q . '%';
    }
    $params['now'] = date('Y-m-d H:i:s');
    $params['uid2'] = $user['id'];
    $st = db()->prepare('SELECT e.*, o.name AS org_name,
        (SELECT rsvp_status FROM participation p WHERE p.event_id = e.id AND p.user_id = :uid2) AS my_rsvp ' . $from .
        ' AND COALESCE(e.end_at, e.start_at) >= :now ORDER BY e.start_at');
    $st->execute($params);
    $events = $st->fetchAll();
} else {
    $m = $_GET['m'] ?? date('Y-m');
    if (!preg_match('/^\d{4}-(0[1-9]|1[0-2])$/', $m)) $m = date('Y-m');
    $first = new DateTime($m . '-01');
    $params['from'] = $first->format('Y-m-d 00:00:00');
    $params['to'] = (clone $first)->modify('+1 month')->format('Y-m-d 00:00:00');
    $st = db()->prepare('SELECT e.id, e.title, e.start_at ' . $from . ' AND e.start_at >= :from AND e.start_at < :to ORDER BY e.start_at');
    $st->execute($params);
    foreach ($st->fetchAll() as $r) $byDay[(int) (new DateTime($r['start_at']))->format('j')][] = $r;
    $prev = (clone $first)->modify('-1 month')->format('Y-m');
    $next = (clone $first)->modify('+1 month')->format('Y-m');
}

$pageTitle = 'Events';
require __DIR__ . '/../includes/header.php';
$tab = fn($v) => $view === $v ? 'bg-ink text-paper' : 'hover:bg-white';
?>
<div class="flex flex-wrap items-end justify-between gap-3 mb-5">
  <div>
    <h1 class="font-display text-3xl font-bold">Events</h1>
    <p class="text-ink/70">Upcoming events from your organizations.</p>
  </div>
  <?php if ($myOrgs): ?><a href="<?= url('pages/event_form.php' . ($org ? '?org=' . $org : '')) ?>" class="rounded-md bg-brand text-white font-semibold px-4 py-2 hover:bg-brand/90">New event</a><?php endif; ?>
</div>

<?php if (!$myOrgs): ?>
  <div class="bg-white border border-line rounded-lg p-6">
    <p class="font-medium">Join an organization to see its events.</p>
    <a href="<?= url('pages/orgs.php') ?>" class="inline-block mt-3 text-brand underline">Find organizations</a>
  </div>
<?php else: ?>
<div class="flex flex-wrap items-center gap-3 mb-5">
  <div class="inline-flex rounded-md border border-line overflow-hidden text-sm">
    <a class="px-3 py-1.5 <?= $tab('list') ?>" href="<?= url('pages/events.php?view=list' . $orgQ) ?>">List</a>
    <a class="px-3 py-1.5 border-l border-line <?= $tab('calendar') ?>" href="<?= url('pages/events.php?view=calendar' . $orgQ) ?>">Calendar</a>
  </div>
  <form method="get" class="flex gap-2">
    <input type="hidden" name="view" value="<?= $view ?>">
    <?php if ($q !== ''):?><input type="hidden" name="q" value="<?= e($q) ?>"><?php endif; ?>
    <label class="sr-only" for="org">Organization</label>
    <select id="org" name="org" onchange="this.form.submit()" class="rounded-md border border-line bg-white px-2 py-1.5 text-sm">
      <option value="0">All my organizations</option>
      <?php foreach ($myOrgs as $o): ?><option value="<?= $o['id'] ?>" <?= $org == $o['id'] ? 'selected' : '' ?>><?= e($o['name']) ?></option><?php endforeach; ?>
    </select>
    <noscript><button class="rounded-md border px-3 text-sm">Filter</button></noscript>
  </form>
  <form method="get" class="flex gap-2">
    <input type="hidden" name="view" value="<?= $view ?>">
    <?php if ($org): ?><input type="hidden" name="org" value="<?= $org ?>"><?php endif; ?>
    <label for="q" class="sr-only">Search events</label>
    <input id="q" name="q" type="text" value="<?= e($q) ?>" placeholder="Search events" class="rounded-md border border-line bg-white px-3 py-1.5 text-sm">
    <button class="rounded-md border border-line px-3 py-1.5 text-sm hover:bg-white">Search</button>
  </form>
</div>

<?php if ($view === 'list'): ?>
  <?php if (!$events): ?>
    <div class="bg-white border border-line rounded-lg p-6 text-center">
      <p class="font-medium">No upcoming events.</p>
      <p class="text-sm text-ink/70 mt-1">Propose one and an officer will review it.</p>
    </div>
  <?php else: ?>
  <ul class="space-y-3">
    <?php foreach ($events as $ev): $d = new DateTime($ev['start_at']); ?>
    <li>
      <a href="<?= url('pages/event_detail.php?id=' . $ev['id']) ?>" class="flex gap-4 bg-white border border-line rounded-lg p-4 hover:border-ink">
        <div class="w-14 shrink-0 text-center">
          <div class="text-xs font-semibold text-brand"><?= $d->format('M') ?></div>
          <div class="font-display text-2xl font-bold leading-none"><?= $d->format('j') ?></div>
        </div>
        <div class="min-w-0 flex-1">
          <p class="font-display text-lg font-bold truncate"><?= e($ev['title']) ?></p>
          <p class="text-sm text-ink/70"><?= e(fmt_when($ev['start_at'], $ev['end_at'])) ?></p>
          <p class="text-sm text-ink/60 truncate"><?= e($ev['org_name']) ?><?= $ev['location'] ? ', ' . e($ev['location']) : '' ?></p>
        </div>
        <?php if ($ev['my_rsvp']): ?><span class="self-start rounded-full bg-brand/10 text-brand px-2.5 py-0.5 text-xs font-semibold"><?= $ev['my_rsvp'] === 'not_going' ? 'Not going' : ucfirst($ev['my_rsvp']) ?></span><?php endif; ?>
      </a>
    </li>
    <?php endforeach; ?>
  </ul>
  <?php endif; ?>
<?php else: $lead = (int) $first->format('w'); $days = (int) $first->format('t'); ?>
  <div class="flex items-center justify-between mb-3">
    <a class="rounded-md border border-line px-3 py-1 hover:bg-white" href="<?= url('pages/events.php?view=calendar&m=' . $prev . $orgQ) ?>" aria-label="Previous month">Prev</a>
    <h2 class="font-display text-xl font-bold"><?= $first->format('F Y') ?></h2>
    <a class="rounded-md border border-line px-3 py-1 hover:bg-white" href="<?= url('pages/events.php?view=calendar&m=' . $next . $orgQ) ?>" aria-label="Next month">Next</a>
  </div>
  <div class="grid grid-cols-7 gap-px bg-line border border-line rounded-lg overflow-hidden text-xs">
    <?php foreach (['Sun','Mon','Tue','Wed','Thu','Fri','Sat'] as $w): ?><div class="bg-paper py-1.5 text-center font-semibold"><?= $w ?></div><?php endforeach; ?>
    <?php for ($i = 0; $i < $lead; $i++): ?><div class="bg-paper/60 min-h-[4.5rem]"></div><?php endfor; ?>
    <?php for ($d = 1; $d <= $days; $d++): $today = $first->format('Y-m') === date('Y-m') && $d === (int) date('j'); ?>
      <div class="bg-white min-h-[4.5rem] p-1 <?= $today ? 'ring-2 ring-inset ring-gold' : '' ?>">
        <div class="font-semibold <?= $today ? 'text-brand' : 'text-ink/60' ?>"><?= $d ?></div>
        <?php foreach ($byDay[$d] ?? [] as $ev): ?>
          <a href="<?= url('pages/event_detail.php?id=' . $ev['id']) ?>" title="<?= e($ev['title']) ?>" class="block truncate rounded bg-brand/10 text-brand px-1 mb-0.5 hover:bg-brand/20"><?= e($ev['title']) ?></a>
        <?php endforeach; ?>
      </div>
    <?php endfor; ?>
  </div>
<?php endif; ?>
<?php endif; ?>
<?php require __DIR__ . '/../includes/footer.php'; ?>
