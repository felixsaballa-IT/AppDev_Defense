<?php
require_once __DIR__ . '/../includes/auth.php';
require_guest();

$errors = [];
$old = ['name' => '', 'email' => '', 'student_id' => ''];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_check();
    $old['name']       = trim($_POST['name'] ?? '');
    $old['email']      = strtolower(trim($_POST['email'] ?? ''));
    $old['student_id'] = trim($_POST['student_id'] ?? '');
    $password = $_POST['password'] ?? '';
    $confirm  = $_POST['confirm'] ?? '';

    if (mb_strlen($old['name']) < 2 || mb_strlen($old['name']) > 100) $errors['name'] = 'Enter your full name (2 to 100 characters).';
    if (!filter_var($old['email'], FILTER_VALIDATE_EMAIL)) $errors['email'] = 'Enter a valid email address.';
    if (!preg_match('/^[A-Za-z0-9\-]{3,30}$/', $old['student_id'])) $errors['student_id'] = 'Use 3 to 30 letters, numbers, or dashes.';
    if (strlen($password) < 8) $errors['password'] = 'Use at least 8 characters.';
    if ($password !== $confirm) $errors['confirm'] = 'Passwords do not match.';

    if (!$errors) {
        $st = db()->prepare('SELECT email, student_id FROM users WHERE email = ? OR student_id = ?');
        $st->execute([$old['email'], $old['student_id']]);
        foreach ($st->fetchAll() as $row) {
            if ($row['email'] === $old['email']) $errors['email'] = 'This email is already registered.';
            if (strcasecmp($row['student_id'], $old['student_id']) === 0) $errors['student_id'] = 'This student ID is already registered.';
        }
    }

    if (!$errors) {
        $st = db()->prepare('INSERT INTO users (name, email, student_id, password_hash) VALUES (?, ?, ?, ?)');
        $st->execute([$old['name'], $old['email'], $old['student_id'], password_hash($password, PASSWORD_DEFAULT)]);
        login_user((int) db()->lastInsertId());
        flash('Account created. Welcome, ' . $old['name'] . '.');
        redirect('pages/dashboard.php');
    }
}

$pageTitle = 'Create account';
require __DIR__ . '/../includes/header.php';

function field(string $name, string $label, string $type, array $errors, array $old, string $auto = ''): void {
    $err = $errors[$name] ?? null;
    echo '<div><label for="' . $name . '" class="block text-sm font-medium mb-1">' . $label . '</label>';
    echo '<input id="' . $name . '" name="' . $name . '" type="' . $type . '" required autocomplete="' . $auto . '"';
    if ($type !== 'password') echo ' value="' . e($old[$name] ?? '') . '"';
    echo ' class="w-full rounded-md border ' . ($err ? 'border-red-400' : 'border-line') . ' bg-white px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand">';
    if ($err) echo '<p class="mt-1 text-sm text-red-700">' . e($err) . '</p>';
    echo '</div>';
}
?>
<div class="max-w-md mx-auto">
  <h1 class="font-display text-3xl font-bold mb-1">Create your account</h1>
  <p class="text-ink/70 mb-6">Join your organizations, see upcoming events, and propose your own.</p>
  <form method="post" class="space-y-4 bg-white border border-line rounded-lg p-5" novalidate>
    <?= csrf_field() ?>
    <?php field('name', 'Full name', 'text', $errors, $old, 'name'); ?>
    <?php field('student_id', 'Student ID', 'text', $errors, $old, 'off'); ?>
    <?php field('email', 'Email', 'email', $errors, $old, 'email'); ?>
    <?php field('password', 'Password', 'password', $errors, $old, 'new-password'); ?>
    <?php field('confirm', 'Confirm password', 'password', $errors, $old, 'new-password'); ?>
    <button class="w-full rounded-md bg-brand text-white font-semibold py-2.5 hover:bg-brand/90">Create account</button>
  </form>
  <p class="text-sm mt-4 text-center">Already have an account? <a class="text-brand font-medium underline" href="<?= url('pages/login.php') ?>">Log in</a></p>
</div>
<?php require __DIR__ . '/../includes/footer.php'; ?>
