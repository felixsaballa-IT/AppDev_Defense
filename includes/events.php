<?php
require_once __DIR__ . '/auth.php';

const INPUT = 'w-full rounded-md border border-line bg-white px-3 py-2 focus:outline-none focus:ring-2 focus:ring-brand';

function load_event(int $id): ?array {
    $st = db()->prepare('SELECT e.*, o.name AS org_name, p.name AS proposer FROM events e
        JOIN organizations o ON o.id = e.org_id JOIN users p ON p.id = e.proposed_by WHERE e.id = ?');
    $st->execute([$id]);
    return $st->fetch() ?: null;
}
function is_officer_of(int $orgId): bool {
    $u = current_user();
    return $u && (is_admin() || org_role($orgId, $u['id']) === 'officer');
}
function is_member_of(int $orgId): bool {
    $u = current_user();
    return $u && (is_admin() || org_role($orgId, $u['id']) !== null);
}
function fmt_when(string $s, ?string $e): string {
    $a = new DateTime($s);
    $out = $a->format('D, M j, Y, g:i A');
    if ($e) {
        $b = new DateTime($e);
        $out .= ' to ' . ($a->format('Y-m-d') === $b->format('Y-m-d') ? $b->format('g:i A') : $b->format('D, M j, g:i A'));
    }
    return $out;
}
function parse_dt(?string $v): ?string {
    $d = DateTime::createFromFormat('Y-m-d\TH:i', $v ?? '');
    return $d ? $d->format('Y-m-d H:i:s') : null;
}
function status_badge(string $s): string {
    $map = [
        'proposed'  => ['bg-gold/30 text-ink', 'Pending review'],
        'approved'  => ['bg-green-100 text-green-800', 'Approved'],
        'rejected'  => ['bg-red-100 text-red-800', 'Rejected'],
        'completed' => ['bg-ink/10 text-ink', 'Completed'],
        'cancelled' => ['bg-ink/10 text-ink/60 line-through', 'Cancelled'],
    ];
    [$cls, $label] = $map[$s] ?? ['bg-ink/10', $s];
    return '<span class="rounded-full px-2.5 py-0.5 text-xs font-semibold ' . $cls . '">' . $label . '</span>';
}
function notify(int $uid, string $msg): void {
    db()->prepare('INSERT INTO notifications (user_id, message) VALUES (?, ?)')->execute([$uid, mb_substr($msg, 0, 255)]);
}
function notify_officers(int $orgId, string $msg, int $exceptUid = 0): void {
    $st = db()->prepare("SELECT user_id FROM memberships WHERE org_id = ? AND role = 'officer' AND user_id <> ?");
    $st->execute([$orgId, $exceptUid]);
    foreach ($st->fetchAll(PDO::FETCH_COLUMN) as $uid) notify((int) $uid, $msg);
}
function unread_count(int $uid): int {
    $st = db()->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0');
    $st->execute([$uid]);
    return (int) $st->fetchColumn();
}
function action_guard(): array {
    $u = require_login();
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') redirect('pages/events.php');
    csrf_check();
    return $u;
}
