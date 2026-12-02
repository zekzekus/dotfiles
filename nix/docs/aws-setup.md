# AWS CLI: 1Password keys + MFA-protected roles

The `graphical` profile (`nix/profiles/graphical/awscli.nix`) installs AWS CLI
v2 and renders `~/.aws/config`. No credentials file is written. Each account
has an IAM user whose access key is read from 1Password by
`credential_process`, and a role it may assume with MFA:

| Profile | Credentials | Can do |
| --- | --- | --- |
| `<account>-user` | IAM user access key | Only `sts:AssumeRole` into the role |
| `<account>` (`personal-hey`, `miracle-genesis`) | Temporary STS credentials from assuming the role with an MFA code | The role's permissions |

Use the role profile (`aws --profile personal-hey ...` or
`$env.AWS_PROFILE = "personal-hey"`). The first call unlocks 1Password and asks
for the MFA code; the CLI caches the role session (1 hour) in
`~/.aws/cli/cache`. A leaked access key alone cannot do anything: the role's
trust policy requires MFA.

Accounts are listed in the `accounts` attrset of the module: 1Password item,
region, and the session name the role expects (CloudTrail shows it; a role may
reject any other). The role and MFA ARNs contain account IDs, so
they live in the sops-encrypted `secrets/aws.yaml` and are filled in at
activation. The config is only rendered once that file exists and is
Git-tracked.

For accounts you administer, set up the IAM side yourself (step 1). For
accounts managed by someone else (`miracle-genesis`), the administrator does
it; ask them for missing permissions.

## 1. IAM, per account (AWS console)

Use the IAM user's own MFA device. A root-account MFA does not count.

1. **IAM user** (e.g. `zekus`): under *Security credentials*, assign an MFA
   device if it has none and note its ARN
   (`arn:aws:iam::<ACCOUNT_ID>:mfa/<DEVICE>`).
2. **Role** (e.g. `admin`): *Roles → Create role → Custom trust policy*, attach
   the permissions you need (e.g. `AdministratorAccess`), and use this trust
   policy:

   ```json
   {
     "Version": "2012-10-17",
     "Statement": [{
       "Effect": "Allow",
       "Principal": {"AWS": "arn:aws:iam::<ACCOUNT_ID>:user/<USER>"},
       "Action": "sts:AssumeRole",
       "Condition": {"Bool": {"aws:MultiFactorAuthPresent": "true"}}
     }]
   }
   ```

   Optionally raise *Maximum session duration* and add
   `duration_seconds` to the profile for longer sessions.
3. **Strip the user's permissions**: detach its policies and groups, then add
   this inline policy. Do not add an MFA condition here: `AssumeRole` is called
   with the long-lived key, where that condition key is absent; the trust
   policy enforces MFA.

   ```json
   {
     "Version": "2012-10-17",
     "Statement": [{
       "Effect": "Allow",
       "Action": "sts:AssumeRole",
       "Resource": "arn:aws:iam::<ACCOUNT_ID>:role/<ROLE>"
     }]
   }
   ```

   Console sign-in as this user then needs *Switch role* into the role.
4. **Access key**: create one for the user (*Command Line Interface*) and
   deactivate/delete any older keys. Root must have no access keys.

## 2. 1Password items

In the 1Password app (not the CLI, which would put the secret in shell
history), create an item per account in the vault named in the module
(`Personal`):

- Title `aws-personal-hey` / `aws-miracle-genesis`
- Text field labelled `access-key-id`
- Password field labelled `secret-access-key`

The NixOS and macOS desktop apps must have *Settings → Developer → Integrate
with 1Password CLI* enabled. If an item is in a different 1Password account,
append `--account <sign-in address>` to its `op` reference in the module.

## 3. Encrypted ARNs

```nu
with-env {
    SOPS_AGE_KEY_FILE: ($env.HOME | path join ".config/sops/age/keys.txt"),
    TMPDIR: $env.XDG_RUNTIME_DIR,
    EDITOR: "nvim -u NONE -i NONE -n"
} {
    sops edit secrets/aws.yaml
}
```

```yaml
personal-hey:
  role-arn: arn:aws:iam::<ACCOUNT_ID>:role/<ROLE>
  mfa-serial: arn:aws:iam::<ACCOUNT_ID>:mfa/<DEVICE>
```

Every account in the module needs both keys, or the build fails. On
macOS, drop the `TMPDIR` line. Run any `jj` command (e.g. `jj st`) so the new
file is tracked and visible to the flake, then apply the configuration with the
usual `make nixos` / `make darwin`.

## 4. Verify

```nu
aws sts get-caller-identity --profile personal-hey
aws sts get-caller-identity --profile miracle-genesis
aws s3 ls --profile personal-hey-user   # must fail with AccessDenied
```

Each role profile prints an `assumed-role/<ROLE>/<SESSION_NAME>` ARN.

To add an account, add it to `accounts` in the module, its ARNs to
`secrets/aws.yaml`, and its 1Password item. To rotate a
key, create the new access key, update the 1Password item, verify, then delete
the old key.
