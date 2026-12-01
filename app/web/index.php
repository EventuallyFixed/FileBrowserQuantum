<?php
// Redirect to the local Quantum service using the request hostname.
$host = $_SERVER['SERVER_NAME'] ?? '';
if (!preg_match('/^(?:[a-zA-Z0-9.-]+|\[[0-9a-fA-F:]+\])$/D', $host)) {
    http_response_code(400);
    exit('Invalid hostname');
}
header('Location: https://' . $host . ':8643/', true, 302);
exit;
