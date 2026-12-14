<?php
require_once __DIR__ . '/includes/auth.php';
redirect(current_user() ? 'pages/dashboard.php' : 'pages/login.php');
