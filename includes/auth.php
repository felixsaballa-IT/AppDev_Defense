<?php
require_once __DIR__ . '/functions.php';

function current_user(): ?array {
    static $user = false;
    if ($user === false) {
        $user = null;
        if (!empty($_SESSION['user_id'])) {
            $st = db()->prepare('SELECT id, name, email, student_id, system_role FROM users WHERE id = ?');
            $st->execute([$_SESSION['user_id']]);
            $user = $st->fetch() ?: null;
        }
    }
    return $user;
}

function login_user(int $id): void {
    session_regenerate_id(true);
    $_SESSION['user_id'] = $id;
}

function logout_user(): void {
    $_SESSION = [];
    if (ini_get('session.use_cookies')) {
        $p = session_get_cookie_params();
        setcookie(session_name(), '', time() - 42000, $p['path'], $p['domain'], $p['secure'], $p['httponly']);
    }
    session_destroy();
}

function require_login(): array {
    $u = current_user();
    if (!$u) { flash('Log in to continue.', 'error'); redirect('pages/login.php'); }
    return $u;
}

function require_guest(): void {
    if (current_user()) redirect('pages/dashboard.php');
}

function is_admin(): bool { return (current_user()['system_role'] ?? '') === 'admin'; }

// Used from Phase 2 onward: returns 'officer', 'member', or null
function org_role(int $orgId, int $userId): ?string {
    $st = db()->prepare('SELECT role FROM memberships WHERE org_id = ? AND user_id = ?');
    $st->execute([$orgId, $userId]);
    $r = $st->fetchColumn();
    return $r === false ? null : $r;
}
