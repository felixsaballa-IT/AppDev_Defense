<?php
require_once __DIR__ . '/events.php';
$user = current_user();
$flash = flash();
$unread = $user ? unread_count((int) $user['id']) : 0;
$pageTitle = $pageTitle ?? 'Org Tracker';
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><?= e($pageTitle) ?> | Org Tracker</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:wght@500;700&family=Figtree:wght@400;500;600&display=swap" rel="stylesheet">
<script src="https://cdn.tailwindcss.com"></script>
<script>
tailwind.config = { theme: { extend: {
  colors: { ink:'#1b2a41', paper:'#f7f5f0', brand:'#2457d6', gold:'#f2b632', line:'#dcd8cd' },
  fontFamily: { display:['"Bricolage Grotesque"','system-ui','sans-serif'], sans:['Figtree','system-ui','sans-serif'] }
}}}
</script>
</head>
<body class="bg-paper text-ink font-sans min-h-screen flex flex-col">
<header class="bg-ink text-paper">
  <nav class="max-w-5xl mx-auto px-4 py-3 flex flex-wrap items-center justify-between gap-x-5 gap-y-2">
    <a href="<?= url($user ? 'pages/dashboard.php' : 'index.php') ?>" class="font-display text-xl font-bold tracking-tight">Org Tracker</a>
    <div class="flex flex-wrap items-center gap-x-4 gap-y-2 text-sm">
      <?php if ($user): ?>
        <a href="<?= url('pages/events.php') ?>" class="hover:underline">Events</a>
        <a href="<?= url('pages/proposals.php') ?>" class="hover:underline">Proposals</a>
        <a href="<?= url('pages/orgs.php') ?>" class="hover:underline">Organizations</a>
        <a href="<?= url('pages/notifications.php') ?>" class="hover:underline">Alerts<?php if ($unread): ?> <span class="ml-0.5 rounded-full bg-gold text-ink px-1.5 text-xs font-bold"><?= $unread ?></span><?php endif; ?></a>
        <form action="<?= url('pages/logout.php') ?>" method="POST" class="inline">
          <?= csrf_field() ?>
          <button type="submit" class="rounded-md border border-paper/30 px-3 py-1.5 hover:bg-paper/10">Log out</button>
        </form>
      <?php else: ?>
        <a href="<?= url('pages/login.php') ?>" class="hover:underline">Log in</a>
        <a href="<?= url('pages/register.php') ?>" class="rounded-md bg-gold text-ink font-semibold px-3 py-1.5 hover:brightness-95">Create account</a>
      <?php endif; ?>
    </div>
  </nav>
</header>
<main class="flex-1 w-full max-w-5xl mx-auto px-4 py-8">
<?php if ($flash): ?>
  <div role="alert" class="mb-6 rounded-md border px-4 py-3 text-sm <?= $flash['type'] === 'error' ? 'border-red-300 bg-red-50 text-red-800' : 'border-brand/30 bg-brand/5 text-ink' ?>">
    <?= e($flash['msg']) ?>
  </div>
<?php endif; ?>
