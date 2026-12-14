<?php
require_once __DIR__ . '/../includes/auth.php';
require_guest();

$error = null;
$email = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_check();
    $email = strtolower(trim($_POST['email'] ?? ''));
    $password = $_POST['password'] ?? '';

    $st = db()->prepare('SELECT id, password_hash FROM users WHERE email = ?');
    $st->execute([$email]);
    $row = $st->fetch();

    if ($row && password_verify($password, $row['password_hash'])) {
        if (password_needs_rehash($row['password_hash'], PASSWORD_DEFAULT)) {
            db()->prepare('UPDATE users SET password_hash = ? WHERE id = ?')
                ->execute([password_hash($password, PASSWORD_DEFAULT), $row['id']]);
        }
        login_user((int) $row['id']);
        redirect('pages/dashboard.php');
    }
    $error = 'Email or password is incorrect.';
}

$pageTitle = 'Log in';
require __DIR__ . '/../includes/header.php';
?>
<div class="max-w-md mx-auto">
  <h1 class="font-display text-3xl font-bold mb-1">Log in</h1>
  <p class="text-ink/70 mb-6">See what your organizations have coming up.</p>
  <form method="post" class="space-y-4 bg-white border border-line rounded-lg p-5">
    <?= csrf_field() ?>
    <?php if ($error): ?><p class="text-sm text-red-700" role="alert"><?= e($error) ?></p><?php endif; ?>
    <div>
      <label for="email" class="block text-sm font-medium mb-1">Email</label>
      <input id="email" name="email" type="email" required autocomplete="email" value="<?= e($email) ?>"
             class="w-full rounded-md border border-line bg-white px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand">
    </div>
    <div>
      <label for="password" class="block text-sm font-medium mb-1">Password</label>
      <input id="password" name="password" type="password" required autocomplete="current-password"
             class="w-full rounded-md border border-line bg-white px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand">
    </div>
    <button class="w-full rounded-md bg-brand text-white font-semibold py-2.5 hover:bg-brand/90">Log in</button>
  </form>
  <p class="text-sm mt-4 text-center">New here? <a class="text-brand font-medium underline" href="<?= url('pages/register.php') ?>">Create an account</a></p>
</div>
<?php require __DIR__ . '/../includes/footer.php'; ?>
