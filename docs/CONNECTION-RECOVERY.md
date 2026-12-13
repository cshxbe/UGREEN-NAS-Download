# Connection recovery (0.6.2)

A native messaging promise that never settled previously held the background FIFO
forever. Every later poll or send waited behind it; popup controls and the sending
flag consequently stayed locked. Large multi-page maintenance operations could
also hold the native actor for minutes despite each HTTP request having a timeout.
The cold-start path restored the monitoring alarms but missed the session alarm.
The heartbeat did not renew a rejected session, and all failed login attempts,
including network timeouts, activated a one-minute login cooldown.

The queue now has separate waiting and execution deadlines. Only pending work is
prioritized; foreground operations precede queued monitoring. Expired queued work
is never dispatched, and a late reply cannot resolve another operation. Downloads
are never automatically retried on timeout because the NAS may have accepted them.
Existing retries after an explicit session rejection are retained.

Native HTTP requests have a 12-second deadline and release WebKit on cancellation.
A monotonic budget also limits multi-request operations: 20 seconds for the popup,
25 seconds for maintenance and 55 seconds for other NAS operations. The native
lock is released by `defer`. Individual API calls use the smaller remaining budget.
File metadata probing is separately bounded to 12 seconds. The browser bridge
allows additional time for scheduling and cleanup (35/40/90 seconds respectively).
Queued polls expire after 30 seconds; other queued commands after 90 seconds.
The UI has an additional deadline if Safari itself drops its background reply.
Failed polling backs off to 30 seconds; successful polling returns to 3.5 seconds.

Heartbeat renewal uses the existing refresh/login protocol and saves renewed tokens
in Keychain. Only explicit login rejection activates the cooldown. Missing session
alarms are restored without postponing existing alarms. Once a download is accepted,
file-name repair is left to the existing maintenance alarm rather than delaying the
confirmation. Certificate pinning, credential storage, command authorization and
the prohibition on redirects are unchanged.

## Validation

- `node --test Tests/autonomous.test.cjs`: 50 tests, including a lost native reply,
  late reply, queue expiry, foreground priority and no duplicate send after timeout.
- `sh Tests/run-native-tests.sh`: 132 controls, including real local TLS/WebKit
  timeout and cancellation, pinned certificate rejection and synthetic session
  expiry/recovery, network failure cooldown and multi-page operation budget.
- Synthetic session tests inject an in-memory account store and fake responses;
  they do not access the user's Keychain or NAS and are not live session tests.

No SMB-specific session invalidation has been established. SMB activity may expose
network delays, but the code defects above exist independently. Long-duration
Safari/SMB behavior still requires observation in normal use.
