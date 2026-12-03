# Signing key backup and recovery

## Where the key lives

The permanent release key is deliberately stored OUTSIDE this public repository:

- Keystore: `~/.bachurrun/secure/BachurRun-release.keystore`
- Credentials: `~/.bachurrun/secure/keystore.env` (mode 0600)
- Exported certificate: `~/.bachurrun/secure/release_cert.pem`
- Certificate SHA-256: `~/.bachurrun/secure/cert_fingerprint.txt`

Alias: `bachurrun_release`

Never commit the keystore, the certificate private data, or `keystore.env` to Git.
The repository `.gitignore` excludes `*.keystore`, `*.jks`, `*.pem` and `keystore.env`.

## Why this key matters

Android updates are only accepted when the new APK is signed with the same certificate as
the installed app. If this keystore is lost or replaced, future versions cannot install over
the existing Bachur Run app: users must uninstall first and will lose their local progress.

Do NOT regenerate this key for normal updates. Reuse it for every release. The release script
reads it from the secure location and verifies that the built APK's certificate fingerprint
matches the baked-in value before publishing.

## Backup procedure

1. Copy the whole `~/.bachurrun/secure/` directory to at least two independent locations
   (for example an encrypted external drive and a password manager's file attachment).
2. Keep `keystore.env` together with the keystore; the keystore password and key password are
   both required to sign future releases.
3. Verify a backup by checking the certificate fingerprint:

   ```bash
   keytool -exportcert -alias bachurrun_release \
     -keystore /path/to/backup/BachurRun-release.keystore \
     -storepass '<KEYSTORE_PASSWORD>' -rfc -file /tmp/backup_cert.pem
   python3 - <<'PY'
   import base64, hashlib
   lines = [l.strip() for l in open('/tmp/backup_cert.pem') if '-----' not in l]
   print(':'.join(hashlib.sha256(base64.b64decode(''.join(lines))).hexdigest().upper()[i:i+2]
                  for i in range(0, 64, 2)))
   PY
   ```

   The result must equal the fingerprint in the final release report and in
   `game/autoload/UpdateChecker.gd`.
4. Store the backup read-only where possible and test restoring it before relying on it.

## If the key is compromised

Generate a NEW key with a different package ID (for example `com.fredsystems.bachurrun2`)
and publish it as a separate app; Android will not allow a certificate change on an update.
