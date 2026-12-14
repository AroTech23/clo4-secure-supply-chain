# Secrets Management Report (Lab 4)

## What was built
- HashiCorp Vault running in the kind cluster, installed with Helm in dev mode.
- A KV v2 secrets engine at `secret/` holding `myapp/database` and `myapp/api`. The values are random, generated for this lab.
- A read-only policy, `myapp-policy`, limited to `secret/data/myapp/*`.
- Kubernetes authentication in Vault, with a role `eso-role`. Only the service account `external-secrets` in the namespace `external-secrets` can use it. The role carries only `myapp-policy`, with a one hour token lifetime.
- External Secrets Operator (ESO) installed with Helm.
- A `SecretStore` (`vault-secret-store`) that tells ESO where Vault is and how to log in.
- An `ExternalSecret` (`database-credentials`) that copies the database username and password from Vault into a normal Kubernetes Secret, refreshed every minute.

## How the flow works
1. ESO asks Kubernetes for a short-lived token for its service account.
2. ESO gives that token to Vault. Vault checks it with the Kubernetes API and matches it to `eso-role`.
3. Vault returns a Vault token that can only read `secret/data/myapp/*`.
4. ESO reads the secret and writes it as a Kubernetes Secret.
5. No secret value is stored in Git or in any manifest.

## Evidence
- SecretStore status: Valid, Ready True.
- ExternalSecret status: SecretSynced, Ready True.
- The resulting Kubernetes Secret has the keys `username` and `password`. The password is 32 characters. The value was never printed.
- Rotation test: the password was changed in Vault only (version 1 to version 2). After a sync, the Kubernetes Secret held a different value. Checked by comparing short fingerprints of the password before and after, not the password itself.

## Limitations
- Vault runs in dev mode. Storage is in memory, so a restart loses all data. There is no TLS, and the root token is a known lab value. The root token is not stored in any file in this repository. Production needs persistent storage, TLS, a protected unseal process and real authentication.
- The role has no audience set. Vault warned about this. Adding one gives extra checking of the token.
- The SecretStore and ExternalSecret are in the `external-secrets` namespace. Applications in other namespaces will need a ClusterSecretStore or a role that allows their namespace.
- A Kubernetes Secret is only base64 encoded. Anyone with read access to Secrets in that namespace can read it.
- A running application may need a restart to pick up a rotated value, depending on how it reads the secret.

## Security restriction followed
No private keys, Vault root tokens, passwords, API keys or real secret values are committed. Manifests and policies contain names and paths only.
