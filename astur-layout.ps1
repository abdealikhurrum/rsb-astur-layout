# Prints the tiling layout of Astur's focused workspace, one line each time it
# changes. Used by the my/layout RSB widget (layout.luau, same folder).
# Listens to Astur's GlazeWM-compatible WebSocket: re-queries on every event,
# and every 2 s as a fallback. Reconnects if Astur restarts.
param([int]$Port = 6123)

$ErrorActionPreference = 'Stop'
$ct = [Threading.CancellationToken]::None
$last = $null

function Write-Layout([string]$value) {
    if ($value -ne $script:last) {
        $script:last = $value
        [Console]::Out.WriteLine($value)
        [Console]::Out.Flush()
    }
}

function Send-Text($ws, [string]$text) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    $ws.SendAsync([ArraySegment[byte]]::new($bytes), 'Text', $true, $ct).Wait(2000) | Out-Null
}

function Get-FocusedLayout([string]$json) {
    $msg = $json | ConvertFrom-Json
    $monitors = $msg.data.monitors
    if (-not $monitors) { return $null }
    $spaces = @($monitors | ForEach-Object { $_.children } | Where-Object { $_.type -eq 'workspace' })
    $ws = $spaces | Where-Object { $_.hasFocus } | Select-Object -First 1
    if (-not $ws) { $ws = $spaces | Where-Object { $_.isDisplayed } | Select-Object -First 1 }
    if ($ws) { return [string]$ws.layout }
    return $null
}

while ($true) {
    $ws = $null
    try {
        $ws = New-Object System.Net.WebSockets.ClientWebSocket
        if (-not $ws.ConnectAsync([Uri]"ws://127.0.0.1:$Port", $ct).Wait(3000)) { throw 'connect timeout' }
        Send-Text $ws 'sub -e all'
        Send-Text $ws 'query monitors'

        $buf = New-Object byte[] 1048576
        $sb = New-Object Text.StringBuilder
        $pending = $ws.ReceiveAsync([ArraySegment[byte]]::new($buf), $ct)
        $nextPoll = (Get-Date).AddSeconds(2)

        while ($ws.State -eq 'Open') {
            if ((Get-Date) -ge $nextPoll) {
                Send-Text $ws 'query monitors'
                $nextPoll = (Get-Date).AddSeconds(2)
            }
            if (-not $pending.Wait(250)) { continue }
            if ($pending.IsFaulted) { throw $pending.Exception }
            $r = $pending.Result
            if ($r.MessageType -eq 'Close') { break }
            [void]$sb.Append([Text.Encoding]::UTF8.GetString($buf, 0, $r.Count))
            if ($r.EndOfMessage) {
                $text = $sb.ToString(); [void]$sb.Clear()
                if ($text -match '"clientMessage":"query monitors"') {
                    $layout = Get-FocusedLayout $text
                    if ($layout) { Write-Layout $layout }
                } elseif ($text -notmatch '"messageType":"client_response"') {
                    # An event (workspace switch, layout change, window added...): re-query now.
                    Send-Text $ws 'query monitors'
                    $nextPoll = (Get-Date).AddSeconds(2)
                }
            }
            $pending = $ws.ReceiveAsync([ArraySegment[byte]]::new($buf), $ct)
        }
    } catch {
        # Astur not running or restarting: fall through and retry.
    } finally {
        if ($ws) { $ws.Dispose() }
    }
    Start-Sleep -Seconds 2
}
