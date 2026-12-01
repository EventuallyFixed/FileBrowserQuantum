<?php
// Run offline as nobody; input is the validated share-name list.
if ($argc !== 3) {
    exit(1);
}
try {
    $shares = file($argv[2], FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    if (!$shares) {
        throw new RuntimeException('No discovered shares');
    }
    if (!file_exists($argv[1])) {
        echo "Database not initialized; administrator sync deferred\n";
        exit(0);
    }
    $permissions = array_fill_keys(['view', 'download', 'modify', 'delete', 'create'], true);
    $scopes = [];
    $sourcePermissions = new stdClass();
    foreach ($shares as $share) {
        $path = '/shares/' . $share;
        $scopes[] = ['path' => $path, 'scope' => '/', 'permissions' => $permissions];
        $sourcePermissions->$path = $permissions;
    }
    $db = new SQLite3($argv[1], SQLITE3_OPEN_READWRITE);
    $db->enableExceptions(true);
    $db->busyTimeout(5000);
    $db->exec('BEGIN IMMEDIATE');
    try {
        $result = $db->query('SELECT user_id, username, user_data FROM users WHERE perm_admin = 1');
        $admins = [];
        while ($row = $result->fetchArray(SQLITE3_ASSOC)) {
            $admins[] = $row;
        }
        $result->finalize();
        $stmt = $db->prepare('UPDATE users SET user_data = :data WHERE user_id = :id AND perm_admin = 1');
        foreach ($admins as $row) {
            $data = json_decode($row['user_data'], false, 512, JSON_THROW_ON_ERROR);
            if (!isset($data->backendScopes, $data->backendSourcePermissions)) {
                throw new RuntimeException('Unexpected administrator data format');
            }
            if (!isset($data->settings) || !is_object($data->settings)) {
                throw new RuntimeException('Unexpected administrator settings format');
            }
            $oldLinks = $data->settings->sidebarLinks ?? [];
            if (!is_array($oldLinks)) {
                throw new RuntimeException('Unexpected sidebar links format');
            }
            $links = [];
            $rootLinks = [];
            foreach ($oldLinks as $link) {
                if (($link->category ?? '') === 'source') {
                    $path = $link->sourceName ?? '';
                    if (!isset($sourcePermissions->$path)) {
                        continue;
                    }
                    if (($link->target ?? '') === '/') {
                        if (isset($rootLinks[$path])) {
                            continue;
                        }
                        $rootLinks[$path] = true;
                    }
                }
                $links[] = $link;
            }
            foreach ($scopes as $scope) {
                $path = $scope['path'];
                if (!isset($rootLinks[$path])) {
                    $links[] = (object) [
                        'name' => '', 'category' => 'source',
                        'target' => '/', 'icon' => '', 'sourceName' => $path
                    ];
                }
            }
            if (json_encode($data->backendScopes) === json_encode($scopes) &&
                json_encode($data->backendSourcePermissions) === json_encode($sourcePermissions) &&
                json_encode($oldLinks) === json_encode($links)) {
                continue;
            }
            $data->backendScopes = $scopes;
            $data->backendSourcePermissions = $sourcePermissions;
            $data->settings->sidebarLinks = $links;
            $stmt->bindValue(':data', json_encode($data, JSON_THROW_ON_ERROR), SQLITE3_TEXT);
            $stmt->bindValue(':id', $row['user_id'], SQLITE3_TEXT);
            $stmt->execute()->finalize();
        }
        $stmt->close();
        $db->exec('COMMIT');
        $db->close();
    } catch (Throwable $e) {
        $db->exec('ROLLBACK');
        throw $e;
    }
} catch (Throwable $e) {
    fwrite(STDERR, 'Administrator sync failed: ' . $e->getMessage() . "\n");
    exit(1);
}
